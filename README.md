# SuperNet — Portable Context Infrastructure

SuperNet is an Avalanche L1 blockchain designed for portable context management, enabling developers to create, store, and query encrypted user/agent memory across applications.

## 🚀 Quick Start (5 Minutes)

Get SuperNet running locally with a single command:

```bash
# Clone and start the complete stack
git clone https://github.com/ethanj/supernet-monorepo.git
cd supernet-monorepo
./scripts/start_demo.sh

# That's it! 🎉 Your SuperNet is now running
```

**What you get:**
- ✅ 5-validator LocalNet with KV precompile
- ✅ Faucet service for test AVAX
- ✅ Blockscout block explorer
- ✅ Prometheus + Grafana monitoring
- ✅ REST + GraphQL APIs

## 📋 Prerequisites

### System Requirements

| Component | Version | Purpose |
|-----------|---------|---------|
| **Docker** | 20.10+ | Container orchestration |
| **Docker Compose** | 2.0+ | Multi-service deployment |
| **Go** | 1.23+ | Core blockchain development |
| **Node.js** | 20+ | Tooling and frontend |
| **pnpm** | 8+ | Package management |

### Operating System Support

- ✅ **macOS** (Intel & Apple Silicon)
- ✅ **Linux** (Ubuntu 20.04+, CentOS 8+)
- ✅ **Windows** (WSL2 required)

### Installation

#### macOS (Homebrew)
```bash
# Install prerequisites
brew install docker docker-compose go node pnpm

# Start Docker Desktop
open -a Docker
```

#### Ubuntu/Debian
```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Install Go
wget https://go.dev/dl/go1.23.0.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.23.0.linux-amd64.tar.gz
echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc

# Install Node.js & pnpm
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs
npm install -g pnpm
```

## 🏗️ Development Setup

### Option 1: Automated Setup (Recommended)

```bash
# Clone repository
git clone https://github.com/ethanj/supernet-monorepo.git
cd supernet-monorepo

# One-command setup
./scripts/start_demo.sh

# Verify everything is working
./scripts/validate_setup.sh
```

### Option 2: Manual Setup

```bash
# 1. Build core components
cd core && ./scripts/build_local.sh

# 2. Start LocalNet
./scripts/localnet.sh start

# 3. Start tooling stack
docker-compose -f ops/compose/tooling.yaml up -d

# 4. Verify services
curl http://localhost:9650/ext/health
```

## 🌐 Service Access

Once running, access these services:

| Service | URL | Purpose |
|---------|-----|---------|
| **LocalNet RPC** | `http://localhost:9650/ext/bc/C/rpc` | Blockchain JSON-RPC |
| **Faucet** | `http://localhost:3000` | Test AVAX distribution |
| **Block Explorer** | `http://localhost:4000` | Blockscout interface |
| **Grafana** | `http://localhost:3001` | Monitoring dashboards |
| **Prometheus** | `http://localhost:9090` | Metrics collection |
| **KV Precompile** | `0x0300000000000000000000000000000000000001` | On-chain key-value store |

### Default Credentials

- **Grafana**: `admin` / `supernet`

## 🔧 LocalNet Management

### Basic Commands

```bash
# Start LocalNet
./scripts/localnet.sh start

# Check network health
./scripts/localnet.sh health

# View logs
./scripts/localnet.sh logs

# Stop LocalNet
./scripts/localnet.sh stop

# Clean up (removes all data)
./scripts/localnet.sh clean
```

### Advanced Management

```bash
# Start with custom configuration
./scripts/localnet.sh start --validators 3 --chain-id 12345

# Monitor performance
./scripts/localnet.sh monitor

# Export logs for debugging
./scripts/localnet.sh export-logs

# Reset to clean state
./scripts/localnet.sh reset
```

## 💧 Using the Faucet

### Web Interface

1. Open http://localhost:3000
2. Enter your wallet address
3. Click "Request AVAX"
4. Receive 10 AVAX for testing

### API Usage

```bash
# Request test AVAX
curl -X POST http://localhost:3000/api/drip \
  -H "Content-Type: application/json" \
  -d '{"address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6"}'

# Check faucet status
curl http://localhost:3000/api/status
```

## 🔍 Using the Block Explorer

### Web Interface

1. Open http://localhost:4000
2. Browse recent blocks and transactions
3. Search by address, transaction hash, or block number
4. View KV precompile contract interactions

### Key Features

- **Real-time Updates**: Live transaction feed
- **KV Operations**: View precompile interactions
- **Custom Branding**: SuperNet themed interface
- **Advanced Search**: Filter by address, contract, etc.

## 🗄️ KV Precompile Usage

The KV precompile provides on-chain key-value storage at address `0x0300000000000000000000000000000000000001`.

### Interface

```solidity
interface IKVStore {
    function set(bytes32 key, bytes calldata value) external returns (bool);
    function get(bytes32 key) external view returns (bytes memory);
    function exists(bytes32 key) external view returns (bool);
    function delete(bytes32 key) external returns (bool);
    function keys() external view returns (bytes32[] memory);
}
```

