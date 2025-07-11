# SuperNet Quick Start Guide

**Get up and running with SuperNet in under 5 minutes!**

This guide provides step-by-step instructions to deploy and interact with SuperNet's KV precompile system using Docker Compose.

## 🚀 One-Command Quick Start

```bash
# Clone the repository
git clone https://github.com/supernet-org/supernet-monorepo.git
cd supernet-monorepo

# Start the complete SuperNet stack
./scripts/start_demo.sh

# That's it! 🎉
```

**What this gives you:**
- 5-validator LocalNet with KV precompile
- Faucet service for test AVAX
- Blockscout block explorer
- Prometheus + Grafana monitoring
- REST + GraphQL APIs

## 📋 Prerequisites

- **Docker**: Version 20.10+ with Docker Compose
- **System Requirements**: 8GB RAM, 4+ CPU cores, 50GB storage
- **Network**: Ports 3000-4001, 8080, 9090, 9093, 9650-9658 available

### Quick Prerequisites Check

```bash
# Check Docker
docker --version
docker-compose --version

# Check available ports
lsof -i :3000 -i :4000 -i :8080 -i :9090 -i :9650

# Check system resources
free -h  # Should show 8GB+ available
df -h    # Should show 50GB+ available
```

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    SuperNet Stack                          │
├─────────────────────────────────────────────────────────────┤
│  🌐 Frontend Services                                      │
│  ├─ Faucet (port 3000) - Test AVAX distribution           │
│  ├─ Explorer (port 4000) - Blockscout block explorer      │
│  ├─ GraphQL API (port 8080) - Hasura GraphQL gateway      │
│  └─ Monitoring (port 3001) - Grafana dashboards           │
├─────────────────────────────────────────────────────────────┤
│  ⛓️  Blockchain Layer                                       │
│  ├─ LocalNet (ports 9650-9658) - 5 validators             │
│  ├─ KV Precompile (0x0300...0001) - Key-value storage     │
│  └─ RPC Endpoint (port 9650) - JSON-RPC interface         │
├─────────────────────────────────────────────────────────────┤
│  📊 Monitoring & Data                                      │
│  ├─ Prometheus (port 9090) - Metrics collection           │
│  ├─ PostgreSQL (port 5432) - Blockscout database          │
│  └─ Redis (port 6379) - Caching layer                     │
└─────────────────────────────────────────────────────────────┘
```

## 🎯 Step-by-Step Deployment

### Step 1: Clone and Setup

```bash
# Clone repository
git clone https://github.com/supernet-org/supernet-monorepo.git
cd supernet-monorepo

# Verify structure
ls -la
# Should see: compose/, scripts/, tooling/, core/, docs/
```

### Step 2: Start Core Services

```bash
# Start LocalNet (5 validators)
docker-compose -f compose/localnet.yaml up -d

# Wait for LocalNet to be ready (takes ~60 seconds)
./scripts/health_check.sh localnet

# Expected output:
# ✅ All 5 validators healthy
# ✅ KV precompile responding
# ✅ RPC endpoint accessible
```

### Step 3: Start Explorer and Faucet

```bash
# Start Blockscout explorer
docker-compose -f compose/blockscout.yaml up -d

# Start faucet service
docker-compose -f compose/faucet.yaml up -d

# Wait for services to be ready
./scripts/health_check.sh all

# Expected output:
# ✅ LocalNet: 5 validators healthy
# ✅ Faucet: Service responding
# ✅ Explorer: Blockscout accessible
# ✅ Database: PostgreSQL connected
```

### Step 4: Start Monitoring and APIs

```bash
# Start monitoring stack
docker-compose -f compose/prometheus.yaml up -d
docker-compose -f compose/grafana.yaml up -d

# Start GraphQL API gateway
docker-compose -f compose/hasura.yaml up -d

# Verify all services
./scripts/health_check.sh full

# Expected output:
# ✅ All services healthy and accessible
```

### Step 5: Verify Deployment

```bash
# Check all service URLs
curl http://localhost:9650/ext/health          # LocalNet health
curl http://localhost:3000/health              # Faucet health
curl http://localhost:4000                     # Explorer (HTML)
curl http://localhost:8080/healthz             # GraphQL API
curl http://localhost:9090/-/healthy           # Prometheus
```

## 🔧 Service Access URLs

| Service | URL | Purpose |
|---------|-----|---------|
| **LocalNet RPC** | `http://localhost:9650/ext/bc/C/rpc` | Blockchain JSON-RPC |
| **Faucet** | `http://localhost:3000` | Test AVAX distribution |
| **Block Explorer** | `http://localhost:4000` | Blockscout interface |
| **GraphQL API** | `http://localhost:8080/v1/graphql` | Hasura GraphQL |
| **REST API** | `http://localhost:8080/api/rest/` | REST endpoints |
| **Grafana** | `http://localhost:3001` | Monitoring dashboards |
| **Prometheus** | `http://localhost:9090` | Metrics collection |

### Default Credentials

- **Grafana**: `admin` / `supernet`
- **PostgreSQL**: `blockscout` / `blockscout_password`

## 💧 Using the Faucet

### Web Interface

1. Open http://localhost:3000
2. Enter your wallet address
3. Click "Request AVAX"
4. Receive 1 test AVAX

### API Examples

