#!/bin/bash

# SuperNet CLI - Infrastructure Cleanup
# Contains cleanup and data removal functions for infrastructure services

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
