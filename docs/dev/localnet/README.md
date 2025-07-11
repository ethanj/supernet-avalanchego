# SuperNet LocalNet Documentation

This document provides comprehensive instructions for running the SuperNet LocalNet with KV precompile using both Docker Compose and Avalanche CLI.

## Overview

The SuperNet LocalNet consists of:
- **5 AvalancheGo validators** with KV precompile enabled
- **Prometheus monitoring** for metrics collection
- **Custom genesis configuration** with funded validator keys
- **KV precompile** at address `0x0300000000000000000000000000000000000000`

## Prerequisites

### Required Tools

1. **Docker & Docker Compose**
   ```bash
   # Install Docker Desktop or Docker Engine
   # Verify installation
   docker --version
   docker-compose --version
   ```

2. **Avalanche CLI** (Optional - for CLI-based management)
   ```bash
   # Install Avalanche CLI
   curl -sSfL https://raw.githubusercontent.com/ava-labs/avalanche-cli/main/scripts/install.sh | sh -s

   # Add to PATH
   export PATH=$PATH:$HOME/bin

   # Verify installation
   avalanche --version
   ```

3. **Python 3** (for genesis generation)
   ```bash
   python3 --version  # Should be 3.7+
   ```

## Quick Start

### Method 1: Docker Compose (Recommended)

1. **Generate Genesis Files**
   ```bash
   # From repository root
   python3 scripts/genesis_kv.py -o genesis
   ```

2. **Start LocalNet**
   ```bash
   ./scripts/localnet.sh start
   ```

3. **Verify Network**
   ```bash
   ./scripts/localnet.sh health
   ```

4. **Access Services**
   - Validator 1: http://localhost:9650
   - Validator 2: http://localhost:9652
   - Validator 3: http://localhost:9654
   - Validator 4: http://localhost:9656
   - Validator 5: http://localhost:9658
   - Prometheus: http://localhost:9090

### Method 2: Avalanche CLI

1. **Create Network Configuration**
   ```bash
   # Copy our configuration
   cp compose/avalanche-cli-config.json ~/.avalanche-cli/networks/supernet-localnet.json
   ```

2. **Start Network**
   ```bash
   avalanche network start --config supernet-localnet
   ```

3. **Check Status**
   ```bash
   avalanche network status
   ```

## Detailed Usage

### LocalNet Management Script

The `scripts/localnet.sh` script provides comprehensive LocalNet management:

```bash
# Start the LocalNet
./scripts/localnet.sh start

# Stop the LocalNet
./scripts/localnet.sh stop

# Restart the LocalNet
./scripts/localnet.sh restart

# Show service status
./scripts/localnet.sh status

# Show logs (all services)
./scripts/localnet.sh logs

# Show logs for specific service
./scripts/localnet.sh logs avalanchego-1

# Perform health check
./scripts/localnet.sh health

# Clean up (removes all data)
./scripts/localnet.sh clean

# Show help
./scripts/localnet.sh help
```

### Genesis Configuration

The genesis generator creates:

- **P-Chain Genesis** (`genesis/genesis.json`): Platform chain configuration with 5 validators
- **C-Chain Genesis** (`genesis/c_chain_genesis.json`): Contract chain with KV precompile
- **Validator Keys** (`genesis/validators.json`): 5 funded validator configurations
- **Network Config** (`genesis/network_config.json`): Network summary and parameters

#### Custom Genesis Generation

```bash
# Generate with custom network/chain IDs
python3 scripts/genesis_kv.py --network-id 12345 --chain-id 12345 -o custom_genesis

# Generate to specific directory
python3 scripts/genesis_kv.py -o /path/to/genesis
```

### KV Precompile Configuration

The KV precompile is configured with:

- **Address**: `0x0300000000000000000000000000000000000000`
- **Gas Schedule**:
  - `set`: 20,000 gas
  - `get`: 5,000 gas
  - `delete`: 15,000 gas
  - `exists`: 3,000 gas
  - `keys`: 10,000 gas

