# SuperNet Phase 1 Demo Guide

This guide provides comprehensive instructions for demonstrating SuperNet Phase 1 functionality.

## 🎯 Demo Objectives

The SuperNet Phase 1 demo showcases:

1. **LocalNet Deployment**: 5-validator network with KV precompile
2. **Faucet Integration**: Test AVAX distribution service
3. **Block Explorer**: Custom Blockscout with SuperNet branding
4. **KV Precompile**: Key-value storage operations
5. **Performance Monitoring**: Real-time metrics and alerting

## 🚀 Quick Start

### Prerequisites

- Docker and Docker Compose installed
- Python 3.7+ for benchmarking
- curl and jq for API testing
- 8GB+ RAM and 4+ CPU cores recommended

### One-Command Demo

```bash
# Start the complete demo stack
./scripts/start_demo.sh

# Run interactive demo
./demos/interactive_demo.sh

# Stop demo stack
./scripts/stop_demo.sh
```

## 📋 Detailed Demo Flow

### 1. Environment Setup (5 minutes)

```bash
# Clone repository
git clone https://github.com/supernet-org/supernet-monorepo.git
cd supernet-monorepo

# Start LocalNet with all services
./scripts/start_demo.sh
```

**Expected Output:**
- 5 validators starting on ports 9650, 9652, 9654, 9656, 9658
- Faucet service on port 3000
- Blockscout explorer on port 4000
- Prometheus monitoring on port 9090
- Grafana dashboards on port 3001

### 2. Faucet Demonstration (3 minutes)

```bash
# Request test AVAX
curl -X POST http://localhost:3000/api/drip \
  -H 'Content-Type: application/json' \
  -d '{"address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"}'
```

**Expected Response:**
```json
{
  "success": true,
  "txHash": "0x...",
  "amount": "1000000000000000000",
  "message": "Successfully sent 1 AVAX to 0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"
}
```

### 3. KV Precompile Operations (5 minutes)

```bash
# Check if key exists
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_call",
    "params": [{
      "to": "0x0300000000000000000000000000000000000000",
      "data": "0x9013e617000000000000000000000000000000000000000000000000000000000000001234567890abcdef"
    }, "latest"],
    "id": 1
  }'
```

**Key Operations Available:**
- `set(bytes32 key, bytes value)` - Store key-value pair
- `get(bytes32 key)` - Retrieve value by key
- `delete(bytes32 key)` - Remove key-value pair
- `exists(bytes32 key)` - Check if key exists
- `keys()` - List all keys

### 4. Block Explorer Tour (5 minutes)

Navigate to http://localhost:4000 and demonstrate:

1. **Homepage**: Recent blocks and transactions
2. **KV Contract**: Navigate to `0x0300000000000000000000000000000000000000`
3. **Transactions**: Show KV precompile interactions
4. **Custom Branding**: SuperNet logo and color scheme
5. **Real-time Updates**: Live transaction feed

### 5. Performance Monitoring (5 minutes)

#### Prometheus Metrics (http://localhost:9090)

Key queries to demonstrate:
```promql
# Current TPS
rate(precompile_kvstore_total_operations[1m]) * 60

# Operation breakdown
rate(precompile_kvstore_set_count[5m])
rate(precompile_kvstore_get_count[5m])
rate(precompile_kvstore_delete_count[5m])

# Latency percentiles
histogram_quantile(0.95, rate(precompile_kvstore_execution_time_bucket[5m]))
```

#### Grafana Dashboards (http://localhost:3001)

Login: `admin` / `supernet`

Demonstrate:
- KV Precompile Performance Dashboard
- Network Health Overview
- Validator Status Monitoring
- Alert Status and History

### 6. Performance Benchmarking (10 minutes)

```bash
# Run performance benchmark
./bench/kv_benchmark/run_benchmark.sh load

# Expected results
# Target: ≥250 TPS for 2 minutes
# Latency: P95 < 1000ms
# Success Rate: ≥95%
```

## 🎬 Demo Scripts

### Interactive Demo
```bash
./demos/interactive_demo.sh
```
Guided step-by-step demonstration with user interaction.

### Automated Demo
```bash
./scripts/record_demo.sh
```
Creates asciinema recording for sharing.

### Performance Demo
```bash
./scripts/validate_performance.sh full
```
Comprehensive performance validation with reporting.

## 📊 Key Metrics to Highlight

### Performance Metrics
- **TPS**: Target ≥250, typically achieves 260-280
- **Latency**: P95 < 1000ms, typically 400-600ms
- **Success Rate**: Target ≥95%, typically >99%
- **Recovery Time**: <60 seconds after validator restart

