#!/bin/bash

# SuperNet CLI - Infrastructure Helper Functions
# Contains utility and helper functions for infrastructure operations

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

# Map user-friendly service names to Docker Compose service names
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
