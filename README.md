# SuperNet — Portable Context Infrastructure

SuperNet is an Avalanche L1 blockchain designed for portable context management, enabling developers to create, store, and query encrypted user/agent memory across applications.

## Phase-1 Quick Start

### Prerequisites

- Docker & Docker Compose
- Go 1.23+
- Node.js 20+
- pnpm 8+

### Local Development Stack

```bash
# Build core chain components
cd core && ./scripts/build_local.sh

# Generate genesis and start 5-validator LocalNet with KV precompile
./scripts/localnet.sh start

# Start developer tooling stack
docker-compose -f ops/compose/tooling.yaml up -d

# Access services
# - Validator 1: http://localhost:9650
# - Validator 2: http://localhost:9652
# - Validator 3: http://localhost:9654
# - Validator 4: http://localhost:9656
# - Validator 5: http://localhost:9658
# - Prometheus: http://localhost:9090
# - Faucet: http://localhost:3000
# - Explorer: http://localhost:4000
# - Grafana: http://localhost:3001
# - KV Precompile: 0x0300000000000000000000000000000000000000
```

### LocalNet Management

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

#### Alternative: Avalanche CLI

```bash
# Start with Avalanche CLI
avalanche network start --config compose

# Check status
avalanche network status
```

### Repository Structure

- `core/` — AvalancheGo fork + KV stateful precompile
- `tooling/` — Faucet, Block Explorer, demo scripts
- `ops/` — Docker, Grafana, Prometheus, Terraform
- `docs/` — Engineering docs, specs, tasklists

### Development Tracks

- **T-1**: Core Chain + Precompile
- **T-2**: Developer Tooling
- **T-3**: DevOps + Observability

## License

Apache-2.0