### Network Metrics
- **Validators**: 5 active validators
- **Consensus**: Avalanche consensus with instant finality
- **Block Time**: ~2 seconds average
- **Network ID**: 99999 (LocalNet)

### Resource Usage
- **Memory**: ~2GB total for all services
- **CPU**: ~20% utilization under load
- **Storage**: <1GB for blockchain data
- **Network**: <100MB/hour bandwidth

## 🎯 Demo Talking Points

### Value Propositions
1. **Developer Experience**: One-command deployment
2. **Performance**: Enterprise-grade TPS and latency
3. **Monitoring**: Production-ready observability
4. **Reliability**: Chaos-tested resilience
5. **Integration**: Standard Ethereum tooling compatibility

### Technical Highlights
1. **Custom Precompile**: Native key-value storage
2. **Multi-Validator**: Distributed consensus
3. **Real-time Monitoring**: Prometheus + Grafana
4. **Custom Explorer**: Branded Blockscout
5. **Automated Testing**: Comprehensive benchmark suite

## 🔧 Troubleshooting

### Common Issues

**Services not starting:**
```bash
# Check port availability
lsof -i :3000 -i :4000 -i :9090 -i :9650

# Restart services
./scripts/stop_demo.sh
./scripts/start_demo.sh
```

**Performance issues:**
```bash
# Check system resources
docker stats

# Restart with more resources
docker-compose -f compose/localnet.yaml down
docker-compose -f compose/localnet.yaml up -d
```

**Network connectivity:**
```bash
# Check validator health
for port in 9650 9652 9654 9656 9658; do
  curl -f "http://localhost:$port/ext/health"
done
```

### Support Resources
- [LocalNet Setup Guide](../dev/localnet/README.md)
- [Faucet API Documentation](../dev/faucet/API.md)
- [Performance Benchmarking](../../bench/kv_benchmark/README.md)
- [Monitoring Setup](../dev/monitoring/README.md)

## 📝 Demo Checklist

### Pre-Demo (10 minutes)
- [ ] System requirements verified
- [ ] Repository cloned and updated
- [ ] Docker services available
- [ ] Network ports available (3000, 4000, 9090, 9650-9658)

### Demo Execution (30 minutes)
- [ ] LocalNet started successfully
- [ ] All 5 validators healthy
- [ ] Faucet drip demonstrated
- [ ] KV precompile operations shown
- [ ] Block explorer toured
- [ ] Monitoring dashboards displayed
- [ ] Performance benchmark executed

### Post-Demo (5 minutes)
- [ ] Services stopped cleanly
- [ ] Demo artifacts saved
- [ ] Questions addressed
- [ ] Next steps discussed

## 🎥 Recording Guidelines

### For Asciinema Recordings
```bash
# Start recording
asciinema rec demos/supernet-demo.cast --title "SuperNet Phase 1 Demo"

# Run demo commands
./demos/interactive_demo.sh

# Stop recording (Ctrl+C)
```

### For Video Recordings
1. **Resolution**: 1920x1080 minimum
2. **Frame Rate**: 30fps
3. **Audio**: Clear narration with demo script
4. **Duration**: 15-20 minutes maximum
5. **Format**: MP4 for compatibility

### Content Guidelines
1. **Introduction**: 30 seconds overview
2. **Setup**: 2 minutes LocalNet startup
3. **Faucet**: 3 minutes demonstration
4. **KV Operations**: 5 minutes precompile usage
5. **Explorer**: 3 minutes Blockscout tour
6. **Monitoring**: 3 minutes metrics review
7. **Conclusion**: 1 minute summary

## 🚀 Advanced Demos

### Chaos Engineering Demo
```bash
# Start chaos testing
./scripts/chaos_test.sh test 1800

# Demonstrate system resilience
# - Network latency injection
# - Validator failures
# - Performance monitoring
# - Automatic recovery
```

### CI/CD Pipeline Demo
```bash
# Trigger deployment
git push origin main

# Show GitHub Actions
# - Image building
# - Automated testing
# - Deployment pipeline
# - Health validation
```

### Multi-Environment Demo
```bash
# Development
./scripts/start_demo.sh

# Staging (with chaos)
docker-compose -f compose/chaos.yaml up -d

# Production monitoring
./scripts/setup_alerting.sh start
```

---

**SuperNet Phase 1 Demo Guide** - Comprehensive demonstration of decentralized key-value storage with enterprise-grade performance and monitoring.
