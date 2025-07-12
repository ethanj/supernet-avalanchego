#!/bin/bash

# SuperNet CLI - Infrastructure Commands
# Infrastructure lifecycle management

# =============================================================================
# INFRASTRUCTURE HELP
# =============================================================================

infra_help() {
    print_supernet_banner

    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra <subcommand> [options]

${WHITE}SUBCOMMANDS${NC}
    ${CYAN}start${NC}       Start infrastructure services
    ${CYAN}stop${NC}        Stop infrastructure services
    ${CYAN}restart${NC}     Restart infrastructure services
    ${CYAN}status${NC}      Show infrastructure status
    ${CYAN}health${NC}      Check service health
    ${CYAN}blockscout${NC}  Manage Blockscout explorer
    ${CYAN}logs${NC}        Show service logs
    ${CYAN}clean${NC}       Clean infrastructure data

${WHITE}START OPTIONS${NC}
    --full          Start complete stack (default)
    --localnet      Start LocalNet only (local environment)
    --testnet       Start testnet with custom genesis
    --fuji          Start Fuji testnet
    --mainnet       Start mainnet
    --explorer      Start explorer stack
    --monitoring    Start monitoring stack
    --faucet        Start faucet service
    --apis          Start API services
    --env ENV       Specify environment (local, testnet, fuji, mainnet)

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra start                    # Start full stack
    $CLI_NAME infra start --localnet         # Start LocalNet only
    $CLI_NAME infra stop                     # Stop all services
    $CLI_NAME infra status                   # Show status
    $CLI_NAME infra health                   # Check health

EOF
}

# =============================================================================
# HELPER FUNCTIONS
# =============================================================================

# Load environment-specific configuration
_load_environment_config() {
    local environment="${1:-local}"

    log_info "Loading configuration for environment: $environment"

    # Load environment-specific config file
    local env_config="$SUPERNET_ROOT/config/environments/$environment.conf"
    if [[ -f "$env_config" ]]; then
        log_debug "Loading environment config: $env_config"
        # shellcheck source=/dev/null
        source "$env_config"
    else
        log_warn "Environment config not found: $env_config"
        log_info "Using default configuration"
    fi

    # Export environment for use in Docker Compose
    export SUPERNET_ENVIRONMENT="$environment"
}

# Wait for local network using JSON-RPC endpoint
_wait_for_local_network() {
    local timeout="${1:-120}"
    local interval="${2:-2}"

    log_info "Waiting for LocalNet JSON-RPC endpoint (timeout: ${timeout}s)"

    local elapsed=0
    while [[ $elapsed -lt $timeout ]]; do
        # Test JSON-RPC endpoint
        if curl -s -X POST -H "Content-Type: application/json" \
           -d '{"jsonrpc":"2.0","id":1,"method":"info.getNodeID"}' \
           http://localhost:9650/ext/info >/dev/null 2>&1; then
            log_success "LocalNet JSON-RPC is ready"
            return 0
        fi

        sleep $interval
        elapsed=$((elapsed + interval))

        # Show progress every 10 seconds
        if [[ $((elapsed % 10)) -eq 0 ]]; then
            log_debug "Still waiting for LocalNet... (${elapsed}s elapsed)"
        fi
    done

    log_warn "LocalNet JSON-RPC failed to become ready within ${timeout}s"
    return 1
}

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

# =============================================================================
# INFRASTRUCTURE STOP
# =============================================================================

