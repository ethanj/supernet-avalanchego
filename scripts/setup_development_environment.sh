#!/bin/bash

# SuperNet Development Environment Setup Script
# Sets up complete development environment for Sprint 3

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

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check Node.js version
check_node_version() {
    if command_exists node; then
        local node_version=$(node --version | cut -d'v' -f2)
        local major_version=$(echo $node_version | cut -d'.' -f1)
        
        if [ "$major_version" -ge 18 ]; then
            success "Node.js version $node_version is compatible"
            return 0
        else
            error "Node.js version $node_version is too old. Please install Node.js 18 or later"
            return 1
        fi
    else
        error "Node.js is not installed. Please install Node.js 18 or later"
        return 1
    fi
}

# Function to install dependencies
install_dependencies() {
    log "Installing project dependencies..."
    
    cd "$PROJECT_ROOT"
    
    # Install root dependencies
    log "Installing root dependencies..."
    npm install
    
    # Install smart contract dependencies
    if [ -d "smart-contracts" ]; then
        log "Installing smart contract dependencies..."
        cd smart-contracts
        npm install
        cd ..
    fi
    
    # Install faucet dependencies if directory exists
    if [ -d "tooling/faucet" ]; then
        log "Installing faucet dependencies..."
        cd tooling/faucet
        npm install
        
        # Install frontend dependencies if they exist
        if [ -d "frontend" ]; then
            log "Installing faucet frontend dependencies..."
            cd frontend
            npm install
            cd ..
        fi
        cd ../..
    fi
    
    success "All dependencies installed"
}

# Function to setup Foundry
setup_foundry() {
    log "Setting up Foundry..."
    
    if command_exists forge; then
        success "Foundry is already installed"
        forge --version
    else
        log "Installing Foundry..."
        curl -L https://foundry.paradigm.xyz | bash
        source ~/.bashrc
        foundryup
        
        if command_exists forge; then
            success "Foundry installed successfully"
        else
            error "Foundry installation failed"
            return 1
        fi
    fi
    
    # Initialize Foundry in smart-contracts directory
    if [ -d "$PROJECT_ROOT/smart-contracts" ]; then
        cd "$PROJECT_ROOT/smart-contracts"
        
        if [ ! -d "lib" ]; then
            log "Initializing Foundry dependencies..."
            forge install OpenZeppelin/openzeppelin-contracts
            forge install foundry-rs/forge-std
        fi
        
        cd "$PROJECT_ROOT"
    fi
}

# Function to validate genesis configuration
validate_genesis() {
    log "Validating genesis configuration..."
    
    cd "$PROJECT_ROOT"
    
    if [ -f "scripts/validate_genesis.js" ]; then
        if npm run validate:genesis; then
            success "Genesis configuration is valid"
        else
            error "Genesis configuration validation failed"
            return 1
        fi
    else
        warning "Genesis validation script not found"
    fi
}

# Function to compile smart contracts
compile_contracts() {
    log "Compiling smart contracts..."
    
    if [ -d "$PROJECT_ROOT/smart-contracts" ]; then
        cd "$PROJECT_ROOT/smart-contracts"
        
        # Compile with Hardhat
        log "Compiling with Hardhat..."
        npm run compile
        
        # Compile with Foundry
        if command_exists forge; then
            log "Compiling with Foundry..."
            forge build
        fi
        
        success "Smart contracts compiled successfully"
        cd "$PROJECT_ROOT"
    else
        warning "Smart contracts directory not found"
    fi
}

# Function to run tests
run_tests() {
    log "Running test suite..."
    
    cd "$PROJECT_ROOT"
    
    # Run smart contract tests
    if [ -d "smart-contracts" ]; then
        log "Running smart contract tests..."
        cd smart-contracts
        
        # Hardhat tests
        npm test
        
        # Foundry tests if available
        if command_exists forge; then
            forge test
        fi
        
        cd ..
    fi
    
    # Run integration tests if available
    if [ -f "scripts/test_end_to_end_integration.js" ]; then
        log "Integration tests available (run after LocalNet is started)"
    fi
    
    success "Test suite completed"
}

