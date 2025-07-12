# SuperNet Dynamic LocalNet System

## Overview

The SuperNet Dynamic LocalNet system provides a scalable, configuration-driven approach to managing local Avalanche validator networks. Instead of hardcoded docker-compose files, this system uses a single source of truth configuration file to dynamically generate and manage networks of any size.

## Key Features

- **Single Source of Truth**: All configuration centralized in `config/localnet-config.yaml`
- **Dynamic Scaling**: Easily change the number of validators by updating one configuration value
- **Automatic Discovery**: Dynamic discovery of node IDs and IP addresses from running containers
- **Bootstrap Management**: Automatic generation of bootstrap peer lists for new validators
- **Simple CLI**: Easy-to-use command line interface for all operations

## Architecture

```
config/localnet-config.yaml    # Single source of truth
         ↓
scripts/generate_compose.py    # Generates docker-compose file
         ↓
compose/localnet.yaml          # Generated compose file (auto-generated)
         ↓
scripts/node_discovery.py      # Discovers running validators
         ↓
scripts/manage_localnet.py     # Unified management interface
         ↓
localnet                       # Simple CLI wrapper
```

## Quick Start

### 1. Install Dependencies

```bash
# Install uv (if not already installed)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Sync project dependencies
uv sync
```

### 2. Basic Usage

```bash
# Start a 5-validator network (default)
./localnet start

# Check status
./localnet status

# Stop the network
./localnet stop
```

### 3. Scaling Examples

```bash
# Scale to 3 validators
./localnet scale 3

# Scale to 10 validators
./localnet scale 10

# Start with a specific number of validators
# (edit config/localnet-config.yaml first)
./localnet start
```

## Configuration

### Primary Configuration File: `config/localnet-config.yaml`

```yaml
network:
  name: "supernet-localnet"
  id: "local"
  subnet: "172.20.0.0/16"

validators:
  count: 5  # Change this to scale validators
  base_config:
    image: "avaplatform/avalanchego:v1.13.2"
    # ... other validator settings

ports:
  start_http: 9650    # First validator HTTP port
  start_staking: 9651 # First validator staking port
  # Additional validators get ports incremented by 2

bootstrap:
  max_bootstrap_peers: 4  # Max bootstrap peers per validator
  discovery_timeout: 60   # Seconds to wait for discovery
```

### Port Allocation

Validators are assigned ports automatically:
- Validator 1: HTTP 9650, Staking 9651
- Validator 2: HTTP 9652, Staking 9653
- Validator 3: HTTP 9654, Staking 9655
- ... and so on

## Commands

### Core Operations

```bash
# Generate docker-compose file only
./localnet generate

# Start the network
./localnet start [--no-wait]

# Stop the network
./localnet stop

# Restart the network
./localnet restart

# Show network status
./localnet status
```

### Scaling Operations

```bash
# Scale to N validators
./localnet scale <N>

# Examples:
./localnet scale 3    # Scale to 3 validators
./localnet scale 10   # Scale to 10 validators
```

### Monitoring and Discovery

```bash
# Discover running validators
./localnet discover

# Show logs
./localnet logs [service] [-f]

# Examples:
./localnet logs                    # All logs
./localnet logs avalanchego-1      # Specific validator
./localnet logs -f                 # Follow logs
./localnet logs avalanchego-1 -f   # Follow specific validator
```

### Cleanup

```bash
# Clean up (remove containers and generated files)
./localnet cleanup

# Also remove volumes (WARNING: deletes all data)
./localnet cleanup --volumes
```

## Node Discovery

The system automatically discovers running validators and their network information:

```bash
# Manual discovery
./localnet discover

# Output example:
SuperNet LocalNet Node Discovery Summary
============================================================
Network: supernet-localnet
Validators discovered: 5/5

Validator 1:
  Container: supernet-validator-1
  Node ID: NodeID-A6aLNVp2Gtx5DXguouiwCpsTR6WkG4xX6
  IP: 172.20.0.3
  Staking Port: 172.20.0.3:9651
  HTTP API: http://localhost:9650

Validator 2:
  Container: supernet-validator-2
  Node ID: NodeID-B7bMN3Wq3Hty6EYhvpjwDqtUR7XkH5yY7
  IP: 172.20.0.4
  Staking Port: 172.20.0.4:9651
  HTTP API: http://localhost:9652
```

## Bootstrap Management

The system automatically manages bootstrap configurations:

1. **Validator 1**: Genesis validator (no bootstrap needed)
2. **Validator 2**: Bootstraps from Validator 1
3. **Validator 3**: Bootstraps from Validators 1-2
4. **Validator N**: Bootstraps from up to `max_bootstrap_peers` previous validators

This ensures proper network formation and connectivity.

## Advanced Usage

### Using Different Configurations

```bash
# Use a custom config file
./localnet --config /path/to/custom-config.yaml start

# Use environment-specific configs
./localnet --config config/environments/development.conf start
```

### Programmatic Access

The Python modules can be used directly:

```python
from scripts.node_discovery import NodeDiscovery
from scripts.manage_localnet import LocalNetManager

# Discover nodes
discovery = NodeDiscovery()
nodes = discovery.discover_all_nodes()

# Manage network
manager = LocalNetManager()
manager.start_network()
```

### Custom Prometheus Configuration

The system generates Prometheus configuration automatically. To customize:

1. Edit the Prometheus settings in `config/localnet-config.yaml`
2. Regenerate: `./localnet generate`

## Migration from Static Compose

If you're migrating from the old static `compose/localnet.yaml`:

1. **Backup** your current setup if needed
2. **Clean up** the old network: `docker-compose -f compose/localnet.yaml down`
3. **Start** with the new system: `./localnet start`

The new system will automatically discover the optimal configuration based on your current setup.

## Troubleshooting

### Common Issues

**Problem**: `./localnet` command not found
**Solution**: Make sure you're in the project root directory and the script is executable:
```bash
chmod +x localnet
```

**Problem**: Python dependencies missing
**Solution**: Install uv and sync dependencies:
```bash
# Install uv if not already installed
curl -LsSf https://astral.sh/uv/install.sh | sh

# Sync dependencies
uv sync
```

**Problem**: Validators not connecting
**Solution**: Check node discovery and bootstrap configuration:
```bash
./localnet discover
./localnet logs avalanchego-2  # Check bootstrap logs
```

**Problem**: Port conflicts
**Solution**: Modify port ranges in `config/localnet-config.yaml`:
```yaml
ports:
  start_http: 9660    # Use different starting port
  start_staking: 9661
```

### Debug Mode

For detailed debugging:

```bash
# Check individual components
uv run python scripts/node_discovery.py discover
uv run python scripts/generate_compose.py

# Follow all logs
./localnet logs -f
```

## Performance Considerations

### Resource Usage

Each validator requires approximately:
- **CPU**: 0.5 cores
- **Memory**: 1-2 GB
- **Storage**: 500 MB - 2 GB
- **Network**: Minimal (local only)

### Scaling Recommendations

- **Development**: 3-5 validators
- **Testing**: 5-10 validators
- **Stress Testing**: 10+ validators
- **Maximum Tested**: 20 validators

## Integration with Existing Tools

The dynamic localnet integrates with existing SuperNet tools:

```bash
# Use with existing scripts
source scripts/setup_env.sh
./localnet start

# Explorer integration
cd tooling/explorer
docker-compose up -d  # Will connect to dynamic network
```

## Best Practices

1. **Always use the wrapper**: Use `./localnet` instead of calling Python scripts directly
2. **Version control**: Keep `config/localnet-config.yaml` in version control
3. **Don't commit generated files**: Add `compose/localnet.yaml` to `.gitignore`
4. **Regular cleanup**: Run `./localnet cleanup` periodically to clean up resources
5. **Monitor resources**: Use `./localnet status` to check system health

## Contributing

To extend the dynamic localnet system:

1. **Configuration**: Add new options to `config/localnet-config.yaml`
2. **Generation**: Update `scripts/generate_compose.py` to handle new options
3. **Discovery**: Extend `scripts/node_discovery.py` for new discovery methods
4. **Management**: Add new commands to `scripts/manage_localnet.py`

Example: Adding a new validator type:

```yaml
# In config/localnet-config.yaml
validators:
  types:
    - name: "standard"
      count: 5
      image: "avaplatform/avalanchego:v1.13.2"
    - name: "archive"
      count: 1
      image: "avaplatform/avalanchego:v1.13.2"
      config:
        pruning_enabled: false
```

## Conclusion

The SuperNet Dynamic LocalNet system provides a robust, scalable foundation for local development and testing. By centralizing configuration and automating network management, it eliminates the maintenance overhead of static compose files while providing much greater flexibility for testing different network topologies.