infra_stop() {
    local localnet_only="${1:-}"

    log_step "Stopping SuperNet infrastructure..."

    cd "$SUPERNET_ROOT"

    # If --localnet flag is passed, only stop LocalNet
    if [[ "$localnet_only" == "--localnet" ]]; then
        log_info "Stopping LocalNet only..."

        # Try both local and standard compose files
        local compose_files=(
            "compose/localnet-local.yaml"
            "compose/localnet.yaml"
        )

        for compose_file in "${compose_files[@]}"; do
            if [[ -f "$compose_file" ]]; then
                local running_services
                running_services=$(docker-compose -f "$compose_file" ps -q 2>/dev/null | wc -l)
                if [[ "$running_services" -gt 0 ]]; then
                    docker-compose -f "$compose_file" down --remove-orphans || true
                fi
            fi
        done
        return 0
    fi

    # Stop main tooling stack (only if it has running services)
    local main_compose="docker-compose.tooling.yaml"
    if [[ -f "$main_compose" ]]; then
        # Check if there are any running services from this compose file
        local running_services
        running_services=$(docker-compose -f "$main_compose" ps -q 2>/dev/null | wc -l)
        if [[ "$running_services" -gt 0 ]]; then
            log_info "Stopping main tooling stack..."
            docker-compose -f "$main_compose" down --remove-orphans || true
        fi
    fi

    # Stop individual compose files in compose directory
    local compose_files=(
        "compose/localnet.yaml"
        "compose/blockscout.yaml"
        "compose/hasura.yaml"
        "compose/chaos.yaml"
    )

    for compose_file in "${compose_files[@]}"; do
        if [[ -f "$compose_file" ]]; then
            # Check if there are any running services from this compose file
            local running_services
            running_services=$(docker-compose -f "$compose_file" ps -q 2>/dev/null | wc -l)
            if [[ "$running_services" -gt 0 ]]; then
                log_debug "Stopping services from $compose_file"
                docker-compose -f "$compose_file" down --remove-orphans || true
            fi
        fi
    done

    # Clean up any remaining SuperNet containers
    local supernet_containers
    supernet_containers=$(docker ps -q --filter "name=supernet" --filter "name=avalanchego" 2>/dev/null || true)

    if [[ -n "$supernet_containers" ]]; then
        log_info "Stopping remaining SuperNet containers..."
        echo "$supernet_containers" | xargs docker stop 2>/dev/null || true
    fi

    log_success "Infrastructure stopped"
}

# =============================================================================
# INFRASTRUCTURE RESTART
# =============================================================================

infra_restart() {
    log_step "Restarting SuperNet infrastructure..."

    infra_stop
    sleep 2
    infra_start "$@"

    log_success "Infrastructure restarted"
}

# =============================================================================
# INFRASTRUCTURE STATUS
# =============================================================================

infra_status() {
    log_step "Checking infrastructure status..."

    print_section "Docker Containers"

    # Check for any running containers
    local running_containers
    running_containers=$(docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || echo "Docker not available")

    if [[ "$running_containers" == "Docker not available" ]]; then
        echo "  Docker is not running or not accessible"
        return 1
    elif [[ -z "$running_containers" || "$running_containers" == "NAMES	STATUS	PORTS" ]]; then
        echo "  No containers currently running"
    else
        echo "$running_containers"
    fi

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

# =============================================================================
# BLOCKSCOUT MANAGEMENT
# =============================================================================

infra_blockscout() {
    local action="${1:-status}"
    shift || true

    case "$action" in
        start)
            _blockscout_start "$@"
            ;;
        stop)
            _blockscout_stop "$@"
            ;;
        restart)
            _blockscout_restart "$@"
            ;;
        status)
            _blockscout_status "$@"
            ;;
        setup)
            _blockscout_setup "$@"
            ;;
        clean)
            _blockscout_clean "$@"
            ;;
        logs)
            _blockscout_logs "$@"
            ;;
        --help|-h|help)
            _blockscout_help
            ;;
        *)
            log_error "Unknown blockscout action: $action"
            echo "Use: $CLI_NAME infra blockscout --help"
            return 1
            ;;
    esac
}

# Blockscout help
_blockscout_help() {
    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra blockscout <action> [options]

${WHITE}ACTIONS${NC}
    start       Start Blockscout services
    stop        Stop Blockscout services
    restart     Restart Blockscout services
    status      Show Blockscout status
    setup       Setup Blockscout with KV indexing
    clean       Clean Blockscout data
    logs        Show Blockscout logs

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra blockscout start
    $CLI_NAME infra blockscout setup
    $CLI_NAME infra blockscout status
    $CLI_NAME infra blockscout logs

EOF
}

# Start Blockscout
_blockscout_start() {
    log_info "Starting Blockscout services..."

    local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"
    if [[ ! -f "$compose_file" ]]; then
        log_error "Blockscout compose file not found: $compose_file"
        return 1
    fi

    docker_compose "$compose_file" up -d

    log_info "Waiting for Blockscout to be ready..."
    if wait_for_service "http://localhost:4000" 120 2 "Blockscout"; then
        log_success "Blockscout is ready at http://localhost:4000"
    else
        log_warn "Blockscout may still be starting"
    fi
}

