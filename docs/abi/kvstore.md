# KV Precompile API Documentation

**Version**: v1.0.0-phase1-alpha  
**Contract Address**: `0x0300000000000000000000000000000000000001`  
**Generated**: Auto-generated from NatSpec comments and ABI  

## Overview

The KV (Key-Value) precompile provides efficient on-chain storage and retrieval operations for SuperNet's Context Passport system. It implements a gas-optimized key-value store with support for arbitrary byte data.

## Contract Interface

### Functions

#### `set(bytes32 key, bytes value) → bool`

Stores a value associated with a key.

**Parameters:**
- `key` (bytes32): The 32-byte key to store the value under
- `value` (bytes): The arbitrary byte data to store (max 32KB)

**Returns:**
- `bool`: `true` if the operation succeeded

**Gas Cost:**
- Base: 20,000 gas
- Per byte: 68 gas per byte of value
- Formula: `20,000 + (value.length * 68)`

**Events Emitted:**
- `KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed sender)`

**Reverts:**
- If value exceeds 32KB limit
- If account storage limit (1MB) would be exceeded
- If insufficient gas provided

**Example:**
```solidity
IKVStore kvstore = IKVStore(0x0300000000000000000000000000000000000001);
bytes32 key = keccak256("my-key");
bytes memory value = "Hello, SuperNet!";
bool success = kvstore.set(key, value);
```

#### `get(bytes32 key) → bytes`

Retrieves the value associated with a key.

**Parameters:**
- `key` (bytes32): The 32-byte key to retrieve

**Returns:**
- `bytes`: The stored value, or empty bytes if key doesn't exist

**Gas Cost:**
- Base: 800 gas
- Per byte: 68 gas per byte of returned value
- Formula: `800 + (returnValue.length * 68)`

**Example:**
```solidity
bytes memory value = kvstore.get(key);
```

#### `exists(bytes32 key) → bool`

Checks if a key exists in the store.

**Parameters:**
- `key` (bytes32): The 32-byte key to check

**Returns:**
- `bool`: `true` if the key exists, `false` otherwise

**Gas Cost:**
- Fixed: 400 gas

**Example:**
```solidity
bool keyExists = kvstore.exists(key);
```

#### `delete(bytes32 key) → bool`

Removes a key-value pair from the store.

**Parameters:**
- `key` (bytes32): The 32-byte key to delete

**Returns:**
- `bool`: `true` if the key was deleted, `false` if it didn't exist

**Gas Cost:**
- Fixed: 5,000 gas

**Events Emitted:**
- `KeyDeleted(bytes32 indexed key, address indexed sender)`

**Example:**
```solidity
bool deleted = kvstore.delete(key);
```

#### `keys() → bytes32[]`

Returns all keys currently stored (limited to first 100).

**Parameters:**
- None

**Returns:**
- `bytes32[]`: Array of all stored keys (max 100)

**Gas Cost:**
- Base: 2,000 gas
- Per key: 400 gas per key returned
- Formula: `2,000 + (keyCount * 400)`

**Example:**
```solidity
bytes32[] memory allKeys = kvstore.keys();
```

### Events

#### `KeySet`

Emitted when a key-value pair is stored.

```solidity
event KeySet(
    bytes32 indexed key,
    bytes32 indexed valueHash,
    address indexed sender
);
```

**Parameters:**
- `key`: The key that was set
- `valueHash`: Keccak256 hash of the stored value
- `sender`: Address that performed the operation

#### `KeyDeleted`

Emitted when a key-value pair is deleted.

```solidity
event KeyDeleted(
    bytes32 indexed key,
    address indexed sender
);
```

**Parameters:**
- `key`: The key that was deleted
- `sender`: Address that performed the operation

## Gas Cost Table

| Operation | Base Gas | Variable Gas | Total Formula |
|-----------|----------|--------------|---------------|
| `set` | 20,000 | 68 per byte | `20,000 + (value.length * 68)` |
| `get` | 800 | 68 per byte | `800 + (returnValue.length * 68)` |
| `exists` | 400 | 0 | `400` |
| `delete` | 5,000 | 0 | `5,000` |
| `keys` | 2,000 | 400 per key | `2,000 + (keyCount * 400)` |

