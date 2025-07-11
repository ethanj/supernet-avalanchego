#!/bin/bash

# SuperNet CLI - Demo Management
# Provides unified interface for demo operations

# Demo help
demo_help() {
    cat << EOF
${WHITE}${BLUE}SuperNet CLI - Demo Management${NC}

${WHITE}USAGE${NC}
    $CLI_NAME demo <command> [options]

${WHITE}COMMANDS${NC}
    start           Start complete demo stack
    stop            Stop demo stack
    restart         Restart demo stack
    status          Show demo stack status
    logs            Show demo logs
    clean           Clean demo data

${WHITE}START OPTIONS${NC}
    --quick         Quick start (skip some validations)
    --no-blockscout Skip Blockscout deployment
    --no-grafana    Skip Grafana deployment
    --background    Run in background mode

${WHITE}EXAMPLES${NC}
    $CLI_NAME demo start
    $CLI_NAME demo start --quick
    $CLI_NAME demo stop
    $CLI_NAME demo status
    $CLI_NAME demo logs
    $CLI_NAME demo clean

${WHITE}DESCRIPTION${NC}
    The demo command provides a unified interface for managing the complete
    SuperNet demonstration stack, including LocalNet, Blockscout, Grafana,
    and all supporting services.

EOF
}

# Main demo command dispatcher
demo_command() {
    local command="$1"
    shift

    case "$command" in
        start)
            demo_start "$@"
            ;;
        stop)
            demo_stop "$@"
            ;;
        restart)
            demo_restart "$@"
            ;;
        status)
            demo_status "$@"
            ;;
        logs)
            demo_logs "$@"
            ;;
        clean)
            demo_clean "$@"
            ;;
        --help|-h|help|"")
            demo_help
            ;;
        *)
            log_error "Unknown demo command: $command"
            echo ""
            demo_help
            return 1
            ;;
    esac
}

# Start demo stack
demo_start() {
    local quick_mode=false
    local skip_blockscout=false
    local skip_grafana=false
    local background_mode=false

    # Parse options
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --quick)
                quick_mode=true
                shift
                ;;
            --no-blockscout)
                skip_blockscout=true
                shift
                ;;
            --no-grafana)
                skip_grafana=true
                shift
                ;;
            --background)
                background_mode=true
                shift
                ;;
            --help|-h)
                demo_help
                return 0
                ;;
            *)
                log_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    log_step "Starting SuperNet Demo Stack..."

    # Use existing start_demo.sh script for now
    local start_script="$SUPERNET_SCRIPTS_DIR/start_demo.sh"
    if [[ -f "$start_script" ]]; then
        log_info "Using existing demo script: $start_script"

        # Build arguments
        local args=()
        if [[ "$quick_mode" == "true" ]]; then
            args+=("--quick")
        fi
        if [[ "$skip_blockscout" == "true" ]]; then
            args+=("--no-blockscout")
        fi
        if [[ "$skip_grafana" == "true" ]]; then
            args+=("--no-grafana")
        fi
        if [[ "$background_mode" == "true" ]]; then
            args+=("--background")
        fi

        "$start_script" "${args[@]}"
    else
        log_error "Demo script not found: $start_script"
        log_info "Falling back to basic infrastructure start..."
        infra_start --localnet
    fi
}

# Stop demo stack
demo_stop() {
    log_step "Stopping SuperNet Demo Stack..."

    # Use existing stop_demo.sh script for now
    local stop_script="$SUPERNET_SCRIPTS_DIR/stop_demo.sh"
    if [[ -f "$stop_script" ]]; then
        log_info "Using existing demo script: $stop_script"
        "$stop_script" "$@"
    else
        log_error "Demo script not found: $stop_script"
        log_info "Falling back to basic infrastructure stop..."
        infra_stop --localnet
    fi
}

# Restart demo stack
demo_restart() {
    log_step "Restarting SuperNet Demo Stack..."

    demo_stop
    sleep 5
    demo_start "$@"
}

# Show demo status
demo_status() {
    log_step "SuperNet Demo Stack Status"

    # Check infrastructure status
    infra_status

    # Check additional demo services
    echo ""
    log_info "Demo Services Status:"

    # Check Blockscout
    if url_accessible "http://localhost:4000" 3; then
        log_success "Blockscout: Running (http://localhost:4000)"
    else
        log_warn "Blockscout: Not accessible"
    fi

    # Check Grafana
    if url_accessible "http://localhost:3001" 3; then
        log_success "Grafana: Running (http://localhost:3001)"
    else
        log_warn "Grafana: Not accessible"
    fi

    # Check Faucet
    if url_accessible "http://localhost:3000" 3; then
        log_success "Faucet: Running (http://localhost:3000)"
    else
        log_warn "Faucet: Not accessible"
    fi
}

# Show demo logs
demo_logs() {
    local service="$1"

    if [[ -n "$service" ]]; then
        log_info "Showing logs for service: $service"
        infra_logs "$service"
    else
        log_info "Showing all demo logs..."
        infra_logs
    fi
}

# Clean demo data
demo_clean() {
    log_step "Cleaning SuperNet Demo Data..."

    log_warn "This will remove all demo data and containers"
    read -p "Are you sure? (y/N): " -n 1 -r
    echo

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Stop everything first
        demo_stop

        # Clean infrastructure
        infra_clean

        # Clean additional demo data
        log_info "Cleaning demo-specific data..."

        # Remove demo volumes
        docker volume rm supernet_blockscout_data 2>/dev/null || true
        docker volume rm supernet_grafana_data 2>/dev/null || true
        docker volume rm supernet_prometheus_data 2>/dev/null || true

        log_success "Demo data cleaned"
    else
        log_info "Clean operation cancelled"
    fi
}

# Export functions
export -f demo_command demo_help demo_start demo_stop demo_restart demo_status demo_logs demo_clean
