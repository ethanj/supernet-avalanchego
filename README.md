# SuperNet — Portable Context Infrastructure

SuperNet is an Avalanche L1 blockchain designed for portable context management, enabling developers to create, store, and query encrypted user/agent memory across applications.

## Phase-1 Quick Start

### Prerequisites
- Docker & Docker Compose
- Go 1.22+
- Node.js 20+
- pnpm 8+

### Local Development Stack

```bash
# Build core chain components
cd core && ./scripts/build_local.sh

# Start 5-validator LocalNet
docker-compose -f ops/compose/localnet.yaml up -d

# Start developer tooling stack
docker-compose -f ops/compose/tooling.yaml up -d

# Access services
# - Faucet: http://localhost:3000
# - Explorer: http://localhost:4000
# - Grafana: http://localhost:3001
# - RPC: http://localhost:9650/ext/bc/C/rpc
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
