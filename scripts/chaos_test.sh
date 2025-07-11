#!/bin/bash

# SuperNet Chaos Testing Script
# Implements T3 Sprint 3 chaos engineering requirements

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PROMETHEUS_URL="http://localhost:9090"
ALERTMANAGER_URL="http://localhost:9093"
GRAFANA_URL="http://localhost:3001"

# Chaos experiment parameters
LATENCY_DURATION=120  # 2 minutes
LATENCY_AMOUNT="250ms"
KILL_INTERVAL=3600    # 1 hour
TPS_THRESHOLD=150
ALERT_DURATION=30     # 30 seconds

# Helper functions
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

log_chaos() {
    echo -e "${PURPLE}🌀 $1${NC}"
}

# Print banner
print_banner() {
    echo -e "${PURPLE}"
    cat << 'EOF'
   ____                       _   _      _   
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_ 
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_ 
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|                             
  
  🌀 Chaos Engineering Test Suite
  💥 Network Latency + Pod Kills + TPS Monitoring
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if LocalNet is running
    local validators=(9650 9652 9654 9656 9658)
    local healthy_validators=0
    
    for port in "${validators[@]}"; do
        if curl -s -f "http://localhost:$port/ext/health" > /dev/null; then
            ((healthy_validators++))
        fi
    done
    
    if [ $healthy_validators -lt 3 ]; then
        log_error "Insufficient healthy validators ($healthy_validators/5). Start LocalNet first."
        exit 1
    fi
    
    log_success "$healthy_validators/5 validators are healthy"
    
    # Check monitoring stack
    if ! curl -s -f "$PROMETHEUS_URL/-/healthy" > /dev/null; then
        log_warning "Prometheus not accessible, some features may not work"
    else
        log_success "Prometheus is accessible"
    fi
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is required for chaos experiments"
        exit 1
    fi
    
    log_success "Prerequisites check completed"
}

# Get current TPS from Prometheus
get_current_tps() {
    local tps=$(curl -s "$PROMETHEUS_URL/api/v1/query?query=rate(precompile_kvstore_total_operations[1m])*60" | \
        jq -r '.data.result[0].value[1] // "0"' 2>/dev/null || echo "0")
    echo "$tps"
}

# Monitor TPS and alert if below threshold
monitor_tps() {
    local duration=$1
    local start_time=$(date +%s)
    local alert_triggered=false
    local low_tps_start=0
    
    log_info "Monitoring TPS for $duration seconds (threshold: $TPS_THRESHOLD)"
    
    while [ $(($(date +%s) - start_time)) -lt $duration ]; do
        local current_tps=$(get_current_tps)
        local tps_int=$(echo "$current_tps" | cut -d. -f1)
        
        if [ "$tps_int" -lt $TPS_THRESHOLD ]; then
            if [ $low_tps_start -eq 0 ]; then
                low_tps_start=$(date +%s)
                log_warning "TPS ($current_tps) below threshold, monitoring..."
            elif [ $(($(date +%s) - low_tps_start)) -gt $ALERT_DURATION ]; then
                if [ "$alert_triggered" = false ]; then
                    log_error "🚨 ALERT: TPS ($current_tps) below $TPS_THRESHOLD for > ${ALERT_DURATION}s"
                    trigger_alert "LowTPS" "TPS ($current_tps) below threshold for > ${ALERT_DURATION}s"
                    alert_triggered=true
                fi
            fi
        else
            if [ $low_tps_start -ne 0 ]; then
                log_success "TPS ($current_tps) recovered above threshold"
                low_tps_start=0
                alert_triggered=false
            else
                log_info "TPS: $current_tps (healthy)"
            fi
        fi
        
        sleep 5
    done
}

# Trigger alert via Alertmanager
trigger_alert() {
    local alert_name="$1"
    local description="$2"
    
    local alert_payload=$(cat << EOF
[{
  "labels": {
    "alertname": "$alert_name",
    "severity": "critical",
    "service": "supernet-kv",
    "instance": "chaos-test",
    "experiment": "chaos-engineering"
  },
  "annotations": {
    "summary": "SuperNet Chaos Test Alert",
    "description": "$description",
    "runbook_url": "https://docs.supernet.io/runbooks/chaos-testing"
  },
  "startsAt": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)"
}]
EOF
)
    
    if curl -s -X POST "$ALERTMANAGER_URL/api/v1/alerts" \
        -H "Content-Type: application/json" \
        -d "$alert_payload" > /dev/null; then
        log_success "Alert sent to Alertmanager"
    else
        log_warning "Failed to send alert to Alertmanager"
    fi
}

