# KV Precompile Specification v0.9

## Overview

The KV (Key-Value) precompile provides a stateful storage interface for SuperNet's Context Passport system. It enables efficient on-chain storage and retrieval of encrypted context data with gas-optimized operations.

## Interface

### Contract Address
- **Precompile Address**: `0x0300000000000000000000000000000000000001`
- **Gas Cost**: 2100 base + 68 per byte

### Methods

#### `set(bytes32 key, bytes value) → bool`
Stores a value associated with a key.
- **Gas Cost**: 20,000 + 68 per byte of value
- **Returns**: `true` on success
- **Reverts**: If key already exists or value exceeds 32KB

#### `get(bytes32 key) → bytes`
Retrieves a value by key.
- **Gas Cost**: 800 + 68 per byte returned
- **Returns**: Value bytes or empty if key doesn't exist

#### `exists(bytes32 key) → bool`
Checks if a key exists in storage.
- **Gas Cost**: 400
- **Returns**: `true` if key exists, `false` otherwise

#### `delete(bytes32 key) → bool`
Removes a key-value pair from storage.
- **Gas Cost**: 5,000
- **Returns**: `true` if key was deleted, `false` if key didn't exist

#### `keys() → bytes32[]`
Returns all keys in storage (paginated).
- **Gas Cost**: 2,000 + 400 per key
- **Returns**: Array of keys (max 100 per call)

## Storage Model

### State Structure
```
StateDB:
  Account: 0x0300000000000000000000000000000000000001
  Storage:
    keccak256(key) → value_hash
    keccak256(key + "_data") → value_bytes
    keccak256("_count") → total_keys
```

### Key Constraints
- Keys must be 32 bytes (bytes32)
- Values are variable length (max 32KB)
- Total storage per account: 1MB limit

## Implementation Requirements

### Gas Metering
- All operations must be gas-metered
- Storage costs follow EIP-2200 (net gas metering)
- Large value storage uses incremental charging

### State Persistence
- All data persists across transactions
- State root must be updated atomically
- Supports state snapshots and rollbacks

### Security Considerations
- No access control (public read/write)
- Values are not encrypted by precompile
- Caller responsible for encryption/decryption
- DoS protection via gas limits

## Testing Requirements

### Unit Tests
- [ ] Set/get operations
- [ ] Key existence checks
- [ ] Delete operations
- [ ] Gas consumption validation
- [ ] Storage limits enforcement

### Integration Tests
- [ ] Cross-transaction persistence
- [ ] State rollback scenarios
- [ ] Large value handling
- [ ] Concurrent access patterns

### Benchmarks
- [ ] Throughput testing (ops/second)
- [ ] Gas efficiency measurements
- [ ] Storage overhead analysis
- [ ] Memory usage profiling

## Version History
- v0.9: Initial specification for Phase-1 implementation
