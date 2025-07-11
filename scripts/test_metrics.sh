#!/bin/bash

# SuperNet KV Precompile Metrics Test Script
# Tests that Prometheus metrics are properly exposed and KV precompile metrics are available

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
VALIDATOR_ENDPOINTS=(
    "http://localhost:9650"
    "http://localhost:9652"
    "http://localhost:9654"
    "http://localhost:9656"
    "http://localhost:9658"
)
PROMETHEUS_ENDPOINT="http://localhost:9090"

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

# Test Prometheus endpoint
test_prometheus() {
    log_info "Testing Prometheus endpoint..."
    
    if curl -s -f "$PROMETHEUS_ENDPOINT/api/v1/query?query=up" > /dev/null; then
        log_success "Prometheus is accessible at $PROMETHEUS_ENDPOINT"
    else
        log_error "Prometheus is not accessible at $PROMETHEUS_ENDPOINT"
        return 1
    fi
}

# Test validator metrics endpoints
test_validator_metrics() {
    log_info "Testing validator metrics endpoints..."
    
    local success_count=0
    local total_count=${#VALIDATOR_ENDPOINTS[@]}
    
    for endpoint in "${VALIDATOR_ENDPOINTS[@]}"; do
        local metrics_url="$endpoint/ext/metrics"
        
        if curl -s -f "$metrics_url" > /dev/null; then
            log_success "Validator metrics accessible at $metrics_url"
            ((success_count++))
        else
            log_warning "Validator metrics not accessible at $metrics_url"
        fi
    done
    
    log_info "Validator metrics: $success_count/$total_count accessible"
    
    if [ $success_count -eq 0 ]; then
        log_error "No validator metrics endpoints are accessible"
        return 1
    fi
}

# Test KV precompile metrics
test_kv_metrics() {
    log_info "Testing KV precompile metrics..."
    
    # Get metrics from first available validator
    local metrics_data=""
    for endpoint in "${VALIDATOR_ENDPOINTS[@]}"; do
        local metrics_url="$endpoint/ext/metrics"
        if metrics_data=$(curl -s -f "$metrics_url"); then
            break
        fi
    done
    
    if [ -z "$metrics_data" ]; then
        log_error "Could not retrieve metrics from any validator"
        return 1
    fi
    
    # Check for KV precompile metrics
    local kv_metrics=(
        "precompile_kvstore_set_count"
        "precompile_kvstore_get_count"
        "precompile_kvstore_delete_count"
        "precompile_kvstore_exists_count"
        "precompile_kvstore_keys_count"
        "precompile_kvstore_total_operations"
        "precompile_kvstore_total_gas_used"
    )
    
    local found_metrics=0
    for metric in "${kv_metrics[@]}"; do
        if echo "$metrics_data" | grep -q "$metric"; then
            log_success "Found KV metric: $metric"
            ((found_metrics++))
        else
            log_warning "KV metric not found: $metric"
        fi
    done
    
    log_info "KV precompile metrics: $found_metrics/${#kv_metrics[@]} found"
    
    if [ $found_metrics -eq 0 ]; then
        log_warning "No KV precompile metrics found (may appear after first operations)"
    else
        log_success "KV precompile metrics are being exposed"
    fi
}

# Test Prometheus queries for KV metrics
test_prometheus_queries() {
    log_info "Testing Prometheus queries for KV metrics..."
    
    # Test basic Prometheus connectivity
    if ! curl -s -f "$PROMETHEUS_ENDPOINT/api/v1/query?query=up" > /dev/null; then
        log_warning "Prometheus not accessible, skipping query tests"
        return 0
    fi
    
    # Test queries for KV metrics
    local queries=(
        "precompile_kvstore_total_operations"
        "precompile_kvstore_total_gas_used"
        "rate(precompile_kvstore_set_count[5m])"
        "rate(precompile_kvstore_get_count[5m])"
    )
    
    local successful_queries=0
    for query in "${queries[@]}"; do
        local encoded_query=$(echo "$query" | sed 's/ /%20/g')
        local response=$(curl -s "$PROMETHEUS_ENDPOINT/api/v1/query?query=$encoded_query")
        
        if echo "$response" | grep -q '"status":"success"'; then
            log_success "Prometheus query successful: $query"
            ((successful_queries++))
        else
            log_warning "Prometheus query failed: $query"
        fi
    done
    
    log_info "Prometheus queries: $successful_queries/${#queries[@]} successful"
}

# Generate sample KV operations to create metrics
generate_sample_metrics() {
    log_info "Generating sample KV operations to create metrics..."
    
    # Find an accessible validator endpoint
    local rpc_endpoint=""
    for endpoint in "${VALIDATOR_ENDPOINTS[@]}"; do
        if curl -s -f "$endpoint/ext/health" > /dev/null; then
            rpc_endpoint="$endpoint/ext/bc/C/rpc"
            break
        fi
    done
    
    if [ -z "$rpc_endpoint" ]; then
        log_warning "No accessible validator found, skipping sample operations"
        return 0
    fi
    
    log_info "Using RPC endpoint: $rpc_endpoint"
    
    # Sample KV operations (simplified - would need proper ABI encoding in practice)
    local kv_address="0x0300000000000000000000000000000000000000"
    
    # Test exists operation (read-only, should work)
    local exists_data="0x9013e617$(printf '%064s' '1234567890abcdef' | tr ' ' '0')"
    
    local response=$(curl -s -X POST "$rpc_endpoint" \
        -H "Content-Type: application/json" \
        -d "{
            \"jsonrpc\": \"2.0\",
            \"method\": \"eth_call\",
            \"params\": [{
                \"to\": \"$kv_address\",
                \"data\": \"$exists_data\"
            }, \"latest\"],
            \"id\": 1
        }")
    
    if echo "$response" | grep -q '"result"'; then
        log_success "Sample KV operation executed successfully"
    else
        log_warning "Sample KV operation may have failed"
    fi
}

# Main test execution
main() {
    echo -e "${BLUE}🧪 SuperNet KV Precompile Metrics Test${NC}"
    echo -e "${BLUE}======================================${NC}"
    
    local test_results=()
    
    # Run tests
    if test_prometheus; then
        test_results+=("✅ Prometheus")
    else
        test_results+=("❌ Prometheus")
    fi
    
    if test_validator_metrics; then
        test_results+=("✅ Validator Metrics")
    else
        test_results+=("❌ Validator Metrics")
    fi
    
    # Generate sample operations
    generate_sample_metrics
    
    # Wait a moment for metrics to be updated
    sleep 2
    
    test_kv_metrics
    test_results+=("ℹ️  KV Metrics")
    
    test_prometheus_queries
    test_results+=("ℹ️  Prometheus Queries")
    
    # Summary
    echo ""
    echo -e "${BLUE}📊 Test Results Summary${NC}"
    echo -e "${BLUE}=======================${NC}"
    
    for result in "${test_results[@]}"; do
        echo -e "$result"
    done
    
    echo ""
    echo -e "${BLUE}📋 Next Steps${NC}"
    echo "1. Run KV operations to generate metrics:"
    echo "   python3 bench/kv_benchmark/simple_benchmark.py --duration 30"
    echo ""
    echo "2. View metrics in Prometheus:"
    echo "   Open http://localhost:9090 and search for 'precompile_kvstore'"
    echo ""
    echo "3. Check specific KV metrics:"
    for endpoint in "${VALIDATOR_ENDPOINTS[@]}"; do
        echo "   curl $endpoint/ext/metrics | grep precompile_kvstore"
        break
    done
    
    echo ""
    log_success "Metrics test completed!"
}

# Run main function
main "$@"
