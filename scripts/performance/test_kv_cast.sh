#!/bin/bash

# KV Precompile Test Script using Foundry's cast
# This script demonstrates the custom KV precompile functionality

set -e

# Configuration
KV_ADDRESS="0x0300000000000000000000000000000000000001"
RPC_URL="http://127.0.0.1:52111/ext/bc/2719XSSie9T9Kf32WfUGAcsxpiZSrzzwgZbhmD3csSfPHM7MpR/rpc"
FUNDED_ACCOUNT="0x5CAeaCbf8FB05eD8A8809691985867e917470687"

echo "🧪 KV Precompile Testing with Cast"
echo "=================================="
echo "KV Precompile Address: $KV_ADDRESS"
echo "RPC URL: $RPC_URL"
echo ""

# Test 1: Check current keys (should be empty)
echo "📋 Test 1: Getting all keys..."
KEYS_RESULT=$(cast call $KV_ADDRESS "keys()" --rpc-url $RPC_URL)
echo "Keys result: $KEYS_RESULT"
echo ""

# Test 2: Check if a specific key exists (should be false)
TEST_KEY="0x2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"  # hash of "hello"
echo "❓ Test 2: Checking if key exists..."
echo "Test key: $TEST_KEY"
EXISTS_RESULT=$(cast call $KV_ADDRESS "exists(bytes32)" $TEST_KEY --rpc-url $RPC_URL)
echo "Exists result: $EXISTS_RESULT"
echo ""

# Test 3: Try to get a non-existent key (should return empty)
echo "📖 Test 3: Getting non-existent key..."
GET_RESULT=$(cast call $KV_ADDRESS "get(bytes32)" $TEST_KEY --rpc-url $RPC_URL)
echo "Get result: $GET_RESULT"
echo ""

# Test 4: Set a key-value pair (requires transaction)
echo "💾 Test 4: Setting key-value pair..."
echo "Key: hello (hashed to bytes32)"
echo "Value: world"

# Convert "world" to hex bytes
VALUE_HEX=$(echo -n "world" | xxd -p | tr -d '\n')
echo "Value in hex: 0x$VALUE_HEX"

# Note: This would require a private key to send the transaction
echo "🔐 To set values, you need to send a transaction with a private key:"
echo "cast send $KV_ADDRESS \"set(bytes32,bytes)\" $TEST_KEY 0x$VALUE_HEX --rpc-url $RPC_URL --private-key \$PRIVATE_KEY"
echo ""

# Test 5: Check network info
echo "📊 Test 5: Network Information..."
BLOCK_NUMBER=$(cast block-number --rpc-url $RPC_URL)
echo "Current block number: $BLOCK_NUMBER"

CHAIN_ID=$(cast chain-id --rpc-url $RPC_URL)
echo "Chain ID: $CHAIN_ID"

BALANCE=$(cast balance $FUNDED_ACCOUNT --rpc-url $RPC_URL)
echo "Funded account balance: $BALANCE wei"
echo ""

# Test 6: Get gas price for KV operations
echo "⛽ Test 6: Gas Price Information..."
GAS_PRICE=$(cast gas-price --rpc-url $RPC_URL)
echo "Current gas price: $GAS_PRICE wei"
echo ""

echo "✅ KV Precompile cast tests completed!"
echo ""
echo "📚 Available KV Precompile Functions:"
echo "  • keys() → bytes32[]          (view, gas: ~10,000)"
echo "  • exists(bytes32) → bool      (view, gas: ~3,000)"
echo "  • get(bytes32) → bytes        (view, gas: ~5,000)"
echo "  • set(bytes32,bytes) → bool   (write, gas: ~20,000)"
echo "  • delete(bytes32) → bool      (write, gas: ~15,000)"
echo ""
echo "🔑 To send write transactions, you'll need a private key:"
echo "  cast send $KV_ADDRESS \"set(bytes32,bytes)\" \$KEY \$VALUE --rpc-url $RPC_URL --private-key \$PRIVATE_KEY"