#### Testing KV Precompile

```bash
# Example using curl (after network is running)
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_call",
    "params": [{
      "to": "0x0300000000000000000000000000000000000000",
      "data": "0x..."
    }, "latest"],
    "id": 1
  }'
```

## Avalanche CLI Integration

### Network Commands

```bash
# Start network with compose configuration
avalanche network start --config compose

# Start network with custom configuration
avalanche network start --config supernet-localnet

# Stop network
avalanche network stop

# Show network status
avalanche network status

# Show network details
avalanche network describe

# Clean network data
avalanche network clean
```

### Subnet Management

```bash
# Create subnet with KV precompile
avalanche subnet create supernet-kv \
  --vm subnet-evm \
  --genesis genesis/c_chain_genesis.json

# Deploy subnet to local network
avalanche subnet deploy supernet-kv --local

# Show subnet details
avalanche subnet describe supernet-kv
```

## Monitoring and Observability

### Prometheus Metrics

Access Prometheus at http://localhost:9090

**Key Metrics to Monitor:**
- `avalanche_network_peers`: Number of connected peers
- `avalanche_chain_height`: Current chain height
- `avalanche_vm_gas_used`: Gas usage metrics
- `avalanche_precompile_calls`: KV precompile call counts

### Health Checks

```bash
# Check individual validator health
curl http://localhost:9650/ext/health

# Check all validators
for port in 9650 9652 9654 9656 9658; do
  echo "Validator on port $port:"
  curl -s http://localhost:$port/ext/health | jq .
done
```

### Log Analysis

```bash
# View all logs
./scripts/localnet.sh logs

# View specific validator logs
./scripts/localnet.sh logs avalanchego-1

# Follow logs in real-time
docker-compose -f compose/localnet.yaml logs -f avalanchego-1
```

## Troubleshooting

### Common Issues

1. **Port Conflicts**
   ```bash
   # Check if ports are in use
   lsof -i :9650

   # Kill conflicting processes
   sudo kill -9 $(lsof -t -i :9650)
   ```

2. **Genesis File Issues**
   ```bash
   # Regenerate genesis files
   rm -rf genesis
   python3 scripts/genesis_kv.py -o genesis
   ```

3. **Docker Issues**
   ```bash
   # Clean Docker state
   ./scripts/localnet.sh clean
   docker system prune -f
   ```

4. **Network Connectivity**
   ```bash
   # Check network status
   docker network ls
   docker network inspect compose_supernet-localnet
   ```

### Debug Mode

Enable debug logging:

```bash
# Edit compose/localnet.yaml
# Change: AVAGO_LOG_LEVEL=info
# To:     AVAGO_LOG_LEVEL=debug

# Restart network
./scripts/localnet.sh restart
```

## Advanced Configuration

### Custom Network Parameters

Edit `scripts/genesis_kv.py` to modify:
- Validator count
- Stake amounts
- Network/Chain IDs
- Gas schedules
- Staking duration

### Custom Docker Configuration

Edit `compose/localnet.yaml` to modify:
- Port mappings
- Resource limits
- Environment variables
- Volume mounts

### Integration with CI/CD

```bash
# Start network in CI
./scripts/localnet.sh start

# Wait for network to be ready
timeout 300 bash -c 'until ./scripts/localnet.sh health; do sleep 5; done'

# Run tests
npm test

# Clean up
./scripts/localnet.sh clean
```

## Next Steps

1. **Load Testing**: Use the load test harness (see `bench/kv_benchmark`)
2. **Integration Testing**: Run end-to-end tests against the LocalNet
3. **Performance Monitoring**: Set up Grafana dashboards
4. **Production Deployment**: Adapt configuration for production use

## Support

For issues and questions:
1. Check the troubleshooting section above
2. Review logs using `./scripts/localnet.sh logs`
3. Consult the Avalanche documentation
4. Open an issue in the repository
