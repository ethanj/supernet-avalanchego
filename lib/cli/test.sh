#!/bin/bash

# SuperNet CLI - Test Commands
# Testing and validation functionality

# =============================================================================
# TEST HELP
# =============================================================================

test_help() {
    print_supernet_banner

    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME test <subcommand> [options]

${WHITE}SUBCOMMANDS${NC}
    ${CYAN}performance${NC}  Run performance benchmarks
    ${CYAN}chaos${NC}        Run chaos engineering tests
    ${CYAN}integration${NC}  Run integration tests
    ${CYAN}smoke${NC}        Run smoke tests

${WHITE}PERFORMANCE OPTIONS${NC}
    --duration <seconds>    Test duration (default: 120)
    --tps <target>         Target TPS (default: 250)
    --operations <count>   Number of operations (default: 1000)
    --report              Generate detailed report

${WHITE}CHAOS OPTIONS${NC}
    --scenario <name>     Chaos scenario (network, validator, load)
    --duration <seconds>  Test duration (default: 300)
    --intensity <level>   Chaos intensity (low, medium, high)

${WHITE}EXAMPLES${NC}
    $CLI_NAME test performance                    # Run performance tests
    $CLI_NAME test performance --duration 300    # 5-minute performance test
    $CLI_NAME test chaos --scenario network      # Network chaos test
    $CLI_NAME test integration                    # Run integration tests
    $CLI_NAME test smoke                         # Quick smoke test

EOF
}

# =============================================================================
# PERFORMANCE TESTING
# =============================================================================

test_performance() {
    local duration=120
    local target_tps=250
    local operations=1000
    local generate_report=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --duration)
                duration="$2"
                shift 2
                ;;
            --tps)
                target_tps="$2"
                shift 2
                ;;
            --operations)
                operations="$2"
                shift 2
                ;;
            --report)
                generate_report=true
                shift
                ;;
            --help|-h)
                test_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    log_step "Running performance tests..."
    log_info "Duration: ${duration}s, Target TPS: $target_tps, Operations: $operations"

    # Check prerequisites
    check_prerequisites curl jq

    # Ensure LocalNet is running
    if ! url_accessible "http://localhost:9650/ext/health" 5; then
        log_error "LocalNet is not running. Start it with: $CLI_NAME infra start --localnet"
        return 1
    fi

    # Run native performance validation
    _run_native_performance_test "$duration" "$target_tps" "$operations"

    # Generate report if requested
    if [[ "$generate_report" == "true" ]]; then
        _generate_performance_report
    fi

    log_success "Performance tests completed"
}

# Run native performance test
_run_native_performance_test() {
    local duration="$1"
    local target_tps="$2"
    local operations="$3"

    log_info "Running native performance validation..."

    # Create results directory
    local results_dir="performance-results"
    ensure_dir "$results_dir"

    # Check validator health
    _check_validator_health

    # Run KV precompile performance test
    _run_kv_performance_test "$duration" "$target_tps" "$operations"

    # Analyze results
    _analyze_performance_results "$duration" "$target_tps"
}

# Check validator health
_check_validator_health() {
    log_info "Checking validator health..."

    local healthy_validators=0
    local validator_ports=(9650 9652 9654 9656 9658)

    for port in "${validator_ports[@]}"; do
        if url_accessible "http://localhost:$port/ext/health" 3; then
            healthy_validators=$((healthy_validators + 1))
            log_debug "Validator on port $port is healthy"
        else
            log_warn "Validator on port $port is not responding"
        fi
    done

    if [[ $healthy_validators -lt 3 ]]; then
        log_error "Only $healthy_validators/5 validators healthy. Need at least 3 for reliable testing."
        log_info "Try starting infrastructure: $CLI_NAME infra start"
        return 1
    fi

    log_success "$healthy_validators/5 validators are healthy"
}

