#!/bin/bash

# SuperNet Avalanche-CLI Integration Setup
# Addresses SPRINT3_CRITICAL_ANALYSIS.md missing CLI tooling

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
AVALANCHE_CLI_VERSION="v1.6.0"
AVALANCHE_CLI_URL="https://github.com/ava-labs/avalanche-cli/releases/download/${AVALANCHE_CLI_VERSION}"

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
    echo -e "${PURPLE}"
    cat << 'EOF'
   ____                       _   _      _   
  / ___| _   _ _ __   ___ _ __| \ | | ___| |_ 
  \___ \| | | | '_ \ / _ \ '__|  \| |/ _ \ __|
   ___) | |_| | |_) |  __/ |  | |\  |  __/ |_ 
  |____/ \__,_| .__/ \___|_|  |_| \_|\___|\__|
              |_|                             
  
  🛠️  Avalanche-CLI Integration Setup
  ⚡ Professional Subnet Management
EOF
    echo -e "${NC}"
}

# Detect OS and architecture
detect_platform() {
    local os=$(uname -s | tr '[:upper:]' '[:lower:]')
    local arch=$(uname -m)
    
    case "$os" in
        linux)
            OS="linux"
            ;;
        darwin)
            OS="darwin"
            ;;
        *)
            log_error "Unsupported operating system: $os"
            exit 1
            ;;
    esac
    
    case "$arch" in
        x86_64|amd64)
            ARCH="amd64"
            ;;
        arm64|aarch64)
            ARCH="arm64"
            ;;
        *)
            log_error "Unsupported architecture: $arch"
            exit 1
            ;;
    esac
    
    log_info "Detected platform: $OS-$ARCH"
}

# Install Avalanche-CLI
install_avalanche_cli() {
    log_info "Installing Avalanche-CLI $AVALANCHE_CLI_VERSION..."
    
    detect_platform
    
    local binary_name="avalanche-cli-${OS}-${ARCH}"
    local download_url="${AVALANCHE_CLI_URL}/${binary_name}"
    local install_dir="/usr/local/bin"
    local binary_path="$install_dir/avalanche"
    
    # Create temporary directory
    local temp_dir=$(mktemp -d)
    cd "$temp_dir"
    
    # Download binary
    log_info "Downloading from: $download_url"
    if command -v curl &> /dev/null; then
        curl -L -o "$binary_name" "$download_url"
    elif command -v wget &> /dev/null; then
        wget -O "$binary_name" "$download_url"
    else
        log_error "Neither curl nor wget found. Please install one of them."
        exit 1
    fi
    
    # Make executable
    chmod +x "$binary_name"
    
    # Install to system path
    if [ -w "$install_dir" ]; then
        mv "$binary_name" "$binary_path"
    else
        log_info "Installing to system directory requires sudo..."
        sudo mv "$binary_name" "$binary_path"
    fi
    
    # Cleanup
    cd "$PROJECT_ROOT"
    rm -rf "$temp_dir"
    
    # Verify installation
    if command -v avalanche &> /dev/null; then
        local version=$(avalanche --version 2>/dev/null | head -1)
        log_success "Avalanche-CLI installed successfully: $version"
    else
        log_error "Avalanche-CLI installation failed"
        exit 1
    fi
}

