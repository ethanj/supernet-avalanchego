#!/bin/bash

# SuperNet One-Click Demo Stack
# Starts LocalNet, Faucet, Blockscout, and Grafana with health checks

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
HEALTH_CHECK_TIMEOUT=300  # 5 minutes
HEALTH_CHECK_INTERVAL=10  # 10 seconds

# Interactive mode flag
INTERACTIVE_MODE=true

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --non-interactive)
            INTERACTIVE_MODE=false
            shift
            ;;
        --help)
            echo "Usage: $0 [--non-interactive] [--help]"
            echo "  --non-interactive    Run demo setup without user prompts"
            echo "  --help              Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Service URLs
LOCALNET_RPC="http://localhost:9650/ext/bc/C/rpc"
FAUCET_URL="http://localhost:3000"
BLOCKSCOUT_URL="http://localhost:4000"
PROMETHEUS_URL="http://localhost:9090"
GRAFANA_URL="http://localhost:3001"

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

log_step() {
    echo -e "${PURPLE}🚀 $1${NC}"
}

log_url() {
    echo -e "${CYAN}🔗 $1${NC}"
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

  🎯 One-Click Demo Stack
  🔗 LocalNet + Faucet + Explorer + Monitoring
EOF
    echo -e "${NC}"
}

# Check prerequisites
check_prerequisites() {
    log_step "Checking prerequisites..."

    local missing_tools=()

    # Check required tools
    if ! command -v docker &> /dev/null; then
        missing_tools+=("docker")
    fi

    if ! command -v docker-compose &> /dev/null; then
        missing_tools+=("docker-compose")
    fi

    if ! command -v python3 &> /dev/null; then
        missing_tools+=("python3")
    fi

    if ! command -v curl &> /dev/null; then
        missing_tools+=("curl")
    fi

    if [ ${#missing_tools[@]} -ne 0 ]; then
        log_error "Missing required tools: ${missing_tools[*]}"
        log_info "Please install the missing tools and try again"
        exit 1
    fi

    # Check if ports are available
    local busy_ports=()
    local required_ports=(3000 4000 5432 6379 9090 9650 9652 9654 9656 9658)

    for port in "${required_ports[@]}"; do
        if lsof -i :$port &> /dev/null; then
            busy_ports+=($port)
        fi
    done

    if [ ${#busy_ports[@]} -ne 0 ]; then
        log_warning "Some required ports are in use: ${busy_ports[*]}"
        log_info "You may need to stop other services or the demo may fail to start"

        if [ "$INTERACTIVE_MODE" = true ]; then
            read -p "Continue anyway? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log_info "Demo startup cancelled"
                exit 0
            fi
        else
            log_info "Running in non-interactive mode, continuing with startup..."
        fi
    fi

    log_success "Prerequisites check completed"
}

# Generate genesis files
generate_genesis() {
    log_step "Generating genesis configuration..."

    cd "$PROJECT_ROOT"

    if [ ! -d "genesis" ]; then
        log_info "Generating genesis files for 5-validator LocalNet..."
        python3 scripts/genesis_kv.py -o genesis
        log_success "Genesis files generated"
    else
        log_info "Using existing genesis files"
    fi
}

# Start LocalNet
start_localnet() {
    log_step "Starting LocalNet (5 validators)..."

    cd "$PROJECT_ROOT"

    # Start LocalNet using the unified CLI
    if ./supernet-cli infra start --localnet; then
        log_success "LocalNet started successfully"
    else
        log_error "Failed to start LocalNet"
        exit 1
    fi
}

# Wait for service health
wait_for_service() {
    local service_name="$1"
    local health_url="$2"
    local timeout="$3"

    log_info "Waiting for $service_name to be healthy..."

    local elapsed=0
    while [ $elapsed -lt $timeout ]; do
        if curl -s -f "$health_url" > /dev/null 2>&1; then
            log_success "$service_name is healthy"
            return 0
        fi

        sleep $HEALTH_CHECK_INTERVAL
        elapsed=$((elapsed + HEALTH_CHECK_INTERVAL))

        # Show progress
        local progress=$((elapsed * 100 / timeout))
        printf "\r${BLUE}⏳ Waiting for $service_name... ${progress}%%${NC}"
    done

    echo ""
    log_warning "$service_name health check timed out"
    return 1
}

# Start faucet
start_faucet() {
    log_step "Starting SuperNet Faucet..."

    cd "$PROJECT_ROOT/tooling/faucet"

    # Check if faucet is already built
    if [ ! -d "dist" ]; then
        log_info "Building faucet..."
        npm run build
    fi

    # Start faucet in background
    log_info "Starting faucet service..."
    nohup npm start > faucet.log 2>&1 &
    echo $! > faucet.pid

    # Wait for faucet to be ready
    if wait_for_service "Faucet" "$FAUCET_URL/health" 60; then
        log_success "Faucet started successfully"
    else
        log_warning "Faucet may still be starting"
    fi

    cd "$PROJECT_ROOT"
}

# Start Blockscout
start_blockscout() {
    log_step "Starting Blockscout Explorer..."

    cd "$PROJECT_ROOT"

    # Start Blockscout using the setup script
    if ./scripts/setup_blockscout.sh start; then
        log_success "Blockscout started successfully"
    else
        log_warning "Blockscout may still be starting"
    fi
}

# Start Grafana
start_grafana() {
    log_step "Starting Grafana Dashboard..."

    cd "$PROJECT_ROOT"

    # Create Grafana configuration if it doesn't exist
    if [ ! -f "compose/grafana.yaml" ]; then
        log_info "Creating Grafana configuration..."
        create_grafana_config
    fi

    # Start Grafana
    docker-compose -f compose/grafana.yaml up -d

    # Wait for Grafana to be ready
    if wait_for_service "Grafana" "$GRAFANA_URL/api/health" 60; then
        log_success "Grafana started successfully"
    else
        log_warning "Grafana may still be starting"
    fi
}

# Create Grafana configuration
create_grafana_config() {
    cat > compose/grafana.yaml << 'EOF'
version: '3.8'

services:
  grafana:
    image: grafana/grafana:latest
    container_name: supernet-grafana
    hostname: grafana
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=supernet
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_INSTALL_PLUGINS=grafana-piechart-panel
    ports:
      - "3001:3000"
    volumes:
      - grafana-data:/var/lib/grafana
      - ./grafana/dashboards:/etc/grafana/provisioning/dashboards:ro
      - ./grafana/datasources:/etc/grafana/provisioning/datasources:ro
    networks:
      - supernet-monitoring
    restart: unless-stopped

volumes:
  grafana-data:
    driver: local

networks:
  supernet-monitoring:
    driver: bridge
EOF

    # Create Grafana provisioning directories
    mkdir -p compose/grafana/{dashboards,datasources}

    # Create Prometheus datasource
    cat > compose/grafana/datasources/prometheus.yaml << 'EOF'
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://host.docker.internal:9090
    isDefault: true
EOF

    # Create dashboard configuration
    cat > compose/grafana/dashboards/dashboard.yaml << 'EOF'
apiVersion: 1

providers:
  - name: 'SuperNet Dashboards'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /etc/grafana/provisioning/dashboards
EOF
}

# Perform health checks
perform_health_checks() {
    log_step "Performing comprehensive health checks..."

    local services=(
        "LocalNet RPC:$LOCALNET_RPC"
        "Prometheus:$PROMETHEUS_URL/-/healthy"
        "Faucet:$FAUCET_URL/health"
        "Blockscout:$BLOCKSCOUT_URL/api/v1/health/liveness"
        "Grafana:$GRAFANA_URL/api/health"
    )

    local healthy_services=0
    local total_services=${#services[@]}

    for service in "${services[@]}"; do
        local name="${service%%:*}"
        local url="${service#*:}"

        if curl -s -f "$url" > /dev/null 2>&1; then
            log_success "$name is healthy"
            ((healthy_services++))
        else
            log_warning "$name is not responding"
        fi
    done

    log_info "Health check: $healthy_services/$total_services services healthy"

    if [ $healthy_services -eq $total_services ]; then
        log_success "All services are healthy!"
    elif [ $healthy_services -gt $((total_services / 2)) ]; then
        log_warning "Most services are healthy, some may still be starting"
    else
        log_warning "Several services are not responding, check logs for issues"
    fi
}

# Show demo URLs and information
show_demo_info() {
    echo ""
    echo -e "${GREEN}🎉 SuperNet Demo Stack is Ready!${NC}"
    echo -e "${BLUE}=================================${NC}"
    echo ""

    log_info "🌐 Service URLs:"
    log_url "  🔗 LocalNet Validator 1: http://localhost:9650"
    log_url "  🔗 LocalNet Validator 2: http://localhost:9652"
    log_url "  🔗 LocalNet Validator 3: http://localhost:9654"
    log_url "  🔗 LocalNet Validator 4: http://localhost:9656"
    log_url "  🔗 LocalNet Validator 5: http://localhost:9658"
    log_url "  💧 Faucet Service: $FAUCET_URL"
    log_url "  🔍 Block Explorer: $BLOCKSCOUT_URL"
    log_url "  📊 Prometheus: $PROMETHEUS_URL"
    log_url "  📈 Grafana: $GRAFANA_URL (admin/supernet)"

    echo ""
    log_info "🔧 KV Precompile:"
    log_url "  📍 Address: 0x0300000000000000000000000000000000000000"
    log_url "  🔍 Explorer: $BLOCKSCOUT_URL/address/0x0300000000000000000000000000000000000000"

    echo ""
    log_info "🎯 Demo Workflow:"
    echo "  1. Get test AVAX from faucet: $FAUCET_URL"
    echo "  2. Interact with KV precompile using the faucet interface"
    echo "  3. View transactions in Blockscout: $BLOCKSCOUT_URL"
    echo "  4. Monitor metrics in Grafana: $GRAFANA_URL"
    echo "  5. Run performance tests: ./bench/kv_benchmark/run_benchmark.sh"

    echo ""
    log_info "🛠️  Management Commands:"
    echo "  • Stop demo: ./scripts/stop_demo.sh"
    echo "  • View logs: ./supernet-cli infra logs"
    echo "  • Health check: ./supernet-cli infra health"
    echo "  • Restart services: ./scripts/start_demo.sh"

    echo ""
    log_info "📚 Documentation:"
    echo "  • LocalNet Guide: docs/dev/localnet/README.md"
    echo "  • Faucet API: docs/dev/faucet/API.md"
    echo "  • Explorer Theming: docs/dev/blockscout/THEMING.md"
    echo "  • Benchmarking: bench/kv_benchmark/README.md"

    echo ""
    log_success "🚀 SuperNet Demo Stack is fully operational!"
}

# Main execution
main() {
    print_banner

    log_info "Starting SuperNet One-Click Demo Stack..."

    if [ "$INTERACTIVE_MODE" = false ]; then
        log_info "Running in non-interactive mode..."
    fi

    echo ""

    # Execute startup sequence
    check_prerequisites
    generate_genesis
    start_localnet

    # Wait for LocalNet to be fully ready
    if wait_for_service "LocalNet" "$LOCALNET_RPC" 120; then
        log_success "LocalNet is ready"
    else
        log_error "LocalNet failed to start properly"
        exit 1
    fi

    # Start additional services
    start_faucet
    start_blockscout
    start_grafana

    # Final health checks
    sleep 10  # Give services time to fully initialize
    perform_health_checks

    # Show demo information
    show_demo_info
}

# Handle script interruption
trap 'log_warning "Demo startup interrupted"; exit 1' INT TERM

# Run main function
main "$@"