```bash
# Request 1 AVAX for an address
curl -X POST http://localhost:3000/api/drip \
  -H 'Content-Type: application/json' \
  -d '{"address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"}'

# Expected response:
{
  "success": true,
  "txHash": "0x...",
  "amount": "1000000000000000000",
  "message": "Successfully sent 1 AVAX"
}

# Check faucet status
curl http://localhost:3000/api/status

# Expected response:
{
  "status": "healthy",
  "balance": "1000000000000000000000",
  "network": "localnet",
  "chainId": 99999
}

# Get faucet transaction history
curl http://localhost:3000/api/history?limit=10

# Expected response:
{
  "transactions": [
    {
      "txHash": "0x...",
      "recipient": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b",
      "amount": "1000000000000000000",
      "timestamp": "2024-01-01T12:00:00Z"
    }
  ]
}
```

## 🔍 Using the Block Explorer

### Web Interface

1. Open http://localhost:4000
2. Browse recent blocks and transactions
3. Search by address, transaction hash, or block number
4. View KV precompile contract at `0x0300000000000000000000000000000000000001`

### Key Features

- **Real-time Updates**: Live transaction feed
- **KV Operations**: View precompile interactions
- **Custom Branding**: SuperNet themed interface
- **Advanced Search**: Filter by address, contract, etc.

## 📊 Using the GraphQL API

### GraphQL Endpoint

**URL**: `http://localhost:8080/v1/graphql`
**Console**: `http://localhost:8080/console`

### Example Queries

```graphql
# Get recent blocks
query GetRecentBlocks {
  blocks(limit: 5, order_by: {blockNumber: desc}) {
    blockHash
    blockNumber
    blockTimestamp
    transactions_count
  }
}

# Get KV operations
query GetKVOperations {
  logs(
    where: {
      contractAddress: {_eq: "\\x0300000000000000000000000000000000000001"}
    }
    limit: 10
    order_by: {blockNumber: desc}
  ) {
    txHash
    blockNumber
    topic0
    topic1
    data
  }
}

# Get address transactions
query GetAddressTransactions($address: bytea!) {
  transactions(
    where: {
      _or: [
        {fromAddress: {_eq: $address}}
        {toAddress: {_eq: $address}}
      ]
    }
    limit: 10
    order_by: {blockNumber: desc}
  ) {
    txHash
    fromAddress
    toAddress
    value
    gasUsed
  }
}
```

### REST API Examples

```bash
# Get recent blocks
curl http://localhost:8080/api/rest/blocks?limit=5

# Get specific block
curl http://localhost:8080/api/rest/blocks/100

# Get recent transactions
curl http://localhost:8080/api/rest/transactions?limit=10

# Get KV operations
curl http://localhost:8080/api/rest/kv/operations?limit=10

# Get KV statistics
curl http://localhost:8080/api/rest/kv/stats
```

## 🔧 Troubleshooting

### Common Issues

#### Services Won't Start

```bash
# Check port conflicts
lsof -i :3000 -i :4000 -i :9650

# Check Docker resources
docker system df
docker system prune  # If needed

# Restart services
./scripts/stop_demo.sh
./scripts/start_demo.sh
```

#### LocalNet Not Responding

```bash
# Check validator health
for port in 9650 9652 9654 9656 9658; do
  curl "http://localhost:$port/ext/health"
done

# Check logs
docker logs avalanchego-1 --tail 50

# Restart LocalNet
docker-compose -f compose/localnet.yaml restart
```

#### Faucet Errors

```bash
# Check faucet logs
docker logs supernet-faucet --tail 50

# Check faucet balance
curl http://localhost:3000/api/status

# Restart faucet
docker-compose -f compose/faucet.yaml restart
```

#### Explorer Not Loading

```bash
# Check database connection
docker logs supernet-blockscout-db --tail 50

# Check Blockscout logs
docker logs supernet-blockscout --tail 50

# Restart explorer stack
docker-compose -f compose/blockscout.yaml restart
```

### Getting Help

- **Documentation**: Complete guides in `docs/`
- **API Reference**: `docs/abi/kvstore.md`
- **GitHub Issues**: Report bugs and request features
- **Community**: Join our developer community

## 🚀 Next Steps

### For Developers

1. **Interact with KV Precompile**: See `docs/abi/kvstore.md`
2. **Build Applications**: Use the GraphQL API and SDKs
3. **Monitor Performance**: Use Grafana dashboards
4. **Run Tests**: Execute the benchmark suite

### For Operators

1. **Production Deployment**: See `docs/ops/production.md`
2. **Monitoring Setup**: Configure alerts and dashboards
3. **Backup Procedures**: Implement data backup strategies
4. **Scaling Guide**: Plan for increased load

## 📚 Additional Resources

### API Documentation
- **KV Precompile API**: `docs/abi/kvstore.md`
- **Faucet API**: `tooling/faucet/API.md`
- **GraphQL Schema**: Available at `http://localhost:8080/console`

### Operational Guides
- **Production Deployment**: `docs/ops/production.md`
- **Monitoring Setup**: `docs/ops/monitoring.md`
- **Backup Procedures**: `docs/ops/backup.md`
- **Performance Tuning**: `docs/ops/performance.md`

### Development Resources
- **SDK Examples**: `examples/`
- **Integration Tests**: `core/subnet-evm/contracts/test/`
- **Benchmark Suite**: `bench/kv_benchmark/`
- **Demo Scripts**: `demos/`

---

**🎉 Congratulations!** You now have a fully functional SuperNet environment with KV precompile, faucet, explorer, and monitoring stack.

**Need help?** Check our [troubleshooting guide](../troubleshooting/) or [open an issue](https://github.com/supernet-org/supernet-monorepo/issues).
