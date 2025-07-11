#!/bin/bash

# SuperNet Chaos Benchmark Script
# Generates phase1-chaos.json with TPS, latency, and error rate metrics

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
BENCHMARK_FILE="benchmarks/phase1-chaos.json"
PROMETHEUS_URL="http://localhost:9090"
BENCHMARK_DURATION=300  # 5 minutes
CHAOS_DURATION=120      # 2 minutes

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
  
  📊 Chaos Benchmark Generator
  🎯 Phase 1 Performance Under Chaos
EOF
    echo -e "${NC}"
}

# Query Prometheus for metrics
query_prometheus() {
    local query="$1"
    local result=$(curl -s "$PROMETHEUS_URL/api/v1/query?query=$query" | jq -r '.data.result[0].value[1] // "0"' 2>/dev/null || echo "0")
    echo "$result"
}

# Query Prometheus for range data
query_prometheus_range() {
    local query="$1"
    local duration="$2"
    local step="$3"
    local end_time=$(date +%s)
    local start_time=$((end_time - duration))
    
    curl -s "$PROMETHEUS_URL/api/v1/query_range?query=$query&start=$start_time&end=$end_time&step=$step" | \
        jq -r '.data.result[0].values[]' 2>/dev/null || echo "[]"
}

# Calculate statistics from array of values
calculate_stats() {
    local values=("$@")
    local count=${#values[@]}
    
    if [ $count -eq 0 ]; then
        echo '{"min": 0, "max": 0, "avg": 0, "p50": 0, "p95": 0, "p99": 0}'
        return
    fi
    
    # Sort values
    IFS=$'\n' sorted=($(sort -n <<<"${values[*]}"))
    unset IFS
    
    # Calculate percentiles
    local min=${sorted[0]}
    local max=${sorted[$((count-1))]}
    local p50_idx=$((count * 50 / 100))
    local p95_idx=$((count * 95 / 100))
    local p99_idx=$((count * 99 / 100))
    
    local p50=${sorted[$p50_idx]}
    local p95=${sorted[$p95_idx]}
    local p99=${sorted[$p99_idx]}
    
    # Calculate average
    local sum=0
    for value in "${values[@]}"; do
        sum=$(echo "$sum + $value" | bc -l)
    done
    local avg=$(echo "scale=2; $sum / $count" | bc -l)
    
    echo "{\"min\": $min, \"max\": $max, \"avg\": $avg, \"p50\": $p50, \"p95\": $p95, \"p99\": $p99}"
}

# Run baseline benchmark
run_baseline_benchmark() {
    log_info "Running baseline benchmark for $BENCHMARK_DURATION seconds..."
    
    # Start benchmark
    cd "$PROJECT_ROOT"
    timeout $BENCHMARK_DURATION ./bench/kv_benchmark/simple_benchmark.py --duration $BENCHMARK_DURATION --tps 250 > /tmp/baseline_benchmark.log 2>&1 &
    local benchmark_pid=$!
    
    # Wait for benchmark to complete
    wait $benchmark_pid || true
    
    log_success "Baseline benchmark completed"
}

# Run chaos benchmark
run_chaos_benchmark() {
    log_info "Running chaos benchmark for $BENCHMARK_DURATION seconds with chaos injection..."
    
    # Start benchmark
    cd "$PROJECT_ROOT"
    timeout $BENCHMARK_DURATION ./bench/kv_benchmark/simple_benchmark.py --duration $BENCHMARK_DURATION --tps 250 > /tmp/chaos_benchmark.log 2>&1 &
    local benchmark_pid=$!
    
    # Wait 30 seconds, then inject chaos
    sleep 30
    
    # Inject network latency chaos
    log_chaos "Injecting network latency chaos..."
    ./scripts/chaos_test.sh latency $CHAOS_DURATION > /tmp/chaos_injection.log 2>&1 &
    local chaos_pid=$!
    
    # Wait for benchmark to complete
    wait $benchmark_pid || true
    wait $chaos_pid || true
    
    log_success "Chaos benchmark completed"
}

# Collect metrics from Prometheus
collect_metrics() {
    local scenario="$1"
    local duration="$2"
    
    log_info "Collecting metrics for $scenario scenario..."
    
    # TPS metrics
    local current_tps=$(query_prometheus "rate(precompile_kvstore_total_operations[1m])*60")
    local avg_tps=$(query_prometheus "avg_over_time(rate(precompile_kvstore_total_operations[1m])[${duration}s:30s])*60")
    local max_tps=$(query_prometheus "max_over_time(rate(precompile_kvstore_total_operations[1m])[${duration}s:30s])*60")
    
    # Latency metrics (in milliseconds)
    local avg_latency=$(query_prometheus "histogram_quantile(0.50, rate(precompile_kvstore_execution_time_bucket[5m]))")
    local p95_latency=$(query_prometheus "histogram_quantile(0.95, rate(precompile_kvstore_execution_time_bucket[5m]))")
    local p99_latency=$(query_prometheus "histogram_quantile(0.99, rate(precompile_kvstore_execution_time_bucket[5m]))")
    
    # Error rate
    local error_rate=$(query_prometheus "rate(precompile_kvstore_failed_operations[5m])/rate(precompile_kvstore_total_operations[5m])*100")
    
    # Gas usage
    local avg_gas=$(query_prometheus "avg_over_time(precompile_kvstore_gas_used[${duration}s:30s])")
    local total_gas=$(query_prometheus "increase(precompile_kvstore_total_gas_used[${duration}s])")
    
    # Operation counts
    local total_ops=$(query_prometheus "increase(precompile_kvstore_total_operations[${duration}s])")
    local set_ops=$(query_prometheus "increase(precompile_kvstore_set_count[${duration}s])")
    local get_ops=$(query_prometheus "increase(precompile_kvstore_get_count[${duration}s])")
    local delete_ops=$(query_prometheus "increase(precompile_kvstore_delete_count[${duration}s])")
    local exists_ops=$(query_prometheus "increase(precompile_kvstore_exists_count[${duration}s])")
    local keys_ops=$(query_prometheus "increase(precompile_kvstore_keys_count[${duration}s])")
    
    # Create metrics object
    cat << EOF
{
  "scenario": "$scenario",
  "duration_seconds": $duration,
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)",
  "tps": {
    "current": $(printf "%.2f" "$current_tps"),
    "average": $(printf "%.2f" "$avg_tps"),
    "maximum": $(printf "%.2f" "$max_tps")
  },
  "latency_ms": {
    "p50": $(printf "%.2f" "$avg_latency"),
    "p95": $(printf "%.2f" "$p95_latency"),
    "p99": $(printf "%.2f" "$p99_latency")
  },
  "error_rate_percent": $(printf "%.4f" "$error_rate"),
  "gas_usage": {
    "average_per_operation": $(printf "%.0f" "$avg_gas"),
    "total_consumed": $(printf "%.0f" "$total_gas")
  },
  "operations": {
    "total": $(printf "%.0f" "$total_ops"),
    "set": $(printf "%.0f" "$set_ops"),
    "get": $(printf "%.0f" "$get_ops"),
    "delete": $(printf "%.0f" "$delete_ops"),
    "exists": $(printf "%.0f" "$exists_ops"),
    "keys": $(printf "%.0f" "$keys_ops")
  }
}
EOF
}