# Stop Blockscout
_blockscout_stop() {
    log_info "Stopping Blockscout services..."

    local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"
    if [[ -f "$compose_file" ]]; then
        docker_compose "$compose_file" down
        log_success "Blockscout services stopped"
    else
        log_warn "Blockscout compose file not found"
    fi
}

# Restart Blockscout
_blockscout_restart() {
    _blockscout_stop
    sleep 5
    _blockscout_start "$@"
}

# Show Blockscout status
_blockscout_status() {
    log_info "Blockscout services status:"

    local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"
    if [[ -f "$compose_file" ]]; then
        docker_compose "$compose_file" ps

        echo ""
        if url_accessible "http://localhost:4000" 5 2; then
            log_success "Blockscout is accessible at http://localhost:4000"
        else
            log_warn "Blockscout is not accessible"
        fi
    else
        log_error "Blockscout compose file not found"
    fi
}

# Setup Blockscout with KV indexing
_blockscout_setup() {
    log_info "Setting up Blockscout with KV precompile indexing..."

    # Use existing setup script for now
    local setup_script="$SUPERNET_SCRIPTS_DIR/setup_blockscout.sh"
    if [[ -f "$setup_script" ]]; then
        "$setup_script" setup
    else
        log_error "Blockscout setup script not found: $setup_script"
        log_info "Falling back to basic start..."
        _blockscout_start
    fi
}

# Clean Blockscout data
_blockscout_clean() {
    log_warn "This will remove all Blockscout data and cannot be undone!"
    read -p "Are you sure? (y/N): " -n 1 -r
    echo

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Cleaning Blockscout data..."

        local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"
        if [[ -f "$compose_file" ]]; then
            docker_compose "$compose_file" down -v
            log_success "Blockscout data cleaned"
        else
            log_warn "Blockscout compose file not found"
        fi
    else
        log_info "Cleanup cancelled"
    fi
}

# Show Blockscout logs
_blockscout_logs() {
    local service="$1"
    local compose_file="$SUPERNET_COMPOSE_DIR/blockscout.yaml"

    if [[ -f "$compose_file" ]]; then
        if [[ -n "$service" ]]; then
            docker_compose "$compose_file" logs -f "$service"
        else
            docker_compose "$compose_file" logs -f
        fi
    else
        log_error "Blockscout compose file not found"
    fi
}

# =============================================================================
# LOGS MANAGEMENT
# =============================================================================

# Map user-friendly service names to actual compose service names
_map_service_name() {
    local input_name="$1"

    case "$input_name" in
        validator-1|supernet-validator-1)
            echo "avalanchego-1"
            ;;
        validator-2|supernet-validator-2)
            echo "avalanchego-2"
            ;;
        validator-3|supernet-validator-3)
            echo "avalanchego-3"
            ;;
        validator-4|supernet-validator-4)
            echo "avalanchego-4"
            ;;
        validator-5|supernet-validator-5)
            echo "avalanchego-5"
            ;;
        prometheus|supernet-prometheus)
            echo "prometheus"
            ;;
        *)
            # Return original name if no mapping found
            echo "$input_name"
            ;;
    esac
}

# Logs help
_infra_logs_help() {
    cat << EOF
${WHITE}USAGE${NC}
    $CLI_NAME infra logs [service] [options]

${WHITE}ARGUMENTS${NC}
    service         Optional service name to show logs for

${WHITE}OPTIONS${NC}
    --help, -h      Show this help message

${WHITE}AVAILABLE SERVICES${NC}
    validator-1     Validator node 1 (bootstrap node)
    validator-2     Validator node 2
    validator-3     Validator node 3
    validator-4     Validator node 4
    validator-5     Validator node 5
    prometheus      Prometheus monitoring server

${WHITE}EXAMPLES${NC}
    $CLI_NAME infra logs                    # Show all infrastructure logs
    $CLI_NAME infra logs validator-1        # Show logs for validator 1
    $CLI_NAME infra logs prometheus         # Show Prometheus logs

${WHITE}DESCRIPTION${NC}
    Show logs from infrastructure services. If no service is specified,
    shows logs from all running services. Service names are mapped to
    the corresponding Docker Compose service names automatically.

EOF
}

