#!/bin/bash

# SuperNet Complete Stack Deployment and Testing - Sprint 3
# Deploys and tests the complete SuperNet stack including smart contracts

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TIMEOUT=300  # 5 minutes timeout for services

log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

success() {
    echo -e "${GREEN}✅ $1${NC}"
}

warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

error() {
    echo -e "${RED}❌ $1${NC}"
}

# Function to check if a service is healthy
check_service() {
    local service_name="$1"
    local health_url="$2"
    local max_attempts=30
    local attempt=1

    log "Checking $service_name health..."

    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "$health_url" > /dev/null 2>&1; then
            success "$service_name is healthy"
            return 0
        fi

        echo -n "."
        sleep 2
        ((attempt++))
    done

    error "$service_name failed to become healthy after $((max_attempts * 2)) seconds"
    return 1
}

# Function to cleanup previous deployments
cleanup() {
    log "Cleaning up previous deployments..."

    # Stop any running containers
    docker-compose -f "$PROJECT_ROOT/tooling/explorer/docker-compose.simple.yml" down --remove-orphans 2>/dev/null || true
    docker-compose -f "$PROJECT_ROOT/tooling/faucet/docker-compose.yml" down --remove-orphans 2>/dev/null || true

    # Stop localnet if running
    "$PROJECT_ROOT/supernet-cli" infra stop --localnet 2>/dev/null || true

    # Clean up any orphaned containers
    docker container prune -f 2>/dev/null || true

    success "Cleanup completed"
}

# Function to start localnet
start_localnet() {
    log "Starting SuperNet LocalNet..."

    cd "$PROJECT_ROOT"

    # Validate genesis configuration first
    log "Validating genesis configuration..."
    if ! npm run validate:genesis; then
        error "Genesis validation failed"
        exit 1
    fi
    success "Genesis configuration validated"

    # Start localnet
    ./supernet-cli infra start --localnet

    # Wait for RPC to be available
    if check_service "LocalNet RPC" "http://localhost:9650/ext/health"; then
        success "LocalNet started successfully"
    else
        error "LocalNet failed to start"
        exit 1
    fi
}

# Function to deploy smart contracts
deploy_smart_contracts() {
    log "Deploying smart contracts..."

    cd "$PROJECT_ROOT/smart-contracts"

    # Install dependencies if needed
    if [ ! -d "node_modules" ]; then
        log "Installing smart contract dependencies..."
        npm install
    fi

    # Compile contracts
    log "Compiling smart contracts..."
    npm run compile

    # Deploy contracts
    log "Deploying KeyValueManager contract..."
    npm run deploy:local

    # Verify deployment
    local deployment_file="deployments/supernet_local-99999.json"
    if [ -f "$deployment_file" ]; then
        local contract_address=$(cat "$deployment_file" | grep -o '"address":"[^"]*"' | cut -d'"' -f4)
        success "Smart contracts deployed successfully"
        log "KeyValueManager address: $contract_address"

        # Store contract address for later use
        echo "$contract_address" > "$PROJECT_ROOT/.contract_address"
    else
        error "Smart contract deployment failed - no deployment file found"
        return 1
    fi

    cd "$PROJECT_ROOT"
}

# Function to start faucet
start_faucet() {
    log "Starting SuperNet Faucet..."

    cd "$PROJECT_ROOT/tooling/faucet"

    # Build and start faucet services
    docker-compose up -d --build

    # Wait for faucet to be healthy
    if check_service "Faucet Backend" "http://localhost:3000/health"; then
        success "Faucet backend started successfully"
    else
        error "Faucet backend failed to start"
        return 1
    fi

    # Check if frontend is accessible
    if check_service "Faucet Frontend" "http://localhost:3001/health"; then
        success "Faucet frontend started successfully"
    else
        warning "Faucet frontend may not be fully ready"
    fi
}

# Function to start explorer
start_explorer() {
    log "Starting SuperNet Explorer (Simplified)..."

    cd "$PROJECT_ROOT/tooling/explorer"

    # Use the simplified docker-compose
    docker-compose -f docker-compose.simple.yml up -d --build

    # Wait for explorer to be healthy (longer timeout for Blockscout)
    log "Waiting for explorer to initialize (this may take a few minutes)..."
    if check_service "Explorer" "http://localhost:4000/api/v1/health"; then
        success "Explorer started successfully"
    else
        warning "Explorer may still be initializing - continuing with tests"
    fi
}

# Function to run integration tests
run_integration_tests() {
    log "Running comprehensive integration tests..."

    cd "$PROJECT_ROOT"

    # Install dependencies if needed
    if [ ! -d "node_modules" ]; then
        log "Installing Node.js dependencies..."
        npm install
    fi

    # Run end-to-end integration tests
    log "Executing end-to-end integration tests..."
    if node scripts/test_end_to_end_integration.js; then
        success "All integration tests passed!"
        return 0
    else
        error "Some integration tests failed"
        return 1
    fi
}

