#!/bin/bash

# setup-supernet-node-repo.sh
# Script to set up the separate supernet-node repository structure and sync automation

set -e

echo "🚀 Setting up Supernet Node Repository Structure"

# Configuration
SUPERNET_NODE_REPO="supernet-node"
MONOREPO_PATH="$(pwd)"

echo "📁 Creating supernet-node repository structure..."

# Create temporary directory for repository setup
mkdir -p "/tmp/${SUPERNET_NODE_REPO}"
cd "/tmp/${SUPERNET_NODE_REPO}"

# Initialize git repository
git init

# Create directory structure
mkdir -p avalanchego subnet-evm precompiles scripts docs configs .github/workflows

# Create README.md for supernet-node repository
cat > README.md << 'EOF'
# Supernet Node Software

Official repository for Supernet node software - a custom Avalanche L1 blockchain optimized for AI context and portable memory.

## Quick Start

```bash
# Clone the repository
git clone <repository-url>
cd supernet-node

# Run local development network
./scripts/start-local-network.sh

# Check network status
./scripts/check-network-status.sh
```

## Components

- **avalanchego/**: Custom Avalanche node implementation
- **subnet-evm/**: Custom EVM subnet with AI-focused precompiles
- **precompiles/**: Stateful precompiles for AI context operations
- **scripts/**: Node operation and deployment scripts
- **configs/**: Network and deployment configurations

## Documentation

- [Node Setup Guide](docs/node-setup.md)
- [Validator Guide](docs/validator-guide.md)
- [Precompile Documentation](docs/precompiles.md)
- [Network Configuration](docs/network-config.md)

## Network Information

- **Testnet**: Fuji Testnet deployment
- **Local Development**: 5-validator local network
- **Chain ID**: [To be configured]
- **RPC Endpoints**: [To be configured]

## Support

For technical support and questions:
- Documentation: [Link to docs]
- Issues: [GitHub Issues]
- Community: [Discord/Telegram]

---

*This repository contains the node software components extracted from the main Supernet monorepo for focused distribution and deployment.*
EOF

# Create node setup documentation
cat > docs/node-setup.md << 'EOF'
# Supernet Node Setup Guide

## Prerequisites

- Go 1.21+
- Docker and Docker Compose
- Git
- 8GB+ RAM
- 100GB+ storage

## Installation

### Option 1: Binary Installation (Recommended)

```bash
# Download latest release
curl -L https://github.com/supernet/supernet-node/releases/latest/download/supernet-node-linux-amd64.tar.gz | tar xz

# Install binaries
sudo mv supernet-node-*/bin/* /usr/local/bin/
```

### Option 2: Build from Source

```bash
# Clone repository
git clone https://github.com/supernet/supernet-node.git
cd supernet-node

# Build node software
./scripts/build.sh

# Install binaries
sudo cp bin/* /usr/local/bin/
```

## Configuration

### Local Development Network

```bash
# Start 5-validator local network
./scripts/start-local-network.sh

# Monitor network status
./scripts/monitor-network.sh
```

### Fuji Testnet Connection

```bash
# Configure for Fuji testnet
cp configs/fuji.json ~/.supernet/config.json

# Start node
supernet-node --config ~/.supernet/config.json
```

## Validation

### Becoming a Validator

1. Stake minimum AVAX on P-Chain
2. Add validator to subnet
3. Configure validator node
4. Start validation

See [Validator Guide](validator-guide.md) for detailed instructions.

## Monitoring

The node provides several monitoring endpoints:

- Health: `http://localhost:9650/ext/health`
- Metrics: `http://localhost:9650/ext/metrics`
- Info: `http://localhost:9650/ext/info`

## Troubleshooting

### Common Issues

**Node won't start**
- Check port availability (9650, 9651)
- Verify configuration file syntax
- Check disk space and permissions

**Sync issues**
- Verify network connectivity
- Check firewall settings
- Monitor peer connections

**Performance issues**
- Increase memory allocation
- Check disk I/O performance
- Monitor CPU usage

### Log Analysis

```bash
# View real-time logs
tail -f ~/.supernet/logs/node.log

# Search for errors
grep ERROR ~/.supernet/logs/node.log
```

## Advanced Configuration

### Custom Precompiles

The Supernet node includes custom precompiles for AI operations:

- **KVStore**: Key-value storage for context data
- **VectorOps**: Vector operations for embeddings
- **ContextGraph**: Graph traversal for context relationships

See [Precompile Documentation](precompiles.md) for API details.

### Performance Tuning

```json
{
  "node-config": {
    "db-type": "leveldb",
    "db-dir": "~/.supernet/db",
    "log-level": "info",
    "network-max-clock-difference": "1m",
    "consensus-gossip-frequency": "10ms"
  }
}
```
EOF

# Create validator guide
cat > docs/validator-guide.md << 'EOF'
# Supernet Validator Guide

## Overview

Supernet validators secure the network and process AI context operations. Validators earn rewards for:
- Block production and validation
- Context proof verification
- Vector computation operations

## Requirements

### Minimum Hardware
- 4 CPU cores
- 16GB RAM
- 500GB SSD storage
- 100 Mbps network connection

### Recommended Hardware
- 8+ CPU cores
- 32GB+ RAM
- 1TB+ NVMe SSD
- 1 Gbps network connection

### Staking Requirements
- Minimum AVAX stake on P-Chain
- Subnet validation registration
- Network uptime commitment

## Setup Process

### 1. Prepare Environment

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install dependencies
sudo apt install -y build-essential git curl wget

# Install Go
wget https://go.dev/dl/go1.21.0.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.21.0.linux-amd64.tar.gz
echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc
source ~/.bashrc
```

### 2. Install Supernet Node

```bash
# Download and install
curl -L https://github.com/supernet/supernet-node/releases/latest/download/install.sh | bash
```

### 3. Configure Validator

```bash
# Generate validator credentials
supernet-node create-validator --network fuji

# Configure node
cp configs/validator-fuji.json ~/.supernet/config.json
```

### 4. Register on Subnet

```bash
# Add validator to subnet (requires AVAX stake)
supernet-cli validator add \
  --node-id YOUR_NODE_ID \
  --stake-amount 2000 \
  --start-time $(date -d "+5 minutes" +%s) \
  --end-time $(date -d "+365 days" +%s)
```

### 5. Start Validation

```bash
# Start validator node
systemctl start supernet-validator
systemctl enable supernet-validator

# Monitor status
supernet-cli validator status
```

## Monitoring & Maintenance

### Health Checks

```bash
# Check validator status
curl http://localhost:9650/ext/health

# Check validation progress
curl http://localhost:9650/ext/info

# Monitor peers
curl http://localhost:9650/ext/admin/peers
```

### Performance Monitoring

```bash
# System resources
htop
iostat -x 1
iftop

# Node metrics
curl http://localhost:9650/ext/metrics | grep validator
```

### Log Monitoring

```bash
# Real-time logs
journalctl -u supernet-validator -f

# Error analysis
journalctl -u supernet-validator --since "1 hour ago" | grep ERROR
```

## Rewards & Economics

### Reward Structure
- Base validation rewards: X SUPER per block
- Context proof verification: Y SUPER per proof
- Vector computation: Z SUPER per operation

### Staking Economics
- Minimum stake: 2,000 AVAX
- Delegation available: Yes
- Slashing conditions: Downtime, invalid proofs
- Reward distribution: Daily

## Security Best Practices

### Node Security
- Run on dedicated hardware/VPS
- Use firewall (only necessary ports open)
- Regular security updates
- Monitor for suspicious activity

### Key Management
- Secure private key storage
- Regular backups
- Hardware security modules (recommended)
- Multi-signature setups for large stakes

### Network Security
- VPN or private network recommended
- DDoS protection
- Rate limiting
- Intrusion detection

## Troubleshooting

### Common Issues

**Validator not selected**
- Check stake amount and timing
- Verify node synchronization
- Monitor network participation

**Performance degradation**
- Check resource utilization
- Monitor disk I/O
- Verify network connectivity

**Reward calculation issues**
- Check validation uptime
- Verify proof submission
- Monitor slashing events

### Support Resources
- Technical documentation
- Community forums
- Discord/Telegram support
- GitHub issues

## Upgrade Procedures

### Node Software Updates

```bash
# Download new version
curl -L https://github.com/supernet/supernet-node/releases/latest/download/update.sh | bash

# Restart validator
systemctl restart supernet-validator
```

### Configuration Updates

```bash
# Backup current config
cp ~/.supernet/config.json ~/.supernet/config.json.backup

# Apply new configuration
supernet-cli config update --file new-config.json

# Restart if required
systemctl restart supernet-validator
```
EOF

# Create build script
cat > scripts/build.sh << 'EOF'
#!/bin/bash

# build.sh - Build Supernet node software from source

set -e

echo "🔨 Building Supernet Node Software..."

# Configuration
BUILD_DIR="$(pwd)"
BIN_DIR="${BUILD_DIR}/bin"
VERSION=$(git describe --tags --always --dirty)

echo "📋 Build Information:"
echo "  Version: ${VERSION}"
echo "  Build Dir: ${BUILD_DIR}"
echo "  Binary Dir: ${BIN_DIR}"

# Create binary directory
mkdir -p "${BIN_DIR}"

# Build AvalancheGo
echo "🏗️  Building AvalancheGo..."
cd avalanchego
go mod download
go build -ldflags "-X github.com/ava-labs/avalanchego/version.GitCommit=${VERSION}" -o "${BIN_DIR}/avalanchego" ./main
cd "${BUILD_DIR}"

# Build Subnet-EVM
echo "🏗️  Building Subnet-EVM..."
cd subnet-evm
go mod download
go build -ldflags "-X github.com/ava-labs/subnet-evm/plugin/evm.GitCommit=${VERSION}" -o "${BIN_DIR}/subnet-evm" ./plugin/main
cd "${BUILD_DIR}"

# Build custom tools
echo "🏗️  Building Supernet CLI..."
if [ -f "cmd/supernet-cli/main.go" ]; then
    go build -ldflags "-X main.Version=${VERSION}" -o "${BIN_DIR}/supernet-cli" ./cmd/supernet-cli
fi

# Set permissions
chmod +x "${BIN_DIR}"/*

echo "✅ Build complete!"
echo "📦 Binaries available in: ${BIN_DIR}"
ls -la "${BIN_DIR}"
EOF

# Create start script for local network
cat > scripts/start-local-network.sh << 'EOF'
#!/bin/bash

# start-local-network.sh - Start local 5-validator Supernet network

set -e

echo "🚀 Starting Supernet Local Network..."

# Configuration
NETWORK_NAME="supernet-local"
VALIDATORS=5
DATA_DIR="${HOME}/.supernet-local"

# Check if binaries exist
if [ ! -f "bin/avalanchego" ]; then
    echo "❌ Binaries not found. Run ./scripts/build.sh first."
    exit 1
fi

# Create data directory
mkdir -p "${DATA_DIR}"

# Generate network configuration
echo "📋 Generating network configuration..."
./bin/avalanchego --help > /dev/null  # Verify binary works

# Start validators
echo "🏁 Starting ${VALIDATORS} validators..."

for i in $(seq 1 ${VALIDATORS}); do
    VALIDATOR_DIR="${DATA_DIR}/validator-${i}"
    mkdir -p "${VALIDATOR_DIR}"

    echo "Starting validator ${i}..."
    ./bin/avalanchego \
        --data-dir="${VALIDATOR_DIR}" \
        --http-port=$((9650 + i - 1)) \
        --staking-port=$((9651 + i - 1)) \
        --network-id=local \
        --snow-sample-size=1 \
        --snow-quorum-size=1 \
        --min-delegator-stake=1 \
        --min-validator-stake=1 \
        > "${VALIDATOR_DIR}/node.log" 2>&1 &

    echo $! > "${VALIDATOR_DIR}/node.pid"
done

echo "✅ Network started successfully!"
echo "🌐 RPC Endpoints:"
for i in $(seq 1 ${VALIDATORS}); do
    echo "  Validator ${i}: http://localhost:$((9650 + i - 1))"
done

echo ""
echo "📊 Monitor with: ./scripts/check-network-status.sh"
echo "🛑 Stop with: ./scripts/stop-local-network.sh"
EOF

# Create status check script
cat > scripts/check-network-status.sh << 'EOF'
#!/bin/bash

# check-network-status.sh - Check status of local Supernet network

echo "📊 Supernet Local Network Status"
echo "================================"

DATA_DIR="${HOME}/.supernet-local"

for i in $(seq 1 5); do
    VALIDATOR_DIR="${DATA_DIR}/validator-${i}"
    PID_FILE="${VALIDATOR_DIR}/node.pid"

    if [ -f "${PID_FILE}" ]; then
        PID=$(cat "${PID_FILE}")
        if kill -0 "${PID}" 2>/dev/null; then
            echo "✅ Validator ${i}: Running (PID: ${PID})"

            # Check if RPC is responding
            RPC_PORT=$((9650 + i - 1))
            if curl -s "http://localhost:${RPC_PORT}/ext/health" > /dev/null; then
                echo "   🌐 RPC: http://localhost:${RPC_PORT} (Healthy)"
            else
                echo "   ❌ RPC: Not responding"
            fi
        else
            echo "❌ Validator ${i}: Not running"
        fi
    else
        echo "❌ Validator ${i}: PID file not found"
    fi
done

echo ""
echo "🔗 Network Endpoints:"
echo "  Health: curl http://localhost:9650/ext/health"
echo "  Info: curl http://localhost:9650/ext/info"
echo "  Peers: curl http://localhost:9650/ext/admin/peers"
EOF

# Create sync script from monorepo
cat > scripts/sync-from-monorepo.sh << 'EOF'
#!/bin/bash

# sync-from-monorepo.sh - Sync node software from supernet-monorepo

set -e

MONOREPO_PATH="${1:-../supernet-monorepo}"
SUPERNET_NODE_PATH="$(pwd)"

if [ ! -d "${MONOREPO_PATH}" ]; then
    echo "❌ Monorepo not found at: ${MONOREPO_PATH}"
    echo "Usage: $0 [monorepo-path]"
    exit 1
fi

echo "🔄 Syncing from monorepo: ${MONOREPO_PATH}"

# Sync core components
echo "📁 Syncing avalanchego..."
rsync -av --delete "${MONOREPO_PATH}/core/avalanchego/" "${SUPERNET_NODE_PATH}/avalanchego/"

echo "📁 Syncing subnet-evm..."
rsync -av --delete "${MONOREPO_PATH}/core/subnet-evm/" "${SUPERNET_NODE_PATH}/subnet-evm/"

echo "📁 Syncing precompiles..."
rsync -av --delete "${MONOREPO_PATH}/core/precompiles/" "${SUPERNET_NODE_PATH}/precompiles/"

# Sync relevant configurations
echo "📁 Syncing configurations..."
rsync -av "${MONOREPO_PATH}/genesis/" "${SUPERNET_NODE_PATH}/configs/genesis/"
rsync -av "${MONOREPO_PATH}/config/environments/" "${SUPERNET_NODE_PATH}/configs/environments/"

# Update build information
echo "📝 Updating build information..."
COMMIT_HASH=$(cd "${MONOREPO_PATH}" && git rev-parse HEAD)
echo "# Synced from supernet-monorepo" > SYNC_INFO.md
echo "- Commit: ${COMMIT_HASH}" >> SYNC_INFO.md
echo "- Date: $(date)" >> SYNC_INFO.md
echo "- Monorepo Path: ${MONOREPO_PATH}" >> SYNC_INFO.md

echo "✅ Sync complete!"
echo "🔨 Run ./scripts/build.sh to build updated software"
EOF

# Create GitHub Actions workflow for automated sync
mkdir -p .github/workflows
cat > .github/workflows/sync-from-monorepo.yml << 'EOF'
name: Sync from Monorepo

on:
  schedule:
    # Sync daily at 2 AM UTC
    - cron: '0 2 * * *'
  workflow_dispatch:
    inputs:
      monorepo_ref:
        description: 'Monorepo branch/tag to sync from'
        required: false
        default: 'main'

jobs:
  sync:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout supernet-node
        uses: actions/checkout@v4
        with:
          token: ${{ secrets.GITHUB_TOKEN }}

      - name: Checkout monorepo
        uses: actions/checkout@v4
        with:
          repository: supernet/supernet-monorepo
          ref: ${{ github.event.inputs.monorepo_ref || 'main' }}
          token: ${{ secrets.MONOREPO_ACCESS_TOKEN }}
          path: monorepo

      - name: Sync components
        run: |
          # Sync core components
          rsync -av --delete monorepo/core/avalanchego/ avalanchego/
          rsync -av --delete monorepo/core/subnet-evm/ subnet-evm/
          rsync -av --delete monorepo/core/precompiles/ precompiles/

          # Sync configurations
          mkdir -p configs/genesis configs/environments
          rsync -av monorepo/genesis/ configs/genesis/
          rsync -av monorepo/config/environments/ configs/environments/

      - name: Update sync info
        run: |
          COMMIT_HASH=$(cd monorepo && git rev-parse HEAD)
          echo "# Synced from supernet-monorepo" > SYNC_INFO.md
          echo "- Commit: ${COMMIT_HASH}" >> SYNC_INFO.md
          echo "- Date: $(date)" >> SYNC_INFO.md
          echo "- Workflow: ${{ github.run_id }}" >> SYNC_INFO.md

      - name: Create Pull Request
        uses: peter-evans/create-pull-request@v5
        with:
          token: ${{ secrets.GITHUB_TOKEN }}
          commit-message: 'sync: Update from monorepo'
          title: 'Sync from supernet-monorepo'
          body: |
            Automated sync from supernet-monorepo

            **Changes:**
            - Updated node software components
            - Synced configurations
            - Updated build scripts

            **Source Commit:** ${{ github.event.inputs.monorepo_ref || 'main' }}
          branch: sync/automated-update
          delete-branch: true
EOF

# Make scripts executable
chmod +x scripts/*.sh

echo "✅ Supernet Node repository structure created!"
echo "📁 Location: /tmp/${SUPERNET_NODE_REPO}"
echo ""
echo "📋 Next steps:"
echo "1. Review the generated structure"
echo "2. Initialize as Git repository"
echo "3. Set up automated sync from monorepo"
echo "4. Configure CI/CD pipelines"
echo ""
echo "🔧 To complete setup:"
echo "  cd /tmp/${SUPERNET_NODE_REPO}"
echo "  git add ."
echo "  git commit -m 'Initial repository setup'"
echo "  git remote add origin <your-repo-url>"
echo "  git push -u origin main"

cd "${MONOREPO_PATH}"
