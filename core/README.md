# Core Chain & Precompile (Track T-1)

This directory contains the core blockchain components for SuperNet Phase-1.

## Structure

- `avalanchego/` - Forked AvalancheGo with SuperNet modifications
- `subnet-evm/` - Forked Subnet-EVM with KV precompile integration
- `precompiles/` - Custom precompile implementations
- `scripts/` - Build and deployment scripts
- `bench/` - Performance benchmarks
- `tests/` - Unit and integration tests

## Quick Start

```bash
# Build all components
./scripts/build_local.sh

# Run tests
go test -v ./...

# Run benchmarks
go test -bench=. -benchmem ./bench/...
```

## Dependencies

- Go 1.23+
- Docker
- Git (with submodules)

## Build Artifacts

All build outputs go to `/build/` directory:
- `avalanchego` binary
- `subnet-evm.so` plugin
- `kvstore.abi.json` ABI file

## Development

### Forked Repositories

The `avalanchego/` and `subnet-evm/` directories are Git subtrees from upstream:
- `avalanchego/` ← `ava-labs/avalanchego`
- `subnet-evm/` ← `ava-labs/subnet-evm`

### Custom Precompiles

Located in `precompiles/kvstore/`:
- Stateful key-value storage
- Gas-optimized operations
- EVM integration

### Testing

- Unit tests: `go test ./...`
- Integration tests: `go test ./tests/integration/...`
- Benchmarks: `go test -bench=. ./bench/...`

### Performance Targets

- **Throughput**: ≥250 TPS
- **Latency**: <2s block time
- **Validators**: 5-node LocalNet
- **Precompile Gas**: <100k gas per operation