# Function to display service status
show_service_status() {
    log "Service Status Summary:"
    echo ""

    # LocalNet
    if curl -f -s "http://localhost:9650/ext/health" > /dev/null 2>&1; then
        success "LocalNet RPC: http://localhost:9650"
    else
        error "LocalNet RPC: Not accessible"
    fi

    # Smart Contracts
    if [ -f "$PROJECT_ROOT/.contract_address" ]; then
        local contract_address=$(cat "$PROJECT_ROOT/.contract_address")
        success "Smart Contract: $contract_address"
    else
        error "Smart Contract: Not deployed"
    fi

    # Faucet
    if curl -f -s "http://localhost:3000/health" > /dev/null 2>&1; then
        success "Faucet Backend: http://localhost:3000"
    else
        error "Faucet Backend: Not accessible"
    fi

    if curl -f -s "http://localhost:3001" > /dev/null 2>&1; then
        success "Faucet Frontend: http://localhost:3001"
    else
        warning "Faucet Frontend: Not accessible"
    fi

    # Explorer
    if curl -f -s "http://localhost:4000/api/v1/health" > /dev/null 2>&1; then
        success "Explorer: http://localhost:4000"
    else
        warning "Explorer: Not accessible (may still be starting)"
    fi

    echo ""
    log "🎯 Quick Access URLs:"
    echo "   • Faucet UI: http://localhost:3001"
    echo "   • Explorer: http://localhost:4000"
    echo "   • RPC Endpoint: http://localhost:9650/ext/bc/C/rpc"
    echo "   • KV Precompile: 0x0300000000000000000000000000000000000001"

    if [ -f "$PROJECT_ROOT/.contract_address" ]; then
        local contract_address=$(cat "$PROJECT_ROOT/.contract_address")
        echo "   • KeyValueManager: $contract_address"
    fi
}

# Function to show logs for debugging
show_logs() {
    log "Recent service logs:"
    echo ""

    echo "=== LocalNet Logs ==="
    docker logs supernet-validator-1 --tail 10 2>/dev/null || echo "LocalNet logs not available"

    echo ""
    echo "=== Faucet Logs ==="
    docker logs supernet-faucet --tail 10 2>/dev/null || echo "Faucet logs not available"

    echo ""
    echo "=== Explorer Logs ==="
    docker logs supernet-explorer --tail 10 2>/dev/null || echo "Explorer logs not available"
}

# Main execution
main() {
    echo ""
    log "🚀 SuperNet Complete Stack Deployment"
    log "======================================"
    log "Addressing Sprint 2 Critical Analysis Issues"
    echo ""

    # Parse command line arguments
    SKIP_CLEANUP=false
    RUN_TESTS=true
    SHOW_LOGS=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-cleanup)
                SKIP_CLEANUP=true
                shift
                ;;
            --no-tests)
                RUN_TESTS=false
                shift
                ;;
            --show-logs)
                SHOW_LOGS=true
                shift
                ;;
            -h|--help)
                echo "Usage: $0 [OPTIONS]"
                echo "Options:"
                echo "  --skip-cleanup    Skip cleanup of previous deployments"
                echo "  --no-tests        Skip integration tests"
                echo "  --show-logs       Show service logs at the end"
                echo "  -h, --help        Show this help message"
                exit 0
                ;;
            *)
                error "Unknown option: $1"
                exit 1
                ;;
        esac
    done

    # Step 1: Cleanup (unless skipped)
    if [ "$SKIP_CLEANUP" = false ]; then
        cleanup
    fi

    # Step 2: Start LocalNet
    start_localnet

    # Step 3: Deploy Smart Contracts
    deploy_smart_contracts

    # Step 4 & 5: Start Faucet and Explorer with dependency management
    log "Starting Faucet and Explorer with dependency management..."
    if command -v node >/dev/null 2>&1 && [ -f "$PROJECT_ROOT/scripts/utils/ServiceDependencyManager.js" ]; then
        if node -e "
            const { serviceDependencyManager } = require('./scripts/utils/ServiceDependencyManager');
            // Mark LocalNet and contracts as ready since they're already started
            serviceDependencyManager.serviceStates.set('avalanche-node', 'READY');
            serviceDependencyManager.serviceStates.set('smart-contracts', 'READY');

            // Start faucet and explorer with proper dependency checking
            Promise.all([
                serviceDependencyManager.startService('faucet-backend'),
                serviceDependencyManager.startService('explorer')
            ]).then(() => {
                console.log('✅ Faucet and Explorer started with dependency management');
                process.exit(0);
            }).catch(error => {
                console.error('❌ Service startup failed:', error.message);
                process.exit(1);
            });
        " 2>/dev/null; then
            success "Services started with dependency management"
        else
            warning "Dependency management failed, using fallback startup..."
            start_faucet
            start_explorer
        fi
    else
        warning "Node.js or ServiceDependencyManager not available, using standard startup..."
        start_faucet
        start_explorer
    fi

    # Step 6: Show service status
    show_service_status

    # Step 6: Run integration tests (unless skipped)
    if [ "$RUN_TESTS" = true ]; then
        echo ""
        log "Waiting 30 seconds for all services to stabilize..."
        sleep 30

        if run_integration_tests; then
            success "🎉 Complete stack deployment and testing successful!"
        else
            error "Integration tests failed - check service logs"
            if [ "$SHOW_LOGS" = true ]; then
                show_logs
            fi
            exit 1
        fi
    fi

    # Step 7: Show logs if requested
    if [ "$SHOW_LOGS" = true ]; then
        show_logs
    fi

    echo ""
    success "🎯 SuperNet Sprint 3 stack is ready for development and testing!"
    log "Use 'docker-compose logs -f' in service directories to monitor logs"
    log "Use '$0 --help' to see available options"
    log "Use 'npm run interact:contracts' to interact with deployed contracts"
}

# Trap to cleanup on script exit
trap 'echo ""; log "Script interrupted - services may still be running"' INT TERM

# Run main function
main "$@"
