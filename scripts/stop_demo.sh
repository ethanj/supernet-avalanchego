#!/bin/bash

# SuperNet Demo Stack Stop Script
# Gracefully stops all demo services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# Print banner
print_banner() {
    echo -e "${BLUE}"
    cat << 'EOF'
   ____                       _   _      _
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|

  🛑 Stopping Demo Stack
EOF
    echo -e "${NC}"
}

# Stop faucet
stop_faucet() {
    log_info "Stopping SuperNet Faucet..."

    cd tooling/faucet

    if [ -f "faucet.pid" ]; then
        local pid=$(cat faucet.pid)
        if kill -0 $pid 2>/dev/null; then
            kill $pid
            log_success "Faucet stopped"
        else
            log_info "Faucet was not running"
        fi
        rm -f faucet.pid
    else
        log_info "No faucet PID file found"
    fi

    cd ../..
}

# Stop Blockscout
stop_blockscout() {
    log_info "Stopping Blockscout Explorer..."

    if [ -f "compose/blockscout.yaml" ]; then
        docker-compose -f compose/blockscout.yaml down
        log_success "Blockscout stopped"
    else
        log_info "Blockscout compose file not found"
    fi
}

# Stop Grafana
stop_grafana() {
    log_info "Stopping Grafana Dashboard..."

    if [ -f "compose/grafana.yaml" ]; then
        docker-compose -f compose/grafana.yaml down
        log_success "Grafana stopped"
    else
        log_info "Grafana compose file not found"
    fi
}

# Stop LocalNet
stop_localnet() {
    log_info "Stopping LocalNet..."

    if [ -f "supernet-cli" ]; then
        ./supernet-cli infra stop --localnet
        log_success "LocalNet stopped"
    else
        log_error "SuperNet CLI not found"
    fi
}

# Clean up processes
cleanup_processes() {
    log_info "Cleaning up any remaining processes..."

    # Kill any remaining faucet processes
    pkill -f "npm.*start" 2>/dev/null || true
    pkill -f "node.*dist" 2>/dev/null || true

    # Clean up any orphaned Docker containers
    docker ps -q --filter "name=supernet-" | xargs -r docker stop 2>/dev/null || true

    log_success "Process cleanup completed"
}

# Show status
show_status() {
    log_info "Checking service status..."

    local services=(
        "LocalNet:http://localhost:9650/ext/health"
        "Faucet:http://localhost:3000/health"
        "Blockscout:http://localhost:4000/api/v1/health/liveness"
        "Prometheus:http://localhost:9090/-/healthy"
        "Grafana:http://localhost:3001/api/health"
    )

    local running_services=0

    for service in "${services[@]}"; do
        local name="${service%%:*}"
        local url="${service#*:}"

        if curl -s -f "$url" > /dev/null 2>&1; then
            log_warning "$name is still running"
            ((running_services++))
        else
            log_success "$name is stopped"
        fi
    done

    if [ $running_services -eq 0 ]; then
        log_success "All services are stopped"
    else
        log_warning "$running_services services are still running"
    fi
}

# Main execution
main() {
    print_banner

    log_info "Stopping SuperNet Demo Stack..."
    echo ""

    # Stop services in reverse order
    stop_faucet
    stop_grafana
    stop_blockscout
    stop_localnet

    # Clean up any remaining processes
    cleanup_processes

    # Show final status
    echo ""
    show_status

    echo ""
    log_success "🛑 SuperNet Demo Stack stopped successfully!"

    echo ""
    log_info "💡 To restart the demo:"
    echo "   ./scripts/start_demo.sh"

    echo ""
    log_info "🧹 To clean up all data:"
    echo "   ./supernet-cli infra clean"
    echo "   ./scripts/setup_blockscout.sh clean"
    echo "   docker-compose -f compose/grafana.yaml down -v"
}

# Handle script interruption
trap 'log_warning "Stop script interrupted"; exit 1' INT TERM

# Run main function
main "$@"
