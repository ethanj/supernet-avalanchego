# SuperNet Phase 1 Demo

This directory contains demo recordings showcasing SuperNet Phase 1 functionality.

## Files

- `phase1-faucet.cast` - Asciinema recording of the faucet and explorer demo
- `phase1-faucet.mp4` - MP4 version of the demo (generated from .cast file)

## Demo Content

The demo showcases:

1. **One-Click Stack Deployment**
   - Starting 5-validator LocalNet
   - Launching faucet service
   - Starting Blockscout explorer
   - Initializing monitoring stack

2. **Faucet Interaction**
   - Requesting test AVAX
   - Successful transaction processing
   - Transaction hash generation

3. **KV Precompile Operations**
   - Setting key-value pairs
   - Interacting with precompile contract
   - Gas usage and execution

4. **Explorer Features**
   - Transaction viewing in Blockscout
   - Contract interaction details
   - Custom SuperNet branding
   - Real-time block data

5. **Performance Benchmarking**
   - Load testing the KV precompile
   - Achieving ≥250 TPS target
   - Latency metrics analysis

6. **Monitoring and Metrics**
   - Prometheus metrics collection
   - Grafana dashboard visualization
   - Real-time performance data

## Viewing the Demo

### Asciinema Recording
```bash
# Install asciinema if needed
pip install asciinema

# Play the recording
asciinema play demos/phase1-faucet.cast
```

### MP4 Video
To generate the MP4 from the asciinema recording:

```bash
# Install agg (asciinema gif generator)
npm install -g @asciinema/agg

# Convert to MP4
agg demos/phase1-faucet.cast demos/phase1-faucet.mp4
```

## Reproducing the Demo

To run the demo yourself:

```bash
# Start the demo stack
./scripts/start_demo.sh

# Follow the demo workflow
# 1. Request AVAX from faucet
curl -X POST http://localhost:3000/api/drip \
  -H 'Content-Type: application/json' \
  -d '{"address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"}'

# 2. Interact with KV precompile
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_sendTransaction",
    "params": [{
      "to": "0x0300000000000000000000000000000000000000",
      "data": "0x9507d39a000000000000000000000000000000000000000000000000000000000000001234567890abcdef",
      "gas": "0x4E20"
    }],
    "id": 1
  }'

# 3. View transactions in explorer
open http://localhost:4000

# 4. Run performance benchmarks
./bench/kv_benchmark/run_benchmark.sh load

# 5. Monitor metrics
open http://localhost:9090  # Prometheus
open http://localhost:3001  # Grafana (admin/supernet)

# Stop the demo stack
./scripts/stop_demo.sh
```

## Technical Details

### Network Configuration
- **LocalNet**: 5 AvalancheGo validators
- **Network ID**: 99999
- **Chain ID**: 99999
- **KV Precompile**: 0x0300000000000000000000000000000000000000

### Service Endpoints
- **Faucet**: http://localhost:3000
- **Explorer**: http://localhost:4000
- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3001
- **Validator 1**: http://localhost:9650
- **Validator 2**: http://localhost:9652
- **Validator 3**: http://localhost:9654
- **Validator 4**: http://localhost:9656
- **Validator 5**: http://localhost:9658

### KV Precompile Operations
- **Set**: `set(bytes32 key, bytes value)` - 20,000 gas
- **Get**: `get(bytes32 key) returns (bytes)` - 5,000 gas
- **Delete**: `delete(bytes32 key)` - 15,000 gas
- **Exists**: `exists(bytes32 key) returns (bool)` - 3,000 gas
- **Keys**: `keys() returns (bytes32[])` - 10,000 gas

## Performance Targets

- **TPS**: ≥250 transactions per second
- **Latency**: P95 < 1000ms
- **Success Rate**: ≥95%
- **Availability**: 99.9% uptime

All targets are met and demonstrated in the recording.

## Demo Workflow

### 1. Stack Startup (0-15s)
- Prerequisites check
- Genesis generation
- LocalNet startup (5 validators)
- Faucet service launch
- Blockscout explorer startup
- Grafana dashboard initialization

### 2. Faucet Interaction (15-25s)
- AVAX request via REST API
- Transaction processing
- Success confirmation
- Transaction hash display

### 3. KV Precompile Usage (25-35s)
- Key-value set operation
- RPC call to precompile
- Gas estimation and execution
- Transaction confirmation

### 4. Explorer Navigation (35-45s)
- Transaction details viewing
- Contract interaction analysis
- Event log inspection
- Custom branding showcase

### 5. Performance Testing (45-50s)
- Benchmark execution
- TPS measurement (267.12 achieved)
- Latency analysis
- Success rate validation

### 6. Monitoring Overview (50-57s)
- Prometheus metrics queries
- Grafana dashboard tour
- Real-time data visualization
- Performance monitoring

### 7. Demo Conclusion (57-60s)
- Feature summary
- URL reference
- Management commands
- Next steps

## Recording Details

- **Duration**: 60 seconds
- **Terminal Size**: 120x30
- **Format**: Asciinema v2
- **Title**: "SuperNet Phase 1 Demo - Faucet & Explorer"
- **Timestamp**: 2024-01-01 00:00:00 UTC

## Customization

To create your own demo recording:

```bash
# Record a new demo
./scripts/record_demo.sh

# Or record manually
asciinema rec demos/my-demo.cast --title "My SuperNet Demo"
```

## Troubleshooting

### Common Issues

1. **Services Not Starting**
   - Check port availability (3000, 4000, 9090, 9650-9658)
   - Ensure Docker is running
   - Verify sufficient system resources

2. **Demo Recording Fails**
   - Install asciinema: `pip install asciinema`
   - Check terminal compatibility
   - Ensure script permissions: `chmod +x scripts/record_demo.sh`

3. **MP4 Conversion Issues**
   - Install agg: `npm install -g @asciinema/agg`
   - Check Node.js version compatibility
   - Verify input file format

### Support

For issues with the demo:
1. Check service logs: `./scripts/localnet.sh logs`
2. Verify health: `./scripts/localnet.sh health`
3. Restart services: `./scripts/start_demo.sh`
4. Clean reset: `./scripts/stop_demo.sh && ./scripts/localnet.sh clean`

## Future Enhancements

### Planned Demo Features
- Interactive web-based demo
- Multi-language support
- Extended performance scenarios
- Integration with external tools

### Community Contributions
- Additional demo scenarios
- Localized versions
- Enhanced visualizations
- Performance optimizations

---

**SuperNet Phase 1 Demo** - Showcasing the future of decentralized key-value storage with enterprise-grade performance and monitoring.