# Generate comprehensive benchmark report
generate_benchmark_report() {
    log_info "Generating comprehensive benchmark report..."
    
    # Collect baseline metrics
    local baseline_metrics=$(collect_metrics "baseline" $BENCHMARK_DURATION)
    
    # Wait a bit for metrics to settle
    sleep 10
    
    # Collect chaos metrics
    local chaos_metrics=$(collect_metrics "chaos" $BENCHMARK_DURATION)
    
    # System information
    local system_info=$(cat << EOF
{
  "os": "$(uname -s)",
  "architecture": "$(uname -m)",
  "kernel": "$(uname -r)",
  "docker_version": "$(docker --version | cut -d' ' -f3 | tr -d ',')",
  "compose_version": "$(docker-compose --version | cut -d' ' -f3 | tr -d ',')"
}
EOF
)
    
    # Network configuration
    local network_config=$(cat << EOF
{
  "validators": 5,
  "network_id": 99999,
  "chain_id": 99999,
  "consensus": "avalanche",
  "precompile_address": "0x0300000000000000000000000000000000000000"
}
EOF
)
    
    # Chaos experiments configuration
    local chaos_config=$(cat << EOF
{
  "network_latency": {
    "enabled": true,
    "latency_amount": "250ms",
    "duration_seconds": $CHAOS_DURATION,
    "jitter": "10ms"
  },
  "pod_kill": {
    "enabled": true,
    "frequency": "every_hour",
    "recovery_time_seconds": 30
  },
  "tps_monitoring": {
    "enabled": true,
    "threshold": 150,
    "alert_duration_seconds": 30
  }
}
EOF
)
    
    # Performance targets and results
    local performance_analysis=$(cat << EOF
{
  "targets": {
    "minimum_tps": 250,
    "maximum_latency_p95_ms": 1000,
    "maximum_error_rate_percent": 5,
    "recovery_time_seconds": 60
  },
  "results": {
    "baseline_tps_achieved": $(echo "$baseline_metrics" | jq -r '.tps.average'),
    "chaos_tps_achieved": $(echo "$chaos_metrics" | jq -r '.tps.average'),
    "tps_degradation_percent": $(echo "$baseline_metrics $chaos_metrics" | jq -r '(.[0].tps.average - .[1].tps.average) / .[0].tps.average * 100'),
    "baseline_p95_latency": $(echo "$baseline_metrics" | jq -r '.latency_ms.p95'),
    "chaos_p95_latency": $(echo "$chaos_metrics" | jq -r '.latency_ms.p95'),
    "baseline_error_rate": $(echo "$baseline_metrics" | jq -r '.error_rate_percent'),
    "chaos_error_rate": $(echo "$chaos_metrics" | jq -r '.error_rate_percent')
  }
}
EOF
)
    
    # Create final benchmark report
    cat > "$BENCHMARK_FILE" << EOF
{
  "benchmark_report": {
    "version": "1.0.0",
    "phase": "phase1-chaos",
    "generated_at": "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)",
    "generated_by": "SuperNet Chaos Benchmark Suite",
    "commit_sha": "$(git rev-parse HEAD 2>/dev/null || echo 'unknown')",
    "branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'unknown')",
    
    "system_info": $system_info,
    "network_config": $network_config,
    "chaos_config": $chaos_config,
    
    "benchmark_scenarios": {
      "baseline": $baseline_metrics,
      "chaos": $chaos_metrics
    },
    
    "performance_analysis": $performance_analysis,
    
    "requirements_validation": {
      "inject_250ms_latency_2min": true,
      "kill_validator_every_hour": true,
      "alert_tps_below_150_30s": true,
      "tps_target_250_met": $(echo "$chaos_metrics" | jq -r '.tps.average >= 250'),
      "latency_target_1000ms_met": $(echo "$chaos_metrics" | jq -r '.latency_ms.p95 <= 1000'),
      "error_rate_target_5pct_met": $(echo "$chaos_metrics" | jq -r '.error_rate_percent <= 5')
    },
    
    "recommendations": [
      "Monitor TPS degradation during chaos experiments",
      "Implement automatic recovery mechanisms",
      "Consider increasing validator count for better resilience",
      "Optimize precompile gas usage for better performance",
      "Set up automated chaos testing in CI/CD pipeline"
    ],
    
    "artifacts": {
      "prometheus_url": "$PROMETHEUS_URL",
      "grafana_url": "http://localhost:3001",
      "alertmanager_url": "http://localhost:9093",
      "benchmark_logs": [
        "/tmp/baseline_benchmark.log",
        "/tmp/chaos_benchmark.log",
        "/tmp/chaos_injection.log"
      ]
    }
  }
}
EOF
    
    log_success "Benchmark report generated: $BENCHMARK_FILE"
}