# Create SuperNet subnet configuration
create_subnet_config() {
    log_info "Creating SuperNet subnet configuration..."
    
    local config_dir="$PROJECT_ROOT/avalanche-cli"
    mkdir -p "$config_dir"
    
    # Create subnet configuration
    cat > "$config_dir/supernet-subnet.json" << 'EOF'
{
  "name": "supernet",
  "vm": "subnet-evm",
  "chainId": 99999,
  "description": "SuperNet KV Precompile Subnet",
  "version": "v0.5.0",
  "genesis": {
    "config": {
      "chainId": 99999,
      "homesteadBlock": 0,
      "eip150Block": 0,
      "eip150Hash": "0x2086799aeebeae135c246c65021c82b4e15a2c451340993aacfd2751886514f0",
      "eip155Block": 0,
      "eip158Block": 0,
      "byzantiumBlock": 0,
      "constantinopleBlock": 0,
      "petersburgBlock": 0,
      "istanbulBlock": 0,
      "muirGlacierBlock": 0,
      "subnetEVMTimestamp": 0,
      "feeConfig": {
        "gasLimit": 20000000,
        "minBaseFee": 1000000000,
        "targetGas": 100000000,
        "baseFeeChangeDenominator": 48,
        "minBlockGasCost": 0,
        "maxBlockGasCost": 10000000,
        "targetBlockRate": 2,
        "blockGasCostStep": 500000
      },
      "precompileUpgrades": [
        {
          "kvStoreConfig": {
            "blockTimestamp": 0,
            "adminAddresses": [
              "0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC"
            ]
          }
        }
      ]
    },
    "alloc": {
      "0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC": {
        "balance": "0x295BE96E64066972000000"
      },
      "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b": {
        "balance": "0x295BE96E64066972000000"
      }
    },
    "nonce": "0x0",
    "timestamp": "0x0",
    "extraData": "0x00",
    "gasLimit": "0x1312D00",
    "difficulty": "0x0",
    "mixHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
    "coinbase": "0x0000000000000000000000000000000000000000",
    "number": "0x0",
    "gasUsed": "0x0",
    "parentHash": "0x0000000000000000000000000000000000000000000000000000000000000000"
  },
  "validators": [
    {
      "nodeID": "NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg",
      "weight": 100
    },
    {
      "nodeID": "NodeID-MFrZFVCXPv5iCn6M9K6XduxGTYp891xXZ",
      "weight": 100
    },
    {
      "nodeID": "NodeID-NFBbbJ4qCmNaCzeW7sxErhvWqvEQMnYcN",
      "weight": 100
    },
    {
      "nodeID": "NodeID-GWPcbFJZFfZreETSoWjPimr846mXEKCtu",
      "weight": 100
    },
    {
      "nodeID": "NodeID-P7oB2McjBGgW2NXXWVYjV8JEDFoW9xDE5",
      "weight": 100
    }
  ]
}
EOF
    
    log_success "Subnet configuration created: $config_dir/supernet-subnet.json"
}

