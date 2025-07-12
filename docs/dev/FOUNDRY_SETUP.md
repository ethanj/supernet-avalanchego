# Foundry Setup for KV Precompile Testing

## Overview

Foundry is a blazing fast, portable and modular toolkit for Ethereum application development written in Rust. It provides `cast`, `forge`, `anvil`, and `chisel` tools that are essential for testing our custom KV precompile.

## Installation

### 1. Install Foundry

```bash
# Install foundryup
curl -L https://foundry.paradigm.xyz | bash

# Source your shell configuration
source ~/.zshenv  # or ~/.bashrc

# Install Foundry tools
foundryup
```

### 2. Verify Installation

```bash
cast --version
forge --version
anvil --version
chisel --version
```

Expected output:
```
cast Version: 1.2.3-stable
forge Version: 1.2.3-stable
anvil Version: 1.2.3-stable
chisel Version: 1.2.3-stable
```

### 3. Optional: Install libusb for macOS

```bash
brew install libusb
```

## Testing KV Precompile with Cast

### Quick Test Commands

Once your custom blockchain is running, you can test the KV precompile:

```bash
# Configuration
export KV_ADDRESS="0x0300000000000000000000000000000000000001"
export RPC_URL="http://127.0.0.1:52111/ext/bc/YOUR_BLOCKCHAIN_ID/rpc"

# Test read functions
cast call $KV_ADDRESS "keys()" --rpc-url $RPC_URL
cast call $KV_ADDRESS "exists(bytes32)" 0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 --rpc-url $RPC_URL
cast call $KV_ADDRESS "get(bytes32)" 0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 --rpc-url $RPC_URL
```

### Write Operations (Requires Private Key)

```bash
# Set a key-value pair
cast send $KV_ADDRESS "set(bytes32,bytes)" 0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 0x776f726c64 \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY

# Delete a key
cast send $KV_ADDRESS "delete(bytes32)" 0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY
```

### Comprehensive Test Script

Run our comprehensive test script:

```bash
./scripts/performance/test_kv_cast.sh
```

This script tests:
- ✅ Reading all keys
- ✅ Checking key existence
- ✅ Getting values
- ✅ Network information
- ✅ Gas prices
- 📋 Instructions for write operations

## KV Precompile Function Reference

| Function | Signature | Type | Gas Cost | Description |
|----------|-----------|------|----------|-------------|
| `keys()` | `keys() → bytes32[]` | view | ~10,000 | Get all stored keys |
| `exists(bytes32)` | `exists(bytes32 key) → bool` | view | ~3,000 | Check if key exists |
| `get(bytes32)` | `get(bytes32 key) → bytes` | view | ~5,000 | Get value for key |
| `set(bytes32,bytes)` | `set(bytes32 key, bytes value) → bool` | write | ~20,000 | Set key-value pair |
| `delete(bytes32)` | `delete(bytes32 key) → bool` | write | ~15,000 | Delete key |

## Helper Functions

### Convert String to bytes32 Key

```bash
# Convert "hello" to bytes32 hash
echo -n "hello" | sha256sum | cut -d' ' -f1 | sed 's/^/0x/'
# Result: 0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824
```

### Convert String to Hex Bytes

```bash
# Convert "world" to hex bytes
echo -n "world" | xxd -p | tr -d '\n' | sed 's/^/0x/'
# Result: 0x776f726c64
```

### Decode Hex to String

```bash
# Decode hex back to string
echo "776f726c64" | xxd -r -p
# Result: world
```

## Integration with Development Workflow

### 1. Start Custom Blockchain

```bash
avalanche blockchain deploy supernetkv --local
```

### 2. Test KV Precompile

```bash
./scripts/performance/test_kv_cast.sh
```

### 3. Smart Contract Development

Use cast in your smart contract testing workflow:

```bash
# Deploy a contract that uses KV precompile
forge create MyKVContract --rpc-url $RPC_URL --private-key $PRIVATE_KEY

# Test contract interactions
cast send $CONTRACT_ADDRESS "storeData(string)" "hello world" --rpc-url $RPC_URL --private-key $PRIVATE_KEY
```

## Troubleshooting

### Common Issues

1. **"zsh: correct 'cast' to 'cat'"**
   - Restart terminal or run `source ~/.zshenv`

2. **RPC Connection Failed**
   - Verify blockchain is running
   - Check correct blockchain ID in RPC URL
   - Confirm port 52111 is accessible

3. **Gas Estimation Failed**
   - Ensure account has sufficient balance
   - Check gas price with `cast gas-price --rpc-url $RPC_URL`

4. **"unknown account" Error**
   - Use pre-funded account addresses from blockchain describe
   - Or import account private key

### Debug Commands

```bash
# Check network status
cast block-number --rpc-url $RPC_URL
cast chain-id --rpc-url $RPC_URL

# Check account balance
cast balance 0x5CAeaCbf8FB05eD8A8809691985867e917470687 --rpc-url $RPC_URL

# Estimate gas for transaction
cast estimate 0x0300000000000000000000000000000000000001 "set(bytes32,bytes)" 0x123... 0x456... --rpc-url $RPC_URL
```

## Advanced Usage

### Batch Operations

```bash
# Test multiple keys in sequence
for i in {1..5}; do
  KEY=$(echo -n "key$i" | sha256sum | cut -d' ' -f1 | sed 's/^/0x/')
  VALUE=$(echo -n "value$i" | xxd -p | tr -d '\n' | sed 's/^/0x/')
  echo "Testing key$i: $KEY -> $VALUE"
  cast call $KV_ADDRESS "exists(bytes32)" $KEY --rpc-url $RPC_URL
done
```

### Performance Testing

```bash
# Measure gas usage
cast estimate $KV_ADDRESS "set(bytes32,bytes)" $KEY $VALUE --rpc-url $RPC_URL

# Time operations
time cast call $KV_ADDRESS "keys()" --rpc-url $RPC_URL
```

## Next Steps

1. **Smart Contract Integration**: Build contracts that leverage the KV precompile
2. **Frontend Integration**: Use cast in web apps via subprocess calls
3. **Testing Suite**: Integrate cast commands into automated test scripts
4. **Performance Benchmarking**: Use cast for load testing the precompile

---

For more information on Foundry, visit the [Foundry Book](https://book.getfoundry.sh/).