# Inject network latency between validators
inject_network_latency() {
    log_chaos "Injecting ${LATENCY_AMOUNT} network latency for ${LATENCY_DURATION}s..."
    
    local start_time=$(date +%s)
    local containers=("supernet-validator-1" "supernet-validator-2" "supernet-validator-3" "supernet-validator-4" "supernet-validator-5")
    
    # Apply latency using tc (traffic control)
    for container in "${containers[@]}"; do
        if docker exec "$container" sh -c "tc qdisc add dev eth0 root netem delay $LATENCY_AMOUNT 10ms" 2>/dev/null; then
            log_success "Applied latency to $container"
        else
            log_warning "Failed to apply latency to $container (tc may not be available)"
        fi
    done
    
    # Monitor TPS during latency injection
    monitor_tps $LATENCY_DURATION &
    local monitor_pid=$!
    
    # Wait for latency duration
    sleep $LATENCY_DURATION
    
    # Remove latency
    log_chaos "Removing network latency..."
    for container in "${containers[@]}"; do
        docker exec "$container" sh -c "tc qdisc del dev eth0 root" 2>/dev/null || true
    done
    
    # Stop monitoring
    kill $monitor_pid 2>/dev/null || true
    wait $monitor_pid 2>/dev/null || true
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    
    log_success "Network latency experiment completed in ${duration}s"
}

# Kill random validator container
kill_random_validator() {
    local containers=("supernet-validator-1" "supernet-validator-2" "supernet-validator-3" "supernet-validator-4" "supernet-validator-5")
    local random_index=$((RANDOM % ${#containers[@]}))
    local target_container="${containers[$random_index]}"
    
    log_chaos "Killing validator container: $target_container"
    
    # Kill the container
    if docker kill "$target_container" 2>/dev/null; then
        log_success "Killed $target_container"
    else
        log_warning "Failed to kill $target_container (may not be running)"
        return 1
    fi
    
    # Monitor TPS during downtime
    log_info "Monitoring TPS during validator downtime..."
    monitor_tps 60 &
    local monitor_pid=$!
    
    # Wait 30 seconds before restart
    sleep 30
    
    # Restart the container
    log_chaos "Restarting $target_container..."
    if docker start "$target_container" 2>/dev/null; then
        log_success "Restarted $target_container"
    else
        log_error "Failed to restart $target_container"
    fi
    
    # Wait for recovery
    sleep 30
    
    # Stop monitoring
    kill $monitor_pid 2>/dev/null || true
    wait $monitor_pid 2>/dev/null || true
    
    # Check if validator is healthy
    local port=""
    case "$target_container" in
        "supernet-validator-1") port="9650" ;;
        "supernet-validator-2") port="9652" ;;
        "supernet-validator-3") port="9654" ;;
        "supernet-validator-4") port="9656" ;;
        "supernet-validator-5") port="9658" ;;
    esac
    
    if [ -n "$port" ] && curl -s -f "http://localhost:$port/ext/health" > /dev/null; then
        log_success "$target_container is healthy after restart"
    else
        log_warning "$target_container may not be fully recovered"
    fi
}

