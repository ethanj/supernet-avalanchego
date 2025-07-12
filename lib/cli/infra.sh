#!/bin/bash

# SuperNet CLI - Infrastructure Commands
# Infrastructure lifecycle management
#
# This file serves as the main entry point for infrastructure commands
# and sources the modular components for better maintainability.

# =============================================================================
# SOURCE MODULAR COMPONENTS
# =============================================================================

# Get the directory of the current script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source all infrastructure modules
source "$SCRIPT_DIR/infra_help.sh"
source "$SCRIPT_DIR/infra_helpers.sh"
source "$SCRIPT_DIR/infra_start.sh"
source "$SCRIPT_DIR/infra_status.sh"
source "$SCRIPT_DIR/infra_clean.sh"

# =============================================================================
# MAIN COMMAND ROUTING
# =============================================================================

# Stop infrastructure services
infra_stop() {
    log_info "Stopping SuperNet infrastructure services..."

    # Stop all compose files
    local compose_files=(
        "$SUPERNET_COMPOSE_DIR/localnet.yaml"
        "$SUPERNET_COMPOSE_DIR/blockscout.yaml"
        "$SUPERNET_COMPOSE_DIR/hasura.yaml"
        "$SUPERNET_COMPOSE_DIR/chaos.yaml"
        "$SUPERNET_ROOT/docker-compose.tooling.yaml"
    )

    for compose_file in "${compose_files[@]}"; do
        if [[ -f "$compose_file" ]]; then
            log_info "Stopping $(basename "$compose_file")..."
            docker_compose "$compose_file" down
        fi
    done

    log_success "Infrastructure services stopped"
}

# Restart infrastructure services
infra_restart() {
    log_info "Restarting SuperNet infrastructure..."
    infra_stop
    sleep 2
    infra_start "$@"
}

# Blockscout management
infra_blockscout() {
    local action="$1"
    shift

    case "$action" in
        start)
            log_info "Starting Blockscout explorer..."
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" up -d
            ;;
        stop)
            log_info "Stopping Blockscout explorer..."
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" down
            ;;
        restart)
            log_info "Restarting Blockscout explorer..."
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" restart
            ;;
        status)
            log_info "Blockscout explorer status:"
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" ps
            ;;
        setup)
            log_info "Setting up Blockscout with KV indexing..."
            # Additional setup commands would go here
            ;;
        clean)
            log_info "Cleaning Blockscout data..."
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" down -v
            ;;
        logs)
            docker_compose "$SUPERNET_COMPOSE_DIR/blockscout.yaml" logs -f
            ;;
        --help|-h|help)
            _blockscout_help
            ;;
        *)
            log_error "Unknown blockscout action: $action"
            _blockscout_help
            return 1
            ;;
    esac
}

# Show infrastructure logs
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
                if docker_compose "$compose_file" ps | grep -q "$mapped_service"; then
                    docker_compose "$compose_file" logs -f "$mapped_service"
                    return 0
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

# Main infrastructure command handler
infra() {
    local command="$1"
    shift

    case "$command" in
        start)
            infra_start "$@"
            ;;
        stop)
            infra_stop "$@"
            ;;
        restart)
            infra_restart "$@"
            ;;
        status)
            infra_status "$@"
            ;;
        health)
            infra_health "$@"
            ;;
        blockscout)
            infra_blockscout "$@"
            ;;
        logs)
            infra_logs "$@"
            ;;
        clean)
            infra_clean "$@"
            ;;
        --help|-h|help|"")
            infra_help
            ;;
        *)
            log_error "Unknown infrastructure command: $command"
            infra_help
            return 1
            ;;
    esac
}

# If script is run directly, execute the main function
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    infra "$@"
fi