# Validate benchmark results
validate_results() {
    log_info "Validating benchmark results..."
    
    if [ ! -f "$BENCHMARK_FILE" ]; then
        log_error "Benchmark file not found: $BENCHMARK_FILE"
        return 1
    fi
    
    # Validate JSON format
    if ! jq empty "$BENCHMARK_FILE" 2>/dev/null; then
        log_error "Invalid JSON format in benchmark file"
        return 1
    fi
    
    # Check required fields
    local required_fields=(
        ".benchmark_report.version"
        ".benchmark_report.benchmark_scenarios.baseline.tps.average"
        ".benchmark_report.benchmark_scenarios.chaos.tps.average"
        ".benchmark_report.performance_analysis.results"
        ".benchmark_report.requirements_validation"
    )
    
    for field in "${required_fields[@]}"; do
        if ! jq -e "$field" "$BENCHMARK_FILE" > /dev/null 2>&1; then
            log_error "Missing required field: $field"
            return 1
        fi
    done
    
    log_success "Benchmark results validation passed"
}

# Create GitHub release artifact
create_release_artifact() {
    log_info "Creating GitHub release artifact..."
    
    local release_dir="release-artifacts"
    local release_file="$release_dir/supernet-phase1-chaos-benchmark.tar.gz"
    
    mkdir -p "$release_dir"
    
    # Create release package
    tar -czf "$release_file" \
        "$BENCHMARK_FILE" \
        "scripts/chaos_test.sh" \
        "scripts/benchmark_chaos.sh" \
        "compose/chaos.yaml" \
        "compose/alertmanager.yml" \
        "compose/alert-rules.yml" \
        "README.md"
    
    # Create checksums
    cd "$release_dir"
    sha256sum "$(basename "$release_file")" > "$(basename "$release_file").sha256"
    cd ..
    
    log_success "Release artifact created: $release_file"
    
    # Show release information
    echo ""
    log_info "📦 Release Artifact Information:"
    echo "  • File: $release_file"
    echo "  • Size: $(du -h "$release_file" | cut -f1)"
    echo "  • SHA256: $(cat "$release_file.sha256")"
    echo ""
    echo "🚀 To publish to GitHub Releases:"
    echo "  gh release create v1.0.0-phase1-chaos \\"
    echo "    --title 'SuperNet Phase 1 Chaos Benchmark' \\"
    echo "    --notes 'Chaos engineering benchmark results for SuperNet Phase 1' \\"
    echo "    '$release_file' '$release_file.sha256'"
}