## Storage Limits

- **Maximum Value Size**: 32KB (32,768 bytes)
- **Maximum Account Storage**: 1MB (1,048,576 bytes)
- **Maximum Keys Returned**: 100 keys per `keys()` call

## Error Handling

The precompile uses standard Ethereum error handling:

- **Out of Gas**: Reverts if insufficient gas provided
- **Invalid Input**: Reverts on malformed input data
- **Storage Limit**: Reverts if storage limits exceeded
- **Non-existent Key**: Returns empty data for `get`, `false` for `delete`

## Integration Examples

### JavaScript/TypeScript (ethers.js)

```typescript
import { ethers } from "ethers";

const KV_ABI = [
  "function set(bytes32 key, bytes value) external returns (bool)",
  "function get(bytes32 key) external view returns (bytes)",
  "function exists(bytes32 key) external view returns (bool)",
  "function delete(bytes32 key) external returns (bool)",
  "function keys() external view returns (bytes32[])"
];

const kvStore = new ethers.Contract(
  "0x0300000000000000000000000000000000000001",
  KV_ABI,
  signer
);

// Store data
const key = ethers.keccak256(ethers.toUtf8Bytes("my-key"));
const value = ethers.toUtf8Bytes("Hello, SuperNet!");
await kvStore.set(key, value);

// Retrieve data
const retrievedValue = await kvStore.get(key);
```

### Solidity

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IKVStore {
    function set(bytes32 key, bytes calldata value) external returns (bool);
    function get(bytes32 key) external view returns (bytes memory);
    function exists(bytes32 key) external view returns (bool);
    function delete(bytes32 key) external returns (bool);
    function keys() external view returns (bytes32[] memory);
}

contract MyContract {
    IKVStore constant kvstore = IKVStore(0x0300000000000000000000000000000000000001);
    
    function storeUserData(string memory userId, bytes memory data) external {
        bytes32 key = keccak256(abi.encodePacked("user:", userId));
        require(kvstore.set(key, data), "Failed to store data");
    }
    
    function getUserData(string memory userId) external view returns (bytes memory) {
        bytes32 key = keccak256(abi.encodePacked("user:", userId));
        return kvstore.get(key);
    }
}
```

## Migration Notes for T-2 Tooling

### SDK Integration

1. **Contract Address**: Always use `0x0300000000000000000000000000000000000001`
2. **ABI**: Use the provided ABI JSON for contract interactions
3. **Gas Estimation**: Account for variable gas costs based on data size
4. **Error Handling**: Implement proper error handling for storage limits

### Performance Considerations

1. **Batch Operations**: Group multiple operations in single transaction when possible
2. **Key Design**: Use consistent key naming schemes for efficient querying
3. **Value Size**: Keep values under 32KB for optimal gas usage
4. **Monitoring**: Implement gas usage monitoring for cost optimization

### Security Best Practices

1. **Access Control**: Implement application-level access controls
2. **Data Validation**: Validate all input data before storage
3. **Key Collision**: Use unique key prefixes to avoid collisions
4. **Gas Limits**: Set appropriate gas limits for operations

## T-3 Operations Handoff

### RPC Endpoints

- **LocalNet**: `http://localhost:9650/ext/bc/C/rpc`
- **Chain ID**: 99999
- **Precompile Address**: `0x0300000000000000000000000000000000000001`

### Monitoring Metrics

- `precompile_kvstore_total_operations`: Total operations counter
- `precompile_kvstore_set_count`: Set operations counter
- `precompile_kvstore_get_count`: Get operations counter
- `precompile_kvstore_delete_count`: Delete operations counter
- `precompile_kvstore_execution_time`: Operation latency histogram
- `precompile_kvstore_error_count`: Error counter

### Operational Procedures

1. **Health Checks**: Monitor operation success rates and latencies
2. **Capacity Planning**: Track storage usage and growth patterns
3. **Performance Tuning**: Optimize gas costs and operation throughput
4. **Incident Response**: Implement alerting for error rate spikes

---

**Generated from**: `core/subnet-evm/precompile/contracts/kvstore/contract.abi`  
**Last Updated**: Auto-generated during build  
**Specification Version**: v0.9  
**Implementation Version**: v1.0.0-phase1-alpha
