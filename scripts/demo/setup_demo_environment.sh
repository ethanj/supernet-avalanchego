#!/bin/bash

# SuperNet Demo Environment Setup - Sprint 3
# Creates a polished, stable demo environment for internal presentations

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Demo configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
DEMO_DATA_DIR="$SCRIPT_DIR/data"
DEMO_LOGS_DIR="$SCRIPT_DIR/logs"

# Demo environment settings
DEMO_CONFIG=(
    "DEMO_MODE=true"
    "LOG_LEVEL=info"
    "DEMO_RESET_INTERVAL=300"  # 5 minutes
    "DEMO_AUTO_POPULATE=true"
)

log() {
    echo -e "${BLUE}[$(date +'%H:%M:%S')]${NC} $1"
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

demo_header() {
    echo -e "${PURPLE}🎭 $1${NC}"
}

# Function to create demo directories
create_demo_directories() {
    log "Creating demo directory structure..."
    
    mkdir -p "$DEMO_DATA_DIR"
    mkdir -p "$DEMO_LOGS_DIR"
    mkdir -p "$SCRIPT_DIR/scenarios"
    mkdir -p "$SCRIPT_DIR/presentations"
    mkdir -p "$SCRIPT_DIR/assets"
    
    success "Demo directories created"
}

# Function to generate demo data
generate_demo_data() {
    log "Generating demo data..."
    
    # Create sample key-value pairs for demonstration
    cat > "$DEMO_DATA_DIR/sample_data.json" << 'EOF'
{
  "demoData": {
    "userProfiles": [
      {
        "key": "user:alice",
        "value": "{'name': 'Alice Johnson', 'role': 'Developer', 'joined': '2024-01-15'}"
      },
      {
        "key": "user:bob", 
        "value": "{'name': 'Bob Smith', 'role': 'Product Manager', 'joined': '2024-02-01'}"
      },
      {
        "key": "user:charlie",
        "value": "{'name': 'Charlie Brown', 'role': 'Designer', 'joined': '2024-02-15'}"
      }
    ],
    "applicationSettings": [
      {
        "key": "app:theme",
        "value": "dark"
      },
      {
        "key": "app:version",
        "value": "1.0.0-sprint3"
      },
      {
        "key": "app:features",
        "value": "['smart-contracts', 'kv-store', 'faucet', 'explorer']"
      }
    ],
    "businessData": [
      {
        "key": "inventory:widget-001",
        "value": "{'name': 'SuperWidget', 'quantity': 150, 'price': 29.99}"
      },
      {
        "key": "inventory:gadget-002", 
        "value": "{'name': 'MegaGadget', 'quantity': 75, 'price': 49.99}"
      }
    ]
  }
}
EOF

    # Create demo wallet addresses
    cat > "$DEMO_DATA_DIR/demo_addresses.json" << 'EOF'
{
  "demoAddresses": {
    "alice": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6",
    "bob": "0x8ba1f109551bD432803012645Hac136c30C6756",
    "charlie": "0x1234567890123456789012345678901234567890",
    "demo_contract": "TBD_AFTER_DEPLOYMENT",
    "faucet_admin": "0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027"
  }
}
EOF

    success "Demo data generated"
}

# Function to validate demo environment
validate_demo_environment() {
    log "Validating demo environment..."
    
    local validation_passed=true
    
    # Check if LocalNet is running
    if ! curl -f -s "http://localhost:9650/ext/health" > /dev/null 2>&1; then
        error "LocalNet is not running"
        validation_passed=false
    else
        success "LocalNet is accessible"
    fi
    
    # Check if smart contracts are deployed
    if [ ! -f "$PROJECT_ROOT/smart-contracts/deployments/supernet_local-99999.json" ]; then
        error "Smart contracts not deployed"
        validation_passed=false
    else
        success "Smart contracts are deployed"
    fi
    
    # Check faucet service
    if ! curl -f -s "http://localhost:3000/health" > /dev/null 2>&1; then
        warning "Faucet service not accessible (will start during demo)"
    else
        success "Faucet service is accessible"
    fi
    
    # Check explorer service
    if ! curl -f -s "http://localhost:4000/api/v1/health" > /dev/null 2>&1; then
        warning "Explorer service not accessible (may still be starting)"
    else
        success "Explorer service is accessible"
    fi
    
    if [ "$validation_passed" = true ]; then
        success "Demo environment validation passed"
        return 0
    else
        error "Demo environment validation failed"
        return 1
    fi
}

# Function to populate demo environment with sample data
populate_demo_environment() {
    log "Populating demo environment with sample data..."
    
    cd "$PROJECT_ROOT"
    
    # Deploy sample data using the interaction script
    if [ -f "smart-contracts/scripts/interact.ts" ]; then
        log "Populating smart contract with demo data..."
        
        cd smart-contracts
        
        # Set demo data using the interaction script
        npm run interact -- --action set --key "demo:setup" --value "Sprint 3 Demo Environment Ready" || true
        npm run interact -- --action set --key "demo:timestamp" --value "$(date -u +%Y-%m-%dT%H:%M:%SZ)" || true
        npm run interact -- --action set --key "demo:version" --value "1.0.0-sprint3" || true
        
        cd ..
        success "Smart contract populated with demo data"
    else
        warning "Smart contract interaction script not found"
    fi
    
    # Create demo transaction history
    log "Creating demo transaction history..."
    
    # Use the faucet to create some transaction history
    for address in "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6" "0x8ba1f109551bD432803012645Hac136c30C6756"; do
        curl -X POST "http://localhost:3000/api/drip" \
             -H "Content-Type: application/json" \
             -d "{\"address\": \"$address\"}" \
             --silent --output /dev/null || true
        sleep 2
    done
    
    success "Demo environment populated"
}

# Function to create demo reset script
create_demo_reset_script() {
    log "Creating demo reset script..."
    
    cat > "$SCRIPT_DIR/reset_demo.sh" << 'EOF'
#!/bin/bash

# Quick Demo Reset Script
# Resets the demo environment to a clean state

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "🔄 Resetting demo environment..."

# Clear demo logs
rm -f "$SCRIPT_DIR/logs/"*.log

# Reset smart contract state (deploy fresh)
cd "$PROJECT_ROOT/smart-contracts"
npm run deploy:local --silent

# Repopulate with demo data
cd "$PROJECT_ROOT"
"$SCRIPT_DIR/setup_demo_environment.sh" --populate-only

echo "✅ Demo environment reset complete!"
EOF

    chmod +x "$SCRIPT_DIR/reset_demo.sh"
    success "Demo reset script created"
}

# Function to create demo monitoring dashboard
create_demo_monitoring() {
    log "Creating demo monitoring dashboard..."
    
    cat > "$SCRIPT_DIR/monitor_demo.sh" << 'EOF'
#!/bin/bash

# Demo Environment Monitoring Script
# Provides real-time status of all demo components

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

check_service() {
    local name="$1"
    local url="$2"
    
    if curl -f -s "$url" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ $name${NC}"
        return 0
    else
        echo -e "${RED}❌ $name${NC}"
        return 1
    fi
}

echo "🎭 SuperNet Demo Environment Status"
echo "=================================="
echo ""

# Check all services
check_service "LocalNet RPC" "http://localhost:9650/ext/health"
check_service "Faucet Backend" "http://localhost:3000/health"
check_service "Faucet Frontend" "http://localhost:3001"
check_service "Explorer" "http://localhost:4000/api/v1/health"

echo ""
echo "📋 Quick Access URLs:"
echo "   • Faucet UI: http://localhost:3001"
echo "   • Explorer: http://localhost:4000"
echo "   • RPC Endpoint: http://localhost:9650/ext/bc/C/rpc"

# Show contract address if available
if [ -f "../smart-contracts/deployments/supernet_local-99999.json" ]; then
    CONTRACT_ADDR=$(cat "../smart-contracts/deployments/supernet_local-99999.json" | grep -o '"address":"[^"]*"' | cut -d'"' -f4)
    echo "   • Smart Contract: $CONTRACT_ADDR"
fi

echo ""
echo "🔄 Use './reset_demo.sh' to reset the environment"
echo "📊 Use 'npm run validate:deployment' to run full validation"
EOF

    chmod +x "$SCRIPT_DIR/monitor_demo.sh"
    success "Demo monitoring dashboard created"
}

# Function to create demo presentation assets
create_demo_assets() {
    log "Creating demo presentation assets..."
    
    # Create README for demo
    cat > "$SCRIPT_DIR/README.md" << 'EOF'
# SuperNet Sprint 3 Demo Environment

## Quick Start

1. **Setup Demo Environment:**
   ```bash
   ./setup_demo_environment.sh
   ```

2. **Monitor Demo Status:**
   ```bash
   ./monitor_demo.sh
   ```

3. **Reset Demo (if needed):**
   ```bash
   ./reset_demo.sh
   ```

## Demo Scenarios

### Scenario 1: Happy Path Demo
- **Duration:** 5 minutes
- **Audience:** General stakeholders
- **Focus:** End-to-end user experience

### Scenario 2: Technical Deep Dive
- **Duration:** 10 minutes  
- **Audience:** Engineering teams
- **Focus:** Smart contract integration and precompile usage

### Scenario 3: Performance Showcase
- **Duration:** 7 minutes
- **Audience:** Technical leadership
- **Focus:** Performance metrics and robustness features

## Demo URLs

- **Faucet UI:** http://localhost:3001
- **Explorer:** http://localhost:4000
- **RPC Endpoint:** http://localhost:9650/ext/bc/C/rpc

## Demo Data

Sample data is automatically populated including:
- User profiles (Alice, Bob, Charlie)
- Application settings
- Business inventory data
- Transaction history

## Troubleshooting

- **Services not starting:** Run `npm run deploy:stack` from project root
- **Demo data missing:** Run `./setup_demo_environment.sh --populate-only`
- **Performance issues:** Run `./reset_demo.sh` to clean state
EOF

    success "Demo assets created"
}

# Function to display demo environment summary
display_demo_summary() {
    demo_header "SuperNet Sprint 3 Demo Environment Ready!"
    echo ""
    echo "🎯 Demo Environment Features:"
    echo "   • Stable, reproducible demo setup"
    echo "   • Pre-populated with realistic sample data"
    echo "   • Quick reset capability for multiple demos"
    echo "   • Real-time monitoring dashboard"
    echo "   • Multiple demo scenarios prepared"
    echo ""
    echo "📋 Available Commands:"
    echo "   • ./monitor_demo.sh - Check environment status"
    echo "   • ./reset_demo.sh - Reset to clean state"
    echo "   • npm run validate:deployment - Full validation"
    echo ""
    echo "🌐 Demo URLs:"
    echo "   • Faucet UI: http://localhost:3001"
    echo "   • Explorer: http://localhost:4000"
    echo "   • RPC: http://localhost:9650/ext/bc/C/rpc"
    echo ""
    echo "🎭 Ready for Sprint 3 demonstrations!"
}

# Main execution
main() {
    demo_header "Setting up SuperNet Sprint 3 Demo Environment"
    echo ""
    
    # Parse command line arguments
    POPULATE_ONLY=false
    SKIP_VALIDATION=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --populate-only)
                POPULATE_ONLY=true
                shift
                ;;
            --skip-validation)
                SKIP_VALIDATION=true
                shift
                ;;
            -h|--help)
                echo "Usage: $0 [OPTIONS]"
                echo "Options:"
                echo "  --populate-only    Only populate data, skip setup"
                echo "  --skip-validation  Skip environment validation"
                echo "  -h, --help         Show this help message"
                exit 0
                ;;
            *)
                error "Unknown option: $1"
                exit 1
                ;;
        esac
    done
    
    # Execute setup steps
    if [ "$POPULATE_ONLY" = false ]; then
        create_demo_directories
        generate_demo_data
        create_demo_reset_script
        create_demo_monitoring
        create_demo_assets
    fi
    
    if [ "$SKIP_VALIDATION" = false ]; then
        if ! validate_demo_environment; then
            error "Demo environment validation failed"
            echo "Please ensure LocalNet and smart contracts are deployed"
            echo "Run: npm run deploy:stack"
            exit 1
        fi
    fi
    
    populate_demo_environment
    
    display_demo_summary
}

# Handle script interruption
trap 'echo ""; error "Demo setup interrupted"; exit 1' INT TERM

# Run main function
main "$@"
