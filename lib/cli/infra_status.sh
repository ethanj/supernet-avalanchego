#!/bin/bash

# SuperNet CLI - Infrastructure Status and Health
# Contains status and health checking functions for infrastructure services

# =============================================================================
# INFRASTRUCTURE STATUS
# =============================================================================

infra_status() {
    log_step "SuperNet Infrastructure Status"

    echo ""
    print_section "Service Health"

    # Check key services with more realistic expectations
    local services=(
        "LocalNet:http://localhost:9650/ext/health"
        "Faucet:http://localhost:3000/health"
        "Explorer:http://localhost:4000"
        "GraphQL API:http://localhost:8080/healthz"
        "Prometheus:http://localhost:9090/-/healthy"
        "Grafana:http://localhost:3001/api/health"
    )

    local services_running=0
    local total_services=${#services[@]}

    for service_info in "${services[@]}"; do
        local name="${service_info%%:*}"
        local url="${service_info#*:}"

        if url_accessible "$url" 3 2; then
            echo -e "  ${GREEN}✅${NC} $name (running)"
            services_running=$((services_running + 1))
        else
            echo -e "  ${RED}❌${NC} $name (not accessible)"
        fi
    done

    echo ""
    print_section "Summary"
    if [[ $services_running -eq 0 ]]; then
        echo -e "  ${YELLOW}⚠️${NC}  No services are currently running"
        echo -e "  ${BLUE}ℹ️${NC}  To start services: $CLI_NAME infra start"
    elif [[ $services_running -eq $total_services ]]; then
        echo -e "  ${GREEN}✅${NC} All services are running ($services_running/$total_services)"
    else
        echo -e "  ${YELLOW}⚠️${NC}  Partial deployment: $services_running/$total_services services running"
    fi
}

# =============================================================================
# INFRASTRUCTURE HEALTH
# =============================================================================

infra_health() {
    log_step "Performing comprehensive health check..."

    local all_healthy=true

    # Detailed health checks
    local health_checks=(
        "LocalNet RPC:http://localhost:9650/ext/bc/C/rpc:POST:{\"jsonrpc\":\"2.0\",\"method\":\"eth_chainId\",\"params\":[],\"id\":1}"
        "Faucet API:http://localhost:3000/api/status:GET:"
        "Explorer:http://localhost:4000:GET:"
        "GraphQL API:http://localhost:8080/v1/graphql:POST:{\"query\":\"{ __schema { queryType { name } } }\"}"
    )

    for check_info in "${health_checks[@]}"; do
        local name="${check_info%%:*}"
        local url="${check_info#*:}"
        url="${url%%:*}"
        local method_and_data="${check_info#*:*:}"
        local method="${method_and_data%%:*}"
        local data="${method_and_data#*:}"

        log_info "Checking $name..."

        local result
        if [[ "$method" == "POST" && -n "$data" ]]; then
            result=$(curl -f -s -X POST "$url" -H "Content-Type: application/json" -d "$data" 2>/dev/null || echo "FAILED")
        else
            result=$(curl -f -s "$url" 2>/dev/null || echo "FAILED")
        fi

        if [[ "$result" != "FAILED" ]]; then
            log_success "$name is healthy"
        else
            log_error "$name is unhealthy"
            all_healthy=false
        fi
    done

    if [[ "$all_healthy" == "true" ]]; then
        log_success "All services are healthy"
        return 0
    else
        log_error "Some services are unhealthy"
        return 1
    fi
}