### Example Usage

```javascript
// Using ethers.js
const kvstore = new ethers.Contract(
    "0x0300000000000000000000000000000000000001",
    kvstoreABI,
    signer
);

// Store data
await kvstore.set(
    ethers.utils.formatBytes32String("mykey"),
    ethers.utils.toUtf8Bytes("Hello, SuperNet!")
);

// Retrieve data
const value = await kvstore.get(ethers.utils.formatBytes32String("mykey"));
console.log(ethers.utils.toUtf8String(value));
```

## 📊 Monitoring & Observability

### Grafana Dashboards

Access http://localhost:3001 with credentials `admin`/`supernet`:

- **Network Overview**: Validator status, block production
- **Performance Metrics**: TPS, latency, gas usage
- **KV Precompile**: Operation counts, gas consumption
- **System Health**: CPU, memory, disk usage

### Prometheus Metrics

Query metrics at http://localhost:9090:

```promql
# Transaction throughput
rate(avalanche_C_tx_processing_time_count[5m])

# KV precompile operations
rate(kvstore_operations_total[5m])

# Block production rate
rate(avalanche_C_blks_accepted_count[5m])
```

## 🏗️ Repository Structure

```
supernet-monorepo/
├── core/                    # Core blockchain components
│   ├── avalanchego/         # Forked AvalancheGo
│   ├── subnet-evm/          # Forked Subnet-EVM with KV precompile
│   └── scripts/             # Build and deployment scripts
├── tooling/                 # Developer tools
│   ├── faucet/              # Test token faucet
│   ├── explorer/            # Blockscout configuration
│   └── scripts/             # Utility scripts
├── ops/                     # Operations and infrastructure
│   ├── compose/             # Docker Compose configurations
│   ├── monitoring/          # Grafana dashboards & Prometheus config
│   └── terraform/           # Infrastructure as code
├── docs/                    # Documentation
│   ├── dev/                 # Developer documentation
│   ├── specs/               # Technical specifications
│   └── quick-start/         # Getting started guides
└── scripts/                 # Top-level automation scripts
```

## 🧪 Testing

### Unit Tests

```bash
# Test core components
cd core && go test -v ./...

# Test precompile functionality
cd core/subnet-evm/precompile/contracts/kvstore && go test -v

# Test tooling
cd tooling && pnpm test
```

### Integration Tests

```bash
# Full integration test suite
./scripts/test_integration.sh

# Performance benchmarks
./scripts/benchmark.sh

# End-to-end validation
./scripts/validate_e2e.sh
```

## 🚀 Development Workflows

### Making Changes

1. **Create feature branch**: `git checkout -b feature/my-feature`
2. **Make changes**: Edit code, add tests
3. **Test locally**: `./scripts/test_local.sh`
4. **Commit changes**: `git commit -m "feat: add new feature"`
5. **Push and create PR**: `git push origin feature/my-feature`

### Development Tracks

- **T-1**: Core Chain + Precompile Development
- **T-2**: Developer Tooling (Faucet, Explorer)
- **T-3**: DevOps + Observability (Monitoring, Infrastructure)

## 🔧 Troubleshooting

### Common Issues

#### Docker Issues
```bash
# Reset Docker state
docker system prune -a
docker-compose down -v

# Restart Docker Desktop (macOS)
killall Docker && open -a Docker
```

#### Port Conflicts
```bash
# Check what's using ports
lsof -i :9650  # LocalNet RPC
lsof -i :3000  # Faucet
lsof -i :4000  # Explorer

# Kill conflicting processes
sudo kill -9 $(lsof -t -i:9650)
```

#### Build Failures
```bash
# Clean build cache
cd core && make clean
go clean -cache -modcache

# Rebuild from scratch
./scripts/build_clean.sh
```

### Getting Help

- **Documentation**: Complete guides in `docs/`
- **GitHub Issues**: Report bugs and request features
- **Logs**: Check `./scripts/localnet.sh logs` for debugging

## 📚 Additional Resources

### API Documentation
- **KV Precompile API**: `docs/specs/kv-precompile-design.md`
- **Faucet API**: `tooling/faucet/README.md`
- **RPC Methods**: Standard Ethereum JSON-RPC + Avalanche extensions

### Operational Guides
- **Production Deployment**: `docs/ops/production.md`
- **Monitoring Setup**: `docs/ops/monitoring.md`
- **Performance Tuning**: `docs/ops/performance.md`

### Development Resources
- **Contributing Guide**: `CONTRIBUTING.md`
- **Code Style**: `docs/dev/code-style.md`
- **Architecture**: `docs/dev/architecture.md`

## 📄 License

Apache-2.0 - see [LICENSE](LICENSE) for details.

---

**🎉 Congratulations!** You now have a fully functional SuperNet environment. Start building with the KV precompile and explore the possibilities of on-chain context management!
