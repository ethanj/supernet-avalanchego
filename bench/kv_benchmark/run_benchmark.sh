#!/bin/bash

# SuperNet KV Precompile Benchmark Runner
# Runs comprehensive load tests against the KV precompile

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="$SCRIPT_DIR/results"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
REPORT_FILE="$RESULTS_DIR/benchmark_report_$TIMESTAMP.json"
HTML_REPORT="$RESULTS_DIR/benchmark_report_$TIMESTAMP.html"

# Benchmark targets
TARGET_TPS=250
TEST_DURATION="2m"
RAMP_UP_TIME="30s"
RAMP_DOWN_TIME="30s"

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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check k6
    if ! command -v k6 &> /dev/null; then
        log_error "k6 is not installed"
        log_info "Install k6: https://k6.io/docs/getting-started/installation/"
        exit 1
    fi
    
    # Check jq for JSON processing
    if ! command -v jq &> /dev/null; then
        log_warning "jq is not installed (optional for report processing)"
    fi
    
    # Check if LocalNet is running
    if ! curl -s http://localhost:9650/ext/health > /dev/null; then
        log_error "LocalNet is not running on localhost:9650"
        log_info "Start LocalNet with: ./scripts/localnet.sh start"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Setup results directory
setup_results_dir() {
    mkdir -p "$RESULTS_DIR"
    log_info "Results will be saved to: $RESULTS_DIR"
}

# Run load test
run_load_test() {
    log_info "Running KV precompile load test..."
    log_info "Target: ≥$TARGET_TPS TPS for $TEST_DURATION"
    
    k6 run \
        --config "$SCRIPT_DIR/config.json" \
        --out json="$REPORT_FILE" \
        --summary-export="$RESULTS_DIR/summary_$TIMESTAMP.json" \
        "$SCRIPT_DIR/kv_load_test.js"
    
    local exit_code=$?
    
    if [ $exit_code -eq 0 ]; then
        log_success "Load test completed successfully"
    else
        log_error "Load test failed with exit code $exit_code"
        return $exit_code
    fi
}

# Run stress test
run_stress_test() {
    log_info "Running KV precompile stress test..."
    
    k6 run \
        --scenario kv_stress_test \
        --out json="$RESULTS_DIR/stress_$TIMESTAMP.json" \
        "$SCRIPT_DIR/kv_load_test.js"
    
    local exit_code=$?
    
    if [ $exit_code -eq 0 ]; then
        log_success "Stress test completed successfully"
    else
        log_error "Stress test failed with exit code $exit_code"
        return $exit_code
    fi
}

# Run spike test
run_spike_test() {
    log_info "Running KV precompile spike test..."
    
    k6 run \
        --scenario kv_spike_test \
        --out json="$RESULTS_DIR/spike_$TIMESTAMP.json" \
        "$SCRIPT_DIR/kv_load_test.js"
    
    local exit_code=$?
    
    if [ $exit_code -eq 0 ]; then
        log_success "Spike test completed successfully"
    else
        log_error "Spike test failed with exit code $exit_code"
        return $exit_code
    fi
}

# Generate HTML report
generate_html_report() {
    if command -v jq &> /dev/null && [ -f "$REPORT_FILE" ]; then
        log_info "Generating HTML report..."
        
        cat > "$HTML_REPORT" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>SuperNet KV Precompile Benchmark Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .metric { margin: 10px 0; padding: 10px; border-left: 4px solid #007acc; }
        .success { border-left-color: #28a745; }
        .warning { border-left-color: #ffc107; }
        .error { border-left-color: #dc3545; }
        table { border-collapse: collapse; width: 100%; margin: 20px 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <div class="header">
        <h1>SuperNet KV Precompile Benchmark Report</h1>
        <p>Generated: $(date)</p>
        <p>Target: ≥250 TPS for 2 minutes</p>
    </div>
    
    <h2>Test Summary</h2>
    <div id="summary">
        <!-- Summary will be populated by JavaScript -->
    </div>
    
    <h2>Performance Metrics</h2>
    <div id="metrics">
        <!-- Metrics will be populated by JavaScript -->
    </div>
    
    <script>
        // Report data will be injected here
        const reportData = {};
        
        // Populate summary and metrics
        document.getElementById('summary').innerHTML = '<p>Processing report data...</p>';
        document.getElementById('metrics').innerHTML = '<p>Processing metrics...</p>';
    </script>
</body>
</html>
EOF
        
        log_success "HTML report generated: $HTML_REPORT"
    else
        log_warning "Cannot generate HTML report (missing jq or report file)"
    fi
}

# Analyze results
analyze_results() {
    if [ -f "$REPORT_FILE" ] && command -v jq &> /dev/null; then
        log_info "Analyzing benchmark results..."
        
        # Extract key metrics
        local total_requests=$(jq '[.[] | select(.type=="Point" and .metric=="http_reqs")] | length' "$REPORT_FILE")
        local avg_duration=$(jq '[.[] | select(.type=="Point" and .metric=="http_req_duration")] | map(.data.value) | add / length' "$REPORT_FILE")
        local error_rate=$(jq '[.[] | select(.type=="Point" and .metric=="http_req_failed")] | map(.data.value) | add / length * 100' "$REPORT_FILE")
        
        echo ""
        log_info "=== BENCHMARK RESULTS ==="
        echo "Total Requests: $total_requests"
        echo "Average Duration: ${avg_duration}ms"
        echo "Error Rate: ${error_rate}%"
        
        # Check if we met the TPS target
        local test_duration_seconds=120  # 2 minutes
        local actual_tps=$(echo "scale=2; $total_requests / $test_duration_seconds" | bc -l)
        
        echo "Actual TPS: $actual_tps"
        
        if (( $(echo "$actual_tps >= $TARGET_TPS" | bc -l) )); then
            log_success "✅ TPS target achieved: $actual_tps ≥ $TARGET_TPS"
        else
            log_warning "⚠️  TPS target not met: $actual_tps < $TARGET_TPS"
        fi
        
        echo ""
    else
        log_warning "Cannot analyze results (missing jq or report file)"
    fi
}

# Show help
show_help() {
    echo "SuperNet KV Precompile Benchmark Runner"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  load      Run load test (default)"
    echo "  stress    Run stress test"
    echo "  spike     Run spike test"
    echo "  all       Run all tests"
    echo "  analyze   Analyze existing results"
    echo "  help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 load"
    echo "  $0 all"
    echo "  $0 analyze"
}

# Main execution
main() {
    local command="${1:-load}"
    
    case "$command" in
        load)
            check_prerequisites
            setup_results_dir
            run_load_test
            analyze_results
            generate_html_report
            ;;
        stress)
            check_prerequisites
            setup_results_dir
            run_stress_test
            analyze_results
            ;;
        spike)
            check_prerequisites
            setup_results_dir
            run_spike_test
            analyze_results
            ;;
        all)
            check_prerequisites
            setup_results_dir
            run_load_test
            sleep 30  # Cool down between tests
            run_stress_test
            sleep 30
            run_spike_test
            analyze_results
            generate_html_report
            ;;
        analyze)
            if [ -f "$RESULTS_DIR"/*.json ]; then
                REPORT_FILE=$(ls -t "$RESULTS_DIR"/benchmark_report_*.json | head -1)
                analyze_results
            else
                log_error "No benchmark results found in $RESULTS_DIR"
                exit 1
            fi
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