# Create CLI wrapper scripts
create_cli_wrappers() {
    log_info "Creating CLI wrapper scripts..."
    
    # Create subnet management script
    cat > "$PROJECT_ROOT/scripts/subnet_manager.sh" << 'EOF'
#!/bin/bash

# SuperNet Subnet Manager
# Wrapper for Avalanche-CLI subnet operations

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SUBNET_NAME="supernet"
CONFIG_FILE="$PROJECT_ROOT/avalanche-cli/supernet-subnet.json"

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

# Check if Avalanche-CLI is installed
check_cli() {
    if ! command -v avalanche &> /dev/null; then
        log_error "Avalanche-CLI not found. Run: ./scripts/setup_avalanche_cli.sh install"
        exit 1
    fi
}

# Create subnet
create_subnet() {
    log_info "Creating SuperNet subnet..."
    
    if [ ! -f "$CONFIG_FILE" ]; then
        log_error "Subnet configuration not found: $CONFIG_FILE"
        exit 1
    fi
    
    # Create subnet using configuration
    avalanche subnet create "$SUBNET_NAME" \
        --genesis "$CONFIG_FILE" \
        --vm subnet-evm \
        --force
    
    log_success "Subnet '$SUBNET_NAME' created successfully"
}

# Deploy subnet locally
deploy_local() {
    log_info "Deploying SuperNet subnet locally..."
    
    avalanche subnet deploy "$SUBNET_NAME" \
        --local \
        --avalanchego-version latest
    
    log_success "Subnet deployed locally"
    
    # Show connection details
    log_info "🔗 Connection Details:"
    avalanche subnet describe "$SUBNET_NAME" --local
}

# Deploy subnet to Fuji testnet
deploy_fuji() {
    log_info "Deploying SuperNet subnet to Fuji testnet..."
    
    log_warning "This requires a funded wallet and will consume AVAX"
    read -p "Continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deployment cancelled"
        return 0
    fi
    
    avalanche subnet deploy "$SUBNET_NAME" \
        --fuji \
        --threshold 3 \
        --same-control-key
    
    log_success "Subnet deployed to Fuji testnet"
    
    # Show connection details
    log_info "🔗 Connection Details:"
    avalanche subnet describe "$SUBNET_NAME" --fuji
}

# Show subnet status
status() {
    log_info "SuperNet subnet status:"
    
    if avalanche subnet list | grep -q "$SUBNET_NAME"; then
        avalanche subnet describe "$SUBNET_NAME"
    else
        log_warning "Subnet '$SUBNET_NAME' not found"
    fi
}

# Add validator to subnet
add_validator() {
    local node_id="$1"
    local weight="${2:-100}"
    
    if [ -z "$node_id" ]; then
        log_error "Usage: $0 add-validator <node-id> [weight]"
        exit 1
    fi
    
    log_info "Adding validator $node_id with weight $weight..."
    
    avalanche subnet addValidator "$SUBNET_NAME" \
        --node-id "$node_id" \
        --weight "$weight" \
        --local
    
    log_success "Validator added successfully"
}

# Remove validator from subnet
remove_validator() {
    local node_id="$1"
    
    if [ -z "$node_id" ]; then
        log_error "Usage: $0 remove-validator <node-id>"
        exit 1
    fi
    
    log_info "Removing validator $node_id..."
    
    avalanche subnet removeValidator "$SUBNET_NAME" \
        --node-id "$node_id" \
        --local
    
    log_success "Validator removed successfully"
}

# Export subnet configuration
export_config() {
    local output_file="${1:-supernet-export.json}"
    
    log_info "Exporting subnet configuration to $output_file..."
    
    avalanche subnet export "$SUBNET_NAME" \
        --output "$output_file"
    
    log_success "Configuration exported to $output_file"
}

# Import subnet configuration
import_config() {
    local config_file="$1"
    
    if [ -z "$config_file" ] || [ ! -f "$config_file" ]; then
        log_error "Usage: $0 import <config-file>"
        exit 1
    fi
    
    log_info "Importing subnet configuration from $config_file..."
    
    avalanche subnet import file "$config_file"
    
    log_success "Configuration imported successfully"
}

# Show help
show_help() {
    echo "SuperNet Subnet Manager"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  create              Create SuperNet subnet"
    echo "  deploy-local        Deploy subnet locally"
    echo "  deploy-fuji         Deploy subnet to Fuji testnet"
    echo "  status              Show subnet status"
    echo "  add-validator       Add validator to subnet"
    echo "  remove-validator    Remove validator from subnet"
    echo "  export              Export subnet configuration"
    echo "  import              Import subnet configuration"
    echo "  help                Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 create                                    # Create subnet"
    echo "  $0 deploy-local                              # Deploy locally"
    echo "  $0 add-validator NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg 100"
    echo "  $0 export supernet-config.json               # Export config"
}

# Main command handling
main() {
    check_cli
    
    case "${1:-}" in
        create)
            create_subnet
            ;;
        deploy-local)
            deploy_local
            ;;
        deploy-fuji)
            deploy_fuji
            ;;
        status)
            status
            ;;
        add-validator)
            add_validator "$2" "$3"
            ;;
        remove-validator)
            remove_validator "$2"
            ;;
        export)
            export_config "$2"
            ;;
        import)
            import_config "$2"
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: ${1:-}"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
EOF
    
    chmod +x "$PROJECT_ROOT/scripts/subnet_manager.sh"
    log_success "Subnet manager script created: scripts/subnet_manager.sh"
    
    # Create network management script
    cat > "$PROJECT_ROOT/scripts/network_manager.sh" << 'EOF'
#!/bin/bash

# SuperNet Network Manager
# Wrapper for Avalanche-CLI network operations

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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

# Check if Avalanche-CLI is installed
check_cli() {
    if ! command -v avalanche &> /dev/null; then
        log_error "Avalanche-CLI not found. Run: ./scripts/setup_avalanche_cli.sh install"
        exit 1
    fi
}

# Start local network
start_network() {
    local num_validators="${1:-5}"
    
    log_info "Starting local Avalanche network with $num_validators validators..."
    
    avalanche network start \
        --avalanchego-version latest \
        --num-validators "$num_validators"
    
    log_success "Local network started with $num_validators validators"
    
    # Show network status
    avalanche network status
}