infra_logs() {
    local service=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --help|-h|help)
                _infra_logs_help
                return 0
                ;;
            *)
                if [[ -z "$service" ]]; then
                    service="$1"
                else
                    log_error "Unknown option: $1"
                    return 1
                fi
                ;;
        esac
        shift
    done

    if [[ -n "$service" ]]; then
        # Map user-friendly service name to actual compose service name
        local mapped_service
        mapped_service=$(_map_service_name "$service")

        log_info "Showing logs for service: $service"
        if [[ "$mapped_service" != "$service" ]]; then
            log_debug "Mapped '$service' to compose service '$mapped_service'"
        fi

        # Try to find the service in different compose files
        # Only check SUPERNET_COMPOSE_DIR if it's actually set and not empty
        if [[ -n "$SUPERNET_COMPOSE_DIR" ]]; then
        local compose_files=(
            "$SUPERNET_COMPOSE_DIR/localnet.yaml"
            "$SUPERNET_COMPOSE_DIR/blockscout.yaml"
            "$SUPERNET_COMPOSE_DIR/hasura.yaml"
        )

        for compose_file in "${compose_files[@]}"; do
            if [[ -f "$compose_file" ]]; then
                    if docker_compose "$compose_file" ps | grep -q "$mapped_service"; then
                        docker_compose "$compose_file" logs -f "$mapped_service"
                    return 0
                    fi
                fi
            done
        fi

        # If not found, try alternative compose file locations
        # Check localnet.yaml first for validator services, then others
        local alt_compose_files=()
        if [[ "$mapped_service" =~ ^avalanchego-[0-9]+$ ]] || [[ "$mapped_service" == "prometheus" ]]; then
            alt_compose_files=("compose/localnet.yaml" "compose/blockscout.yaml" "compose/hasura.yaml")
        else
            alt_compose_files=("compose/blockscout.yaml" "compose/hasura.yaml" "compose/localnet.yaml")
        fi

        for compose_file in "${alt_compose_files[@]}"; do
            if [[ -f "$compose_file" ]]; then
                if docker_compose "$compose_file" ps | grep -q "$mapped_service"; then
                    # Try to get logs directly
                    if docker_compose "$compose_file" logs -f "$mapped_service" 2>/dev/null; then
                        return 0
                    fi
                fi
            fi
        done

        log_error "Service '$service' not found in any compose file"
        log_info "Available services: validator-1, validator-2, validator-3, validator-4, validator-5, prometheus"
        return 1
    else
        log_info "Showing all infrastructure logs..."

        # Show logs from all compose files
        local compose_files=(
            "$SUPERNET_COMPOSE_DIR/localnet.yaml"
            "$SUPERNET_COMPOSE_DIR/blockscout.yaml"
            "$SUPERNET_COMPOSE_DIR/hasura.yaml"
            "compose/localnet.yaml"
            "compose/blockscout.yaml"
            "compose/hasura.yaml"
        )

        for compose_file in "${compose_files[@]}"; do
            if [[ -f "$compose_file" ]]; then
                echo ""
                log_info "Logs from $(basename "$compose_file"):"
                docker_compose "$compose_file" logs --tail=50
            fi
        done
    fi
}

# =============================================================================
# CLEAN MANAGEMENT
# =============================================================================

infra_clean() {
    log_warn "This will remove all infrastructure data and cannot be undone!"
    read -p "Are you sure? (y/N): " -n 1 -r
    echo

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log_info "Cleaning all infrastructure data..."

        # Stop all services first
        infra_stop

        # Clean all compose files
        local compose_files=(
            "$SUPERNET_COMPOSE_DIR/localnet.yaml"
            "$SUPERNET_COMPOSE_DIR/blockscout.yaml"
            "$SUPERNET_COMPOSE_DIR/hasura.yaml"
            "$SUPERNET_COMPOSE_DIR/chaos.yaml"
        )

        for compose_file in "${compose_files[@]}"; do
            if [[ -f "$compose_file" ]]; then
                log_info "Cleaning $(basename "$compose_file")..."
                docker_compose "$compose_file" down -v
            fi
        done

        # Clean additional volumes
        log_info "Cleaning additional volumes..."
        docker volume rm supernet_validator_data 2>/dev/null || true
        docker volume rm supernet_prometheus_data 2>/dev/null || true
        docker volume rm supernet_blockscout_data 2>/dev/null || true
        docker volume rm supernet_grafana_data 2>/dev/null || true

        log_success "Infrastructure data cleaned"
    else
        log_info "Cleanup cancelled"
    fi
}
