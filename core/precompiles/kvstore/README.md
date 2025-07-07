# KV Store Precompile

This directory contains the implementation of the stateful KV precompile for SuperNet.

## Overview

The KV precompile provides on-chain key-value storage capabilities optimized for Context Passport data. It implements the interface defined in `/docs/dev/specs/kv_precompile.md`.

## Structure

```
kvstore/
├── README.md           # This file
├── precompile.go       # Main precompile implementation
├── storage.go          # Storage backend interface
├── gas.go              # Gas calculation logic
├── abi.go              # ABI definitions
├── tests/              # Unit tests
├── benchmarks/         # Performance benchmarks
└── cmd/                # CLI tools and utilities
    ├── test/           # Test utilities
    └── abi/            # ABI generator
```

## Implementation Requirements

- **Gas Metering**: All operations must be properly gas-metered
- **State Persistence**: Data must persist across transactions
- **Security**: Input validation and DoS protection
- **Performance**: Optimized for high-throughput operations
- **Testing**: 95%+ test coverage required

## Development

```bash
# Run tests
go test -v ./...

# Run benchmarks
go test -bench=. -benchmem ./...

# Generate ABI
go run ./cmd/abi/ > ../../../build/kvstore.abi.json

# Build test utilities
go build -o ../../../build/kvstore-test ./cmd/test/
```

## Integration

The precompile integrates with Subnet-EVM at address `0x0300000000000000000000000000000000000001`. See the main specification for detailed interface documentation.