# Stop local network
stop_network() {
    log_info "Stopping local Avalanche network..."
    
    avalanche network stop
    
    log_success "Local network stopped"
}

# Show network status
status() {
    log_info "Network status:"
    
    avalanche network status
}

# Clean network data
clean() {
    log_warning "This will remove all local network data"
    read -p "Continue? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Clean cancelled"
        return 0
    fi
    
    log_info "Cleaning local network data..."
    
    avalanche network clean
    
    log_success "Network data cleaned"
}

# Show help
show_help() {
    echo "SuperNet Network Manager"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  start [validators]   Start local network (default: 5 validators)"
    echo "  stop                 Stop local network"
    echo "  status               Show network status"
    echo "  clean                Clean network data"
    echo "  help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 start             # Start with 5 validators"
    echo "  $0 start 7           # Start with 7 validators"
    echo "  $0 status            # Show network status"
    echo "  $0 stop              # Stop network"
}

# Main command handling
main() {
    check_cli
    
    case "${1:-}" in
        start)
            start_network "$2"
            ;;
        stop)
            stop_network
            ;;
        status)
            status
            ;;
        clean)
            clean
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: ${1:-}"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
EOF
    
    chmod +x "$PROJECT_ROOT/scripts/network_manager.sh"
    log_success "Network manager script created: scripts/network_manager.sh"
}

