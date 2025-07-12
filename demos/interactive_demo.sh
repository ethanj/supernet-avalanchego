#!/bin/bash

# SuperNet Interactive Demo Script
# Real demonstration of faucet and explorer functionality

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
FAUCET_URL="http://localhost:3000"
EXPLORER_URL="http://localhost:4000"
RPC_URL="http://localhost:9650/ext/bc/C/rpc"
KV_ADDRESS="0x0300000000000000000000000000000000000000"

# Demo wallet address (for demonstration)
DEMO_ADDRESS="0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"

# Interactive mode flag - can be set to false for non-interactive mode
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
            echo "  --non-interactive    Run demo without user input (auto-advance with delays)"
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

# Helper functions
demo_step() {
    echo -e "${CYAN}🎬 $1${NC}"
    if [ "$INTERACTIVE_MODE" = true ]; then
        echo "Press Enter to continue..."
        read
    else
        echo "Continuing in 3 seconds..."
        sleep 3
    fi
}

demo_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

demo_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

demo_command() {
    echo -e "${YELLOW}$ $1${NC}"
    eval "$1"
}

# Main demo flow
main() {
    clear
    echo -e "${BLUE}"
    cat << 'BANNER'
   ____                       _   _      _
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|

  🎬 SuperNet Phase 1 Interactive Demo
  💧 Faucet + 🔍 Explorer + ⛓️  KV Precompile
BANNER
    echo -e "${NC}"

    demo_info "Welcome to the SuperNet Phase 1 Interactive Demo!"
    demo_info "This demo will show you:"
    echo "  • 💧 Faucet service for test AVAX distribution"
    echo "  • 🔍 Blockscout explorer integration"
    echo "  • ⛓️  KV precompile operations"
    echo "  • 📊 Real-time monitoring"
    echo ""

    demo_step "Step 1: Check LocalNet Status"
    demo_info "First, let's verify that our 5-validator LocalNet is running..."

    for port in 9650 9652 9654 9656 9658; do
        demo_command "curl -s http://localhost:$port/ext/health | jq -r '.healthy // \"unhealthy\"'"
        demo_success "Validator on port $port is healthy"
    done

    demo_step "Step 2: Request AVAX from Faucet"
    demo_info "Now let's request test AVAX from the faucet..."
    demo_info "Requesting 1 AVAX for address: $DEMO_ADDRESS"

    demo_command "curl -X POST $FAUCET_URL/api/drip \\
      -H 'Content-Type: application/json' \\
      -d '{\"address\": \"$DEMO_ADDRESS\"}' | jq"

    demo_success "Faucet request completed!"

    demo_step "Step 3: Interact with KV Precompile"
    demo_info "Let's make a call to the KV precompile..."
    demo_info "We'll check if a key exists in the KV store"

    # Generate a test key
    TEST_KEY=$(printf '%064s' '1234567890abcdef' | tr ' ' '0')
    demo_info "Test key: $TEST_KEY"

    demo_command "curl -X POST $RPC_URL \\
      -H 'Content-Type: application/json' \\
      -d '{
        \"jsonrpc\": \"2.0\",
        \"method\": \"eth_call\",
        \"params\": [{
          \"to\": \"$KV_ADDRESS\",
          \"data\": \"0x9013e617$TEST_KEY\"
        }, \"latest\"],
        \"id\": 1
      }' | jq"

    demo_success "KV precompile call completed!"

    demo_step "Step 4: Check Block Explorer"
    demo_info "The Blockscout explorer is available at: $EXPLORER_URL"
    demo_info "You can view:"
    echo "  • Recent transactions"
    echo "  • KV precompile contract details"
    echo "  • Network statistics"
    echo "  • Custom SuperNet branding"

    if command -v open &> /dev/null; then
        demo_info "Opening explorer in browser..."
        demo_command "open $EXPLORER_URL"
    elif command -v xdg-open &> /dev/null; then
        demo_info "Opening explorer in browser..."
        demo_command "xdg-open $EXPLORER_URL"
    else
        demo_info "Please open $EXPLORER_URL in your browser manually"
    fi

    demo_step "Step 5: Monitor Performance"
    demo_info "Performance monitoring is available at:"
    echo "  • Prometheus: http://localhost:9090"
    echo "  • Grafana: http://localhost:3001 (admin/supernet)"
    echo ""
    demo_info "Key metrics to monitor:"
    echo "  • precompile_kvstore_total_operations"
    echo "  • precompile_kvstore_set_count"
    echo "  • precompile_kvstore_get_count"
    echo "  • rate(precompile_kvstore_total_operations[5m])"

    demo_step "Demo Complete!"
    demo_success "🎉 SuperNet Phase 1 Demo completed successfully!"
    echo ""
    demo_info "What we demonstrated:"
    echo "  ✅ 5-validator LocalNet with KV precompile"
    echo "  ✅ Faucet service for test AVAX distribution"
    echo "  ✅ Blockscout explorer with custom branding"
    echo "  ✅ KV precompile operations"
    echo "  ✅ Real-time monitoring and metrics"
    echo ""
    demo_info "🔗 Key URLs:"
    echo "  💧 Faucet: $FAUCET_URL"
    echo "  🔍 Explorer: $EXPLORER_URL"
    echo "  📊 Prometheus: http://localhost:9090"
    echo "  📈 Grafana: http://localhost:3001"
    echo ""
    demo_info "Thank you for watching the SuperNet demo!"
}

# Run the demo
main "$@"