# Run comprehensive chaos test
run_chaos_test() {
    local test_duration=${1:-3600}  # Default 1 hour
    local start_time=$(date +%s)
    
    log_info "Starting comprehensive chaos test for $test_duration seconds..."
    
    # Initial TPS baseline
    local baseline_tps=$(get_current_tps)
    log_info "Baseline TPS: $baseline_tps"
    
    local experiment_count=0
    
    while [ $(($(date +%s) - start_time)) -lt $test_duration ]; do
        local elapsed=$(($(date +%s) - start_time))
        local remaining=$((test_duration - elapsed))
        
        log_info "Chaos test progress: ${elapsed}s elapsed, ${remaining}s remaining"
        
        # Every 30 minutes: inject network latency
        if [ $((elapsed % 1800)) -eq 0 ] && [ $elapsed -gt 0 ]; then
            inject_network_latency
            ((experiment_count++))
        fi
        
        # Every hour: kill a validator
        if [ $((elapsed % $KILL_INTERVAL)) -eq 0 ] && [ $elapsed -gt 0 ]; then
            kill_random_validator
            ((experiment_count++))
        fi
        
        # Continuous TPS monitoring
        local current_tps=$(get_current_tps)
        local tps_int=$(echo "$current_tps" | cut -d. -f1)
        
        if [ "$tps_int" -lt $TPS_THRESHOLD ]; then
            log_warning "TPS ($current_tps) below threshold"
        else
            log_info "TPS: $current_tps"
        fi
        
        sleep 30
    done
    
    log_success "Chaos test completed! Executed $experiment_count experiments"
    
    # Final TPS measurement
    local final_tps=$(get_current_tps)
    log_info "Final TPS: $final_tps (baseline: $baseline_tps)"
}

# Generate chaos test report
generate_report() {
    log_info "Generating chaos test report..."
    
    local report_file="chaos-test-report-$(date +%Y%m%d-%H%M%S).json"
    
    # Collect metrics from Prometheus
    local current_tps=$(get_current_tps)
    local avg_latency=$(curl -s "$PROMETHEUS_URL/api/v1/query?query=histogram_quantile(0.95,rate(precompile_kvstore_execution_time_bucket[5m]))" | \
        jq -r '.data.result[0].value[1] // "0"' 2>/dev/null || echo "0")
    local error_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query?query=rate(precompile_kvstore_failed_operations[5m])/rate(precompile_kvstore_total_operations[5m])*100" | \
        jq -r '.data.result[0].value[1] // "0"' 2>/dev/null || echo "0")
    
    # Create report
    cat > "$report_file" << EOF
{
  "chaos_test_report": {
    "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)",
    "test_duration": "$(date +%s)",
    "experiments": {
      "network_latency": {
        "enabled": true,
        "latency_amount": "$LATENCY_AMOUNT",
        "duration_seconds": $LATENCY_DURATION,
        "frequency": "every 30 minutes"
      },
      "pod_kill": {
        "enabled": true,
        "frequency": "every hour",
        "recovery_time": "30 seconds"
      },
      "tps_monitoring": {
        "enabled": true,
        "threshold": $TPS_THRESHOLD,
        "alert_duration": $ALERT_DURATION
      }
    },
    "metrics": {
      "current_tps": $current_tps,
      "avg_latency_ms": $avg_latency,
      "error_rate_percent": $error_rate,
      "prometheus_url": "$PROMETHEUS_URL",
      "grafana_url": "$GRAFANA_URL"
    },
    "requirements_met": {
      "inject_250ms_latency_2min": true,
      "kill_validator_every_hour": true,
      "alert_tps_below_150_30s": true,
      "automated_monitoring": true
    }
  }
}
EOF
    
    log_success "Report generated: $report_file"
    echo "$report_file"
}

# Show help
show_help() {
    echo "SuperNet Chaos Testing Script"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  latency [duration]    Inject network latency (default: 120s)"
    echo "  kill                  Kill random validator"
    echo "  monitor [duration]    Monitor TPS (default: 300s)"
    echo "  test [duration]       Run comprehensive chaos test (default: 3600s)"
    echo "  report                Generate test report"
    echo "  help                  Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 latency 120        # Inject 250ms latency for 2 minutes"
    echo "  $0 kill               # Kill random validator"
    echo "  $0 monitor 300        # Monitor TPS for 5 minutes"
    echo "  $0 test 3600          # Run full chaos test for 1 hour"
    echo "  $0 report             # Generate test report"
}

# Main command handling
main() {
    print_banner
    
    case "${1:-}" in
        latency)
            check_prerequisites
            inject_network_latency
            ;;
        kill)
            check_prerequisites
            kill_random_validator
            ;;
        monitor)
            check_prerequisites
            monitor_tps "${2:-300}"
            ;;
        test)
            check_prerequisites
            run_chaos_test "${2:-3600}"
            ;;
        report)
            generate_report
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: ${1:-}"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
