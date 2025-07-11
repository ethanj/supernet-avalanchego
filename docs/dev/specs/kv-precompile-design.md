# KV Store Precompile Design Document

## Overview

The KV Store precompile provides on-chain key-value storage capabilities for the SuperNet blockchain. It implements a stateful precompile that allows smart contracts and external accounts to store and retrieve arbitrary data using a simple key-value interface.

## Precompile Address

The KV Store precompile is deployed at address: `0x0300000000000000000000000000000000000001`

## Interface Specification

### Functions

#### `set(bytes32 key, bytes value) returns (bool)`
- **Purpose**: Store a value associated with a key
- **Parameters**:
  - `key`: 32-byte key identifier
  - `value`: Arbitrary bytes data to store (max 32KB)
- **Returns**: `true` if successful, reverts on error
- **Gas Cost**: `20,000 + (value_length * 68)` gas
- **State Changes**: 
  - Stores the value in contract state
  - Increments key count if new key
  - Emits `KeySet` event

#### `get(bytes32 key) returns (bytes)`
- **Purpose**: Retrieve the value associated with a key
- **Parameters**:
  - `key`: 32-byte key identifier
- **Returns**: The stored value bytes, or empty bytes if key doesn't exist
- **Gas Cost**: `800 + (value_length * 68)` gas
- **State Changes**: None (read-only)

#### `exists(bytes32 key) returns (bool)`
- **Purpose**: Check if a key exists in storage
- **Parameters**:
  - `key`: 32-byte key identifier
- **Returns**: `true` if key exists, `false` otherwise
- **Gas Cost**: `400` gas
- **State Changes**: None (read-only)

#### `delete(bytes32 key) returns (bool)`
- **Purpose**: Remove a key-value pair from storage
- **Parameters**:
  - `key`: 32-byte key identifier
- **Returns**: `true` if key was deleted, `false` if key didn't exist
- **Gas Cost**: `5,000` gas
- **State Changes**:
  - Removes key-value pair from storage
  - Decrements key count
  - Emits `KeyDeleted` event

#### `keys() returns (bytes32[])`
- **Purpose**: Retrieve all stored keys (limited to first 100)
- **Parameters**: None
- **Returns**: Array of all stored keys (max 100 keys)
- **Gas Cost**: `2,000 + (key_count * 400)` gas
- **State Changes**: None (read-only)

### Events

#### `KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed sender)`
- Emitted when a key-value pair is stored
- `key`: The key that was set
- `valueHash`: Keccak256 hash of the stored value
- `sender`: Address that called the set function

#### `KeyDeleted(bytes32 indexed key, address indexed sender)`
- Emitted when a key-value pair is deleted
- `key`: The key that was deleted
- `sender`: Address that called the delete function

## Storage Architecture

### State Management

The precompile uses the EVM state database to store data with the following key structure:

1. **Data Storage**: `keccak256("data_" + key)` → `keccak256(value)`
2. **Value Storage**: `keccak256("data_" + key + "_value")` → actual value data (chunked)
3. **Key Count**: `keccak256("_count")` → total number of keys
4. **Key Index**: `keccak256("keys_" + index)` → key at given index

### Value Storage Format

Large values (>32 bytes) are stored in chunks:
- Length is stored at: `keccak256(base_key + "_len")`
- Data chunks stored at: `keccak256(base_key + chunk_index)`
- Each chunk is 32 bytes maximum

### Key Management

Keys are maintained in an indexed list for enumeration:
- Total count stored in `_count` key
- Individual keys stored at indexed positions
- Deletion uses swap-and-pop to maintain contiguous indexing

## Gas Cost Analysis

### Cost Structure
- **Base costs**: Fixed costs for function execution
- **Per-byte costs**: Variable costs based on data size
- **Storage costs**: Implicit EVM storage costs (SSTORE/SLOAD)

### Gas Cost Table
| Operation | Base Cost | Per-Byte Cost | Notes |
|-----------|-----------|---------------|-------|
| set       | 20,000    | 68           | Includes storage and indexing |
| get       | 800       | 68           | Read-only operation |
| exists    | 400       | 0            | Simple existence check |
| delete    | 5,000     | 0            | Includes cleanup and reindexing |
| keys      | 2,000     | 400/key      | Limited to 100 keys max |

### Gas Optimization Considerations
- Large values incur significant gas costs due to chunked storage
- Key enumeration is expensive for accounts with many keys
- Delete operations require reindexing which adds gas overhead

## Security Considerations

### Input Validation
- Key must be exactly 32 bytes
- Value size limited to 32KB to prevent DoS
- Function selectors validated for correct ABI encoding

### Access Control
- No built-in access control - any account can read/write
- Applications should implement their own access control logic
- Consider using msg.sender-based key prefixing for isolation

### DoS Protection
- Maximum value size prevents excessive storage usage
- Key enumeration limited to 100 keys per call
- Gas costs scale with data size to prevent abuse

## Implementation Details

### ABI Encoding
- Uses standard Solidity ABI encoding
- Function selectors calculated via keccak256 of function signatures
- Input validation ensures proper ABI format

### Error Handling
- Invalid input lengths return `ErrInvalidInputLength`
- Oversized values return `ErrValueTooLarge`
- Out of gas conditions return `vm.ErrOutOfGas`
- Read-only violations return `vm.ErrWriteProtection`

### Metrics Collection
- Operation counts and gas usage tracked
- Execution time monitoring for performance analysis
- Success/failure rates for reliability monitoring

## Integration Guide

### Smart Contract Integration
```solidity
interface IKVStore {
    function set(bytes32 key, bytes calldata value) external returns (bool);
    function get(bytes32 key) external view returns (bytes memory);
    function exists(bytes32 key) external view returns (bool);
    function delete(bytes32 key) external returns (bool);
    function keys() external view returns (bytes32[] memory);
}

contract MyContract {
    IKVStore constant kvstore = IKVStore(0x0300000000000000000000000000000000000001);
    
    function storeData(bytes32 key, bytes calldata data) external {
        require(kvstore.set(key, data), "Storage failed");
    }
}
```

### Direct Precompile Calls
The precompile can be called directly using low-level calls with proper ABI encoding.

## Testing Strategy

### Unit Tests
- Function-level testing for all operations
- Edge case testing (empty values, maximum sizes)
- Gas consumption validation
- Error condition testing

### Integration Tests
- End-to-end testing with actual EVM transactions
- Multi-key operations and key enumeration
- Event emission verification
- State persistence across transactions

### Fuzz Testing
- Random key-value combinations
- Boundary condition testing
- Gas consumption under various loads
- Concurrent operation simulation

## Performance Characteristics

### Throughput
- Single key operations: ~1000 TPS
- Bulk operations limited by gas block limits
- Performance degrades with larger values

### Latency
- Sub-millisecond execution for small values
- Linear scaling with value size
- Key enumeration scales with key count

### Storage Efficiency
- Minimal overhead for small values
- Chunked storage for large values
- Indexed key management for enumeration

## Future Enhancements

### Planned Features
- Batch operations for improved efficiency
- Key prefix enumeration
- TTL (time-to-live) support for automatic cleanup
- Access control integration

### Optimization Opportunities
- More efficient large value storage
- Compressed key indexing
- Gas cost optimization based on usage patterns

## Conclusion

The KV Store precompile provides a robust, gas-efficient solution for on-chain data storage. Its simple interface makes it suitable for a wide range of applications while maintaining security and performance characteristics appropriate for blockchain usage.