# Run KV precompile performance test
_run_kv_performance_test() {
    local duration="$1"
    local target_tps="$2"
    local operations="$3"

    log_info "Running KV precompile performance test..."
    log_info "Duration: ${duration}s, Target TPS: $target_tps, Operations: $operations"

    local rpc_url="http://localhost:9650/ext/bc/C/rpc"
    local kv_address="$SUPERNET_KV_ADDRESS"
    local start_time=$(date +%s)
    local end_time=$((start_time + duration))
    local operation_count=0
    local error_count=0

    # Test data
    local test_key="performance_test_$(date +%s)"
    local test_value="test_value_$(date +%s)"

    log_info "Starting performance test loop..."

    while [[ $(date +%s) -lt $end_time && $operation_count -lt $operations ]]; do
        # Perform KV set operation
        local set_result
        set_result=$(curl -s -X POST "$rpc_url" \
            -H "Content-Type: application/json" \
            -d "{
                \"jsonrpc\":\"2.0\",
                \"method\":\"eth_call\",
                \"params\":[{
                    \"to\":\"$kv_address\",
                    \"data\":\"0x$(printf '%s' "set" | xxd -p)$(printf '%-64s' "$test_key" | xxd -p)$(printf '%-64s' "$test_value" | xxd -p)\"
                },\"latest\"],
                \"id\":1
            }" 2>/dev/null)

        if [[ "$set_result" == *"error"* ]]; then
            error_count=$((error_count + 1))
        fi

        operation_count=$((operation_count + 1))

        # Progress update every 100 operations
        if [[ $((operation_count % 100)) -eq 0 ]]; then
            local elapsed=$(($(date +%s) - start_time))
            local current_tps=$((operation_count / elapsed))
            log_debug "Progress: $operation_count operations, ${current_tps} TPS, ${error_count} errors"
        fi

        # Small delay to prevent overwhelming the network
        sleep 0.01
    done

    local actual_duration=$(($(date +%s) - start_time))
    local actual_tps=$((operation_count / actual_duration))
    local error_rate=$((error_count * 100 / operation_count))

    log_info "Performance test completed:"
    log_info "  Operations: $operation_count"
    log_info "  Duration: ${actual_duration}s"
    log_info "  Actual TPS: $actual_tps"
    log_info "  Error Rate: ${error_rate}%"

    # Store results for analysis
    export PERF_OPERATIONS="$operation_count"
    export PERF_DURATION="$actual_duration"
    export PERF_TPS="$actual_tps"
    export PERF_ERROR_RATE="$error_rate"
}

# Analyze performance results
_analyze_performance_results() {
    local target_duration="$1"
    local target_tps="$2"

    log_info "Analyzing performance results..."

    local actual_tps="${PERF_TPS:-0}"
    local error_rate="${PERF_ERROR_RATE:-100}"
    local operations="${PERF_OPERATIONS:-0}"

    # Performance thresholds
    local tps_threshold=$((target_tps * 80 / 100))  # 80% of target
    local error_threshold=5  # 5% error rate

    local passed_tests=0
    local total_tests=3

    # Test 1: TPS Performance
    if [[ $actual_tps -ge $tps_threshold ]]; then
        log_success "TPS Test: PASSED ($actual_tps >= $tps_threshold)"
        passed_tests=$((passed_tests + 1))
    else
        log_error "TPS Test: FAILED ($actual_tps < $tps_threshold)"
    fi

    # Test 2: Error Rate
    if [[ $error_rate -le $error_threshold ]]; then
        log_success "Error Rate Test: PASSED (${error_rate}% <= ${error_threshold}%)"
        passed_tests=$((passed_tests + 1))
    else
        log_error "Error Rate Test: FAILED (${error_rate}% > ${error_threshold}%)"
    fi

    # Test 3: Operation Count
    local min_operations=$((target_tps * target_duration / 2))  # At least 50% of target
    if [[ $operations -ge $min_operations ]]; then
        log_success "Operations Test: PASSED ($operations >= $min_operations)"
        passed_tests=$((passed_tests + 1))
    else
        log_error "Operations Test: FAILED ($operations < $min_operations)"
    fi

    # Overall result
    echo ""
    if [[ $passed_tests -eq $total_tests ]]; then
        log_success "Performance validation: PASSED ($passed_tests/$total_tests tests)"
        return 0
    else
        log_error "Performance validation: FAILED ($passed_tests/$total_tests tests passed)"
        return 1
    fi
}