# Create CLI documentation
create_cli_documentation() {
    log_info "Creating Avalanche-CLI documentation..."
    
    mkdir -p "$PROJECT_ROOT/docs/dev/avalanche-cli"
    
    cat > "$PROJECT_ROOT/docs/dev/avalanche-cli/README.md" << 'EOF'
# Avalanche-CLI Integration

This document describes the Avalanche-CLI integration for SuperNet subnet management.

## Overview

The Avalanche-CLI provides professional-grade tools for:
- Subnet creation and deployment
- Validator management
- Network operations
- Configuration management

## Installation

```bash
# Install Avalanche-CLI
./scripts/setup_avalanche_cli.sh install

# Verify installation
avalanche --version
```

## Quick Start

### 1. Create SuperNet Subnet

```bash
# Create subnet with KV precompile
./scripts/subnet_manager.sh create

# Deploy locally
./scripts/subnet_manager.sh deploy-local
```

### 2. Network Management

```bash
# Start local network
./scripts/network_manager.sh start

# Check status
./scripts/network_manager.sh status

# Stop network
./scripts/network_manager.sh stop
```

## Subnet Management

### Creating Subnets

```bash
# Create SuperNet subnet
./scripts/subnet_manager.sh create

# Check status
./scripts/subnet_manager.sh status
```

### Deployment Options

#### Local Deployment
```bash
# Deploy to local network
./scripts/subnet_manager.sh deploy-local

# Connection details will be displayed
```

#### Fuji Testnet Deployment
```bash
# Deploy to Fuji testnet (requires funded wallet)
./scripts/subnet_manager.sh deploy-fuji
```

### Validator Management

```bash
# Add validator
./scripts/subnet_manager.sh add-validator NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg 100

# Remove validator
./scripts/subnet_manager.sh remove-validator NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg
```

### Configuration Management

```bash
# Export subnet configuration
./scripts/subnet_manager.sh export supernet-config.json

# Import subnet configuration
./scripts/subnet_manager.sh import supernet-config.json
```

## Network Operations

### Local Network

```bash
# Start with default 5 validators
./scripts/network_manager.sh start

# Start with custom validator count
./scripts/network_manager.sh start 7

# Check network status
./scripts/network_manager.sh status

# Stop network
./scripts/network_manager.sh stop

# Clean network data
./scripts/network_manager.sh clean
```

## Configuration Files

### Subnet Configuration

The subnet configuration is stored in `avalanche-cli/supernet-subnet.json`:

```json
{
  "name": "supernet",
  "vm": "subnet-evm",
  "chainId": 99999,
  "description": "SuperNet KV Precompile Subnet",
  "precompileUpgrades": [
    {
      "kvStoreConfig": {
        "blockTimestamp": 0,
        "adminAddresses": ["0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC"]
      }
    }
  ]
}
```

### Genesis Configuration

The genesis includes:
- KV precompile activation at timestamp 0
- Pre-funded accounts for testing
- Optimized fee configuration
- 5-validator setup

## Integration with Existing Tools

### Docker Compose Integration

```bash
# Use with existing LocalNet
./scripts/start_demo.sh

# Or use Avalanche-CLI network
./scripts/network_manager.sh start
./scripts/subnet_manager.sh deploy-local
```

### Monitoring Integration

```bash
# Start network with monitoring
./scripts/network_manager.sh start
./scripts/setup_alerting.sh start

# Deploy subnet and monitor
./scripts/subnet_manager.sh deploy-local
```

## Advanced Usage

### Custom Genesis

```bash
# Edit genesis configuration
vim avalanche-cli/supernet-subnet.json

# Recreate subnet with new config
./scripts/subnet_manager.sh create
```

### Multi-Network Deployment

```bash
# Local development
./scripts/subnet_manager.sh deploy-local

# Fuji testing
./scripts/subnet_manager.sh deploy-fuji

# Mainnet (when ready)
./scripts/subnet_manager.sh deploy-mainnet
```

## Troubleshooting

### Common Issues

**CLI not found:**
```bash
# Reinstall CLI
./scripts/setup_avalanche_cli.sh install
```

**Network start fails:**
```bash
# Clean and restart
./scripts/network_manager.sh clean
./scripts/network_manager.sh start
```

**Subnet deployment fails:**
```bash
# Check network status
./scripts/network_manager.sh status

# Recreate subnet
./scripts/subnet_manager.sh create
```

### Support Resources

- [Avalanche-CLI Documentation](https://docs.avax.network/tooling/cli-guides)
- [Subnet Development Guide](https://docs.avax.network/subnets)
- [SuperNet LocalNet Guide](../localnet/README.md)

## Best Practices

1. **Development Workflow**
   - Use local network for development
   - Test on Fuji before mainnet
   - Export configurations for backup

2. **Validator Management**
   - Use appropriate weights
   - Monitor validator health
   - Plan for validator rotation

3. **Configuration Management**
   - Version control configurations
   - Document changes
   - Test configuration changes

---

**Avalanche-CLI Integration** - Professional subnet management for SuperNet development and deployment.
EOF
    
    log_success "CLI documentation created: docs/dev/avalanche-cli/README.md"
}

# Main execution
main() {
    print_banner
    
    log_info "Setting up Avalanche-CLI integration to address SPRINT3_CRITICAL_ANALYSIS.md findings..."
    echo ""
    
    case "${1:-}" in
        install)
            install_avalanche_cli
            create_subnet_config
            create_cli_wrappers
            create_cli_documentation
            log_success "Avalanche-CLI integration setup complete!"
            echo ""
            log_info "🛠️  Available Commands:"
            echo "  • avalanche --version                    # Check CLI version"
            echo "  • ./scripts/subnet_manager.sh create     # Create SuperNet subnet"
            echo "  • ./scripts/network_manager.sh start     # Start local network"
            echo ""
            log_info "📚 Documentation:"
            echo "  • docs/dev/avalanche-cli/README.md       # Complete CLI guide"
            ;;
        config)
            create_subnet_config
            ;;
        wrappers)
            create_cli_wrappers
            ;;
        docs)
            create_cli_documentation
            ;;
        *)
            echo "SuperNet Avalanche-CLI Integration Setup"
            echo ""
            echo "Addresses SPRINT3_CRITICAL_ANALYSIS.md missing CLI tooling:"
            echo "  • No Avalanche-CLI integration"
            echo "  • Missing professional subnet management"
            echo "  • No CLI wrapper scripts"
            echo ""
            echo "Usage: $0 <command>"
            echo ""
            echo "Commands:"
            echo "  install     Install CLI and create all components"
            echo "  config      Create subnet configuration only"
            echo "  wrappers    Create CLI wrapper scripts only"
            echo "  docs        Create documentation only"
            echo ""
            echo "Examples:"
            echo "  $0 install                 # Complete setup"
            echo "  $0 config                  # Just configuration"
            ;;
    esac
}

# Run main function
main "$@"