# Function to create development configuration
create_dev_config() {
    log "Creating development configuration..."
    
    cd "$PROJECT_ROOT"
    
    # Create .env.example if it doesn't exist
    if [ ! -f ".env.example" ]; then
        cat > .env.example << EOF
# SuperNet Development Environment Configuration

# Network Configuration
LOCALNET_RPC_URL=http://localhost:9650/ext/bc/C/rpc
TESTNET_RPC_URL=https://api.avax-test.network/ext/bc/C/rpc

# Private Keys (DO NOT USE IN PRODUCTION)
PRIVATE_KEY=0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027

# API Keys
ETHERSCAN_API_KEY=your_etherscan_api_key_here
COINMARKETCAP_API_KEY=your_coinmarketcap_api_key_here

# Service URLs
FAUCET_URL=http://localhost:3000
EXPLORER_URL=http://localhost:4000

# Redis Configuration (for faucet)
REDIS_URL=redis://localhost:6379

# Database Configuration (for explorer)
DATABASE_URL=postgresql://supernet:password@localhost:5432/blockscout
EOF
        success "Created .env.example file"
    fi
    
    # Create development scripts if they don't exist
    if [ ! -f "scripts/start_localnet.sh" ]; then
        cat > scripts/start_localnet.sh << 'EOF'
#!/bin/bash
# Start SuperNet LocalNet
echo "🚀 Starting SuperNet LocalNet..."
./supernet-cli infra start --localnet
EOF
        chmod +x scripts/start_localnet.sh
        success "Created start_localnet.sh script"
    fi
}

# Function to display setup summary
display_summary() {
    log "Development environment setup complete!"
    echo ""
    echo "📋 Setup Summary:"
    echo "=================="
    echo ""
    echo "✅ Dependencies installed"
    echo "✅ Smart contracts compiled"
    echo "✅ Test suite validated"
    echo "✅ Development configuration created"
    echo ""
    echo "🚀 Next Steps:"
    echo "=============="
    echo ""
    echo "1. Start LocalNet:"
    echo "   ./scripts/start_localnet.sh"
    echo ""
    echo "2. Deploy smart contracts:"
    echo "   npm run deploy:contracts"
    echo ""
    echo "3. Start faucet (in separate terminal):"
    echo "   cd tooling/faucet && docker-compose up -d"
    echo ""
    echo "4. Start explorer (in separate terminal):"
    echo "   cd tooling/explorer && docker-compose up -d"
    echo ""
    echo "5. Run integration tests:"
    echo "   npm run test:integration"
    echo ""
    echo "6. Interact with contracts:"
    echo "   npm run interact:contracts"
    echo ""
    echo "📚 Available Commands:"
    echo "====================="
    echo ""
    echo "npm run test:all          - Run all tests"
    echo "npm run deploy:stack      - Deploy complete stack"
    echo "npm run build:contracts   - Compile smart contracts"
    echo "npm run demo:prepare      - Prepare demo environment"
    echo "npm run demo:run          - Run demo scenarios"
    echo ""
    echo "🎯 Development environment is ready!"
}

# Main execution
main() {
    echo ""
    log "🛠️  SuperNet Development Environment Setup"
    log "=========================================="
    echo ""
    
    # Check prerequisites
    log "Checking prerequisites..."
    
    if ! check_node_version; then
        exit 1
    fi
    
    if ! command_exists git; then
        error "Git is not installed"
        exit 1
    fi
    
    if ! command_exists docker; then
        warning "Docker is not installed - some services may not work"
    fi
    
    if ! command_exists docker-compose; then
        warning "Docker Compose is not installed - some services may not work"
    fi
    
    success "Prerequisites check completed"
    
    # Setup steps
    install_dependencies
    setup_foundry
    validate_genesis
    compile_contracts
    run_tests
    create_dev_config
    
    # Display summary
    display_summary
}

# Handle script interruption
trap 'echo ""; log "Setup interrupted"; exit 1' INT TERM

# Run main function
main "$@"