# Generate performance report
_generate_performance_report() {
    log_info "Generating performance report..."

    local report_file="performance-results/performance-report-$(date +%Y%m%d_%H%M%S).json"

    # Create comprehensive report
    cat > "$report_file" << EOF
{
    "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
    "test_type": "native_performance",
    "configuration": {
        "target_tps": ${TARGET_TPS:-250},
        "target_duration": ${DURATION:-120},
        "operations": ${OPERATIONS:-1000}
    },
    "results": {
        "actual_tps": ${PERF_TPS:-0},
        "actual_duration": ${PERF_DURATION:-0},
        "total_operations": ${PERF_OPERATIONS:-0},
        "error_rate_percent": ${PERF_ERROR_RATE:-0}
    },
    "validation": {
        "tps_passed": $([ "${PERF_TPS:-0}" -ge "$((${TARGET_TPS:-250} * 80 / 100))" ] && echo "true" || echo "false"),
        "error_rate_passed": $([ "${PERF_ERROR_RATE:-100}" -le "5" ] && echo "true" || echo "false"),
        "operations_passed": $([ "${PERF_OPERATIONS:-0}" -ge "$((${TARGET_TPS:-250} * ${DURATION:-120} / 2))" ] && echo "true" || echo "false")
    },
    "environment": {
        "network_id": "${SUPERNET_NETWORK_ID:-99999}",
        "chain_id": "${SUPERNET_CHAIN_ID:-99999}",
        "kv_address": "${SUPERNET_KV_ADDRESS:-0x0300000000000000000000000000000000000001}"
    }
}
EOF

    log_success "Performance report saved: $report_file"

    # Show summary
    if command_exists jq; then
        echo ""
        log_info "Performance Summary:"
        jq -r '.results | to_entries[] | "  \(.key): \(.value)"' "$report_file"
    fi
}

# =============================================================================
# CHAOS TESTING
# =============================================================================

test_chaos() {
    local scenario="network"
    local duration=300
    local intensity="medium"

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --scenario)
                scenario="$2"
                shift 2
                ;;
            --duration)
                duration="$2"
                shift 2
                ;;
            --intensity)
                intensity="$2"
                shift 2
                ;;
            --help|-h)
                test_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    log_step "Running chaos engineering tests..."
    log_info "Scenario: $scenario, Duration: ${duration}s, Intensity: $intensity"

    # Check prerequisites
    check_prerequisites docker curl

    # Ensure infrastructure is running
    if ! url_accessible "http://localhost:9650/ext/health" 5; then
        log_error "Infrastructure is not running. Start it with: $CLI_NAME infra start"
        return 1
    fi

    # Run the appropriate chaos test script
    case "$scenario" in
        network)
            _run_network_chaos "$duration" "$intensity"
            ;;
        validator)
            _run_validator_chaos "$duration" "$intensity"
            ;;
        load)
            _run_load_chaos "$duration" "$intensity"
            ;;
        *)
            log_error "Unknown chaos scenario: $scenario"
            log_info "Available scenarios: network, validator, load"
            return 1
            ;;
    esac

    log_success "Chaos tests completed"
}

# Run network chaos tests
_run_network_chaos() {
    local duration="$1"
    local intensity="$2"

    log_info "Running network chaos scenario..."

    local chaos_script="$SUPERNET_SCRIPTS_DIR/chaos_test.sh"
    if [[ -f "$chaos_script" ]]; then
        export CHAOS_DURATION="$duration"
        export CHAOS_INTENSITY="$intensity"
        "$chaos_script" network
    else
        log_error "Chaos test script not found: $chaos_script"
        return 1
    fi
}

# Run validator chaos tests
_run_validator_chaos() {
    local duration="$1"
    local intensity="$2"

    log_info "Running validator chaos scenario..."

    # Implement validator chaos logic
    log_warn "Validator chaos scenario not yet implemented"
}

# Run load chaos tests
_run_load_chaos() {
    local duration="$1"
    local intensity="$2"

    log_info "Running load chaos scenario..."

    local benchmark_script="$SUPERNET_SCRIPTS_DIR/benchmark_chaos.sh"
    if [[ -f "$benchmark_script" ]]; then
        export BENCHMARK_DURATION="$duration"
        export BENCHMARK_INTENSITY="$intensity"
        "$benchmark_script"
    else
        log_error "Benchmark chaos script not found: $benchmark_script"
        return 1
    fi
}

# =============================================================================
# INTEGRATION TESTING
# =============================================================================

