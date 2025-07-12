#!/bin/bash

# SuperNet CLI - Infrastructure Start Operations
# Contains all start-related functions for infrastructure services

# =============================================================================
# INFRASTRUCTURE START
# =============================================================================

infra_start() {
    local start_full=true
    local start_localnet=false
    local start_explorer=false
    local start_monitoring=false
    local start_faucet=false
    local start_apis=false
    local environment="local"

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --full)
                start_full=true
                shift
                ;;
            --localnet)
                start_full=false
                start_localnet=true
                environment="local"
                shift
                ;;
            --testnet)
                start_full=false
                start_localnet=true
                environment="testnet"
                shift
                ;;
            --fuji)
                start_full=false
                start_localnet=true
                environment="fuji"
                shift
                ;;
            --mainnet)
                start_full=false
                start_localnet=true
                environment="mainnet"
                shift
                ;;
            --explorer)
                start_full=false
                start_explorer=true
                shift
                ;;
            --monitoring)
                start_full=false
                start_monitoring=true
                shift
                ;;
            --faucet)
                start_full=false
                start_faucet=true
                shift
                ;;
            --apis)
                start_full=false
                start_apis=true
                shift
                ;;
            --env)
                environment="$2"
                shift 2
                ;;
            --help|-h)
                infra_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    # Load environment-specific configuration
    _load_environment_config "$environment"

    log_step "Starting SuperNet infrastructure..."

    # Check prerequisites
    check_prerequisites docker docker-compose curl
    docker_check

    # Start services based on options
    if [[ "$start_full" == "true" ]]; then
        _start_full_stack
    else
        if [[ "$start_localnet" == "true" ]]; then
            _start_localnet
        fi
        if [[ "$start_explorer" == "true" ]]; then
            _start_explorer
        fi
        if [[ "$start_monitoring" == "true" ]]; then
            _start_monitoring
        fi
        if [[ "$start_faucet" == "true" ]]; then
            _start_faucet
        fi
        if [[ "$start_apis" == "true" ]]; then
            _start_apis
        fi
    fi

    log_success "Infrastructure startup completed"
}

# Start full stack
_start_full_stack() {
    log_info "Starting complete SuperNet stack..."

    # Use the main Docker Compose file
    local compose_file="$SUPERNET_ROOT/docker-compose.tooling.yaml"

    if [[ ! -f "$compose_file" ]]; then
        log_error "Docker Compose file not found: $compose_file"
        log_info "Expected location: $compose_file"
        return 1
    fi

    # Check for .env file
    local env_file="$SUPERNET_ROOT/.env"
    if [[ ! -f "$env_file" ]]; then
        log_warn ".env file not found, using defaults"
        if [[ -f "$SUPERNET_ROOT/.env.sample" ]]; then
            log_info "Copying .env.sample to .env"
            cp "$SUPERNET_ROOT/.env.sample" "$env_file"
        fi
    fi

    # Start all services
    log_info "Starting services with docker-compose..."
    cd "$SUPERNET_ROOT"
    docker-compose -f docker-compose.tooling.yaml up -d

    # Wait for key services to be ready
    log_info "Waiting for services to be ready..."

    # Wait for LocalNet (primary service)
    if wait_for_service "http://localhost:9650/ext/health" 60 2 "LocalNet"; then
        log_success "LocalNet is ready"
    else
        log_warn "LocalNet may still be starting up"
    fi

    # Check other services (don't fail if they're not ready)
    local optional_services=(
        "Faucet:http://localhost:3000/health"
        "Explorer:http://localhost:4000"
        "GraphQL API:http://localhost:8080/healthz"
    )

    for service_info in "${optional_services[@]}"; do
        local name="${service_info%%:*}"
        local url="${service_info#*:}"

        if wait_for_service "$url" 30 2 "$name"; then
            log_success "$name is ready"
        else
            log_info "$name is still starting (this is normal)"
        fi
    done

    log_success "Infrastructure startup completed"
    log_info "Use '$CLI_NAME infra status' to check service status"
}

# Start LocalNet only
_start_localnet() {
    local environment="${SUPERNET_ENVIRONMENT:-local}"
    log_info "Starting LocalNet for environment: $environment"

    # Choose compose file based on environment
    local compose_file
    case "$environment" in
        local)
            compose_file="$SUPERNET_ROOT/compose/localnet-local.yaml"
            ;;
        testnet|fuji|mainnet)
            compose_file="$SUPERNET_ROOT/compose/localnet.yaml"
            ;;
        *)
            log_error "Unknown environment: $environment"
            return 1
            ;;
    esac

    if [[ ! -f "$compose_file" ]]; then
        log_error "LocalNet compose file not found: $compose_file"
        return 1
    fi

    cd "$SUPERNET_ROOT"
    docker-compose -f "$compose_file" up -d

    # For local environment, use JSON-RPC endpoint check
    if [[ "$environment" == "local" ]]; then
        if _wait_for_local_network 120 2; then
            log_success "LocalNet is ready"
        else
            log_warn "LocalNet may still be starting up"
        fi
    else
        # For non-local environments, use the health endpoint
        if wait_for_service "http://localhost:9650/ext/health" 120 2 "LocalNet"; then
            log_success "LocalNet is ready"
        else
            log_warn "LocalNet may still be starting up"
        fi
    fi
}

# Start explorer stack
_start_explorer() {
    log_info "Starting explorer stack..."

    local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"
    docker_compose "$compose_file" up -d

    if wait_for_service "http://localhost:4000" 120 2 "Blockscout Explorer"; then
        log_success "Explorer is ready"
    else
        log_warn "Explorer may still be starting up"
    fi
}

# Start monitoring stack
_start_monitoring() {
    log_info "Starting monitoring stack..."

    local prometheus_file="$SUPERNET_COMPOSE_DIR/prometheus.yaml"
    local grafana_file="$SUPERNET_COMPOSE_DIR/grafana.yaml"

    docker_compose "$prometheus_file" up -d
    docker_compose "$grafana_file" up -d

    if wait_for_service "http://localhost:9090/-/healthy" 60 2 "Prometheus"; then
        log_success "Prometheus is ready"
    else
        log_warn "Prometheus may still be starting up"
    fi

    if wait_for_service "http://localhost:3001/api/health" 60 2 "Grafana"; then
        log_success "Grafana is ready"
    else
        log_warn "Grafana may still be starting up"
    fi

    log_success "Monitoring stack startup completed"
}

# Start faucet service
_start_faucet() {
    log_info "Starting faucet service..."

    local compose_file="$SUPERNET_COMPOSE_DIR/faucet.yaml"
    docker_compose "$compose_file" up -d

    if wait_for_service "http://localhost:3000/health" 60 2 "Faucet"; then
        log_success "Faucet is ready"
    else
        log_warn "Faucet may still be starting up"
    fi
}

# Start API services
_start_apis() {
    log_info "Starting API services..."

    local compose_file="$SUPERNET_COMPOSE_DIR/hasura.yaml"
    docker_compose "$compose_file" up -d

    if wait_for_service "http://localhost:8080/healthz" 60 2 "Hasura GraphQL"; then
        log_success "API services are ready"
    else
        log_warn "API services may still be starting up"
    fi
}