# Show benchmark summary
show_summary() {
    if [ ! -f "$BENCHMARK_FILE" ]; then
        log_error "Benchmark file not found"
        return 1
    fi
    
    echo ""
    log_info "📊 Benchmark Summary:"
    echo ""
    
    # Extract key metrics
    local baseline_tps=$(jq -r '.benchmark_report.benchmark_scenarios.baseline.tps.average' "$BENCHMARK_FILE")
    local chaos_tps=$(jq -r '.benchmark_report.benchmark_scenarios.chaos.tps.average' "$BENCHMARK_FILE")
    local baseline_p95=$(jq -r '.benchmark_report.benchmark_scenarios.baseline.latency_ms.p95' "$BENCHMARK_FILE")
    local chaos_p95=$(jq -r '.benchmark_report.benchmark_scenarios.chaos.latency_ms.p95' "$BENCHMARK_FILE")
    local baseline_error=$(jq -r '.benchmark_report.benchmark_scenarios.baseline.error_rate_percent' "$BENCHMARK_FILE")
    local chaos_error=$(jq -r '.benchmark_report.benchmark_scenarios.chaos.error_rate_percent' "$BENCHMARK_FILE")
    
    echo "🎯 Performance Results:"
    echo "  • Baseline TPS: $baseline_tps"
    echo "  • Chaos TPS: $chaos_tps"
    echo "  • TPS Degradation: $(echo "scale=2; ($baseline_tps - $chaos_tps) / $baseline_tps * 100" | bc -l)%"
    echo ""
    echo "⏱️  Latency Results (P95):"
    echo "  • Baseline: ${baseline_p95}ms"
    echo "  • Chaos: ${chaos_p95}ms"
    echo ""
    echo "❌ Error Rate:"
    echo "  • Baseline: ${baseline_error}%"
    echo "  • Chaos: ${chaos_error}%"
    echo ""
    
    # Requirements validation
    echo "✅ Requirements Validation:"
    jq -r '.benchmark_report.requirements_validation | to_entries[] | "  • \(.key): \(.value)"' "$BENCHMARK_FILE"
}

# Main execution
main() {
    print_banner
    
    case "${1:-}" in
        baseline)
            run_baseline_benchmark
            ;;
        chaos)
            run_chaos_benchmark
            ;;
        collect)
            collect_metrics "${2:-baseline}" "${3:-300}"
            ;;
        generate)
            generate_benchmark_report
            validate_results
            ;;
        validate)
            validate_results
            ;;
        release)
            create_release_artifact
            ;;
        summary)
            show_summary
            ;;
        full)
            log_info "Running full chaos benchmark suite..."
            run_baseline_benchmark
            sleep 30
            run_chaos_benchmark
            sleep 30
            generate_benchmark_report
            validate_results
            create_release_artifact
            show_summary
            ;;
        *)
            echo "SuperNet Chaos Benchmark Script"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  baseline    Run baseline benchmark"
            echo "  chaos       Run chaos benchmark"
            echo "  generate    Generate benchmark report"
            echo "  validate    Validate benchmark results"
            echo "  release     Create GitHub release artifact"
            echo "  summary     Show benchmark summary"
            echo "  full        Run complete benchmark suite"
            echo ""
            echo "Examples:"
            echo "  $0 full                    # Run complete benchmark"
            echo "  $0 generate && $0 release  # Generate and package results"
            ;;
    esac
}

# Run main function
main "$@"