test_integration() {
    log_step "Running integration tests..."

    # Check prerequisites
    check_prerequisites curl jq

    # Ensure infrastructure is running
    if ! url_accessible "http://localhost:9650/ext/health" 5; then
        log_error "Infrastructure is not running. Start it with: $CLI_NAME infra start"
        return 1
    fi

    # Run integration test script
    local integration_script="$SUPERNET_SCRIPTS_DIR/integration-test.sh"
    if [[ -f "$integration_script" ]]; then
        "$integration_script"
    else
        log_error "Integration test script not found: $integration_script"
        return 1
    fi

    # Run additional integration tests
    _test_kv_precompile_integration
    _test_api_integration

    log_success "Integration tests completed"
}

# Test KV precompile integration
_test_kv_precompile_integration() {
    log_info "Testing KV precompile integration..."

    local rpc_url="http://localhost:9650/ext/bc/C/rpc"
    local kv_address="$SUPERNET_KV_ADDRESS"

    # Test chain ID
    local chain_id
    chain_id=$(curl -s -X POST "$rpc_url" \
        -H "Content-Type: application/json" \
        -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' | \
        jq -r '.result')

    if [[ "$chain_id" == "0x1869f" ]]; then  # 99999 in hex
        log_success "Chain ID validation passed"
    else
        log_error "Chain ID validation failed: expected 0x1869f, got $chain_id"
        return 1
    fi

    # Test KV precompile exists call
    local exists_result
    exists_result=$(curl -s -X POST "$rpc_url" \
        -H "Content-Type: application/json" \
        -d "{\"jsonrpc\":\"2.0\",\"method\":\"eth_call\",\"params\":[{\"to\":\"$kv_address\",\"data\":\"0x9013e617000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000\"},\"latest\"],\"id\":1}" | \
        jq -r '.result')

    if [[ -n "$exists_result" && "$exists_result" != "null" ]]; then
        log_success "KV precompile integration test passed"
    else
        log_error "KV precompile integration test failed"
        return 1
    fi
}

# Test API integration
_test_api_integration() {
    log_info "Testing API integration..."

    # Test GraphQL API
    if url_accessible "http://localhost:8080/v1/graphql" 5; then
        local graphql_result
        graphql_result=$(curl -s -X POST "http://localhost:8080/v1/graphql" \
            -H "Content-Type: application/json" \
            -d '{"query": "{ __schema { queryType { name } } }"}' | \
            jq -r '.data.schema.queryType.name')

        if [[ "$graphql_result" == "query_root" ]]; then
            log_success "GraphQL API integration test passed"
        else
            log_error "GraphQL API integration test failed"
            return 1
        fi
    else
        log_warn "GraphQL API not available, skipping test"
    fi

    # Test Faucet API
    if url_accessible "http://localhost:3000/api/status" 5; then
        local faucet_result
        faucet_result=$(curl -s "http://localhost:3000/api/status" | jq -r '.status')

        if [[ "$faucet_result" == "healthy" ]]; then
            log_success "Faucet API integration test passed"
        else
            log_error "Faucet API integration test failed"
            return 1
        fi
    else
        log_warn "Faucet API not available, skipping test"
    fi
}

# =============================================================================
# SMOKE TESTING
# =============================================================================

test_smoke() {
    log_step "Running smoke tests..."

    # Quick health checks
    local services=(
        "LocalNet:http://localhost:9650/ext/health"
        "Faucet:http://localhost:3000/health"
        "Explorer:http://localhost:4000"
        "GraphQL API:http://localhost:8080/healthz"
    )

    local all_passed=true

    for service_info in "${services[@]}"; do
        local name="${service_info%%:*}"
        local url="${service_info#*:}"

        log_info "Smoke testing $name..."

        if url_accessible "$url" 10; then
            log_success "$name smoke test passed"
        else
            log_error "$name smoke test failed"
            all_passed=false
        fi
    done

    # Run smoke deploy script if available
    local smoke_script="$SUPERNET_SCRIPTS_DIR/smoke-deploy.sh"
    if [[ -f "$smoke_script" ]]; then
        log_info "Running smoke deployment test..."
        "$smoke_script"
    fi

    if [[ "$all_passed" == "true" ]]; then
        log_success "All smoke tests passed"
        return 0
    else
        log_error "Some smoke tests failed"
        return 1
    fi
}
