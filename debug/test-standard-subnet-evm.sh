#!/bin/bash

# Test Standard Subnet-EVM Bootstrap
# This script tests if the bootstrap issue is specific to our custom VM or affects all L1 deployments

set -e

echo "=== Testing Standard Subnet-EVM Bootstrap ==="
echo "Timestamp: $(date)"
echo "Purpose: Establish baseline for L1 bootstrap behavior"
echo

# Create test log
TEST_LOG="standard-subnet-evm-test-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$TEST_LOG") 2>&1

echo "Test log: $TEST_LOG"
echo

# Step 1: Clean environment
echo "Step 1: Cleaning Environment"
echo "============================"
echo "Stopping any running networks..."
avalanche network stop 2>/dev/null || echo "No network was running"

echo "Cleaning network state..."
avalanche network clean 2>/dev/null || echo "No state to clean"

echo "✓ Environment cleaned"
echo

# Step 2: Create a simple standard Subnet-EVM blockchain
echo "Step 2: Creating Standard Subnet-EVM Blockchain"
echo "==============================================="

BLOCKCHAIN_NAME="teststandard"

# Check if blockchain already exists
if avalanche blockchain list | grep -q "$BLOCKCHAIN_NAME"; then
    echo "Blockchain '$BLOCKCHAIN_NAME' already exists, removing it..."
    # Note: There's no direct delete command, so we'll work with existing or create new name
    BLOCKCHAIN_NAME="teststandard$(date +%H%M%S)"
    echo "Using new name: $BLOCKCHAIN_NAME"
fi

echo "Creating standard Subnet-EVM blockchain: $BLOCKCHAIN_NAME"

# Create blockchain with standard Subnet-EVM (no custom precompiles)
# Use interactive mode with predefined answers
{
    echo "Subnet-EVM"           # VM type
    echo "Use latest version"   # VM version
    echo "Low disk use    / Low Throughput    1.5 mil gas/s (C-Chain's setting)" # Gas config
    echo "Airdrop 1 million tokens to the default ewoq address (do not use in production)" # Token allocation
    echo "No"                   # Advanced features
} | avalanche blockchain create "$BLOCKCHAIN_NAME"

echo "✓ Standard Subnet-EVM blockchain created: $BLOCKCHAIN_NAME"
echo

# Step 3: Start network
echo "Step 3: Starting Network"
echo "========================"
echo "Starting Avalanche network..."
avalanche network start --avalanchego-version v1.13.2

# Wait for network to stabilize
echo "Waiting for network to stabilize..."
sleep 10

# Verify network is running
if avalanche network status > /dev/null 2>&1; then
    echo "✓ Network is running"
    avalanche network status
else
    echo "❌ Network failed to start"
    exit 1
fi
echo

# Step 4: Deploy the standard blockchain as L1
echo "Step 4: Deploying Standard Blockchain as L1"
echo "==========================================="
echo "Deploying $BLOCKCHAIN_NAME as L1..."

# Deploy with comprehensive logging
avalanche blockchain deploy "$BLOCKCHAIN_NAME" --local --ewoq

echo "✓ Deployment command completed"
echo

# Step 5: Verify deployment and test RPC
echo "Step 5: Verification and Testing"
echo "================================"

# Wait for services to stabilize
sleep 10

# Check network status
echo "Checking network status..."
NETWORK_STATUS=$(avalanche network status)
echo "$NETWORK_STATUS"

# Extract RPC URL from network status
RPC_URL=$(echo "$NETWORK_STATUS" | grep -o "http://[^|]*rpc" | head -1 | tr -d ' ')
echo "Extracted RPC URL: $RPC_URL"

if [ -n "$RPC_URL" ]; then
    echo "Testing RPC endpoint: $RPC_URL"
    
    # Test basic RPC calls
    echo "1. Testing eth_chainId..."
    CHAIN_ID_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' "$RPC_URL")
    echo "Response: $CHAIN_ID_RESPONSE"
    
    echo "2. Testing eth_blockNumber..."
    BLOCK_NUMBER_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' "$RPC_URL")
    echo "Response: $BLOCK_NUMBER_RESPONSE"
    
    echo "3. Testing eth_getBalance..."
    BALANCE_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC","latest"],"id":1}' "$RPC_URL")
    echo "Response: $BALANCE_RESPONSE"
    
    # Check if responses contain errors
    if echo "$CHAIN_ID_RESPONSE" | grep -q "error\|404"; then
        echo "❌ RPC endpoint not accessible - chainId failed"
        RPC_SUCCESS=false
    elif echo "$BLOCK_NUMBER_RESPONSE" | grep -q "error\|404"; then
        echo "❌ RPC endpoint not accessible - blockNumber failed"
        RPC_SUCCESS=false
    else
        echo "✅ RPC endpoint is accessible and responding!"
        RPC_SUCCESS=true
    fi
else
    echo "❌ Could not extract RPC URL from network status"
    RPC_SUCCESS=false
fi

# Step 6: Check bootstrap status
echo
echo "Step 6: Bootstrap Status Check"
echo "=============================="

# Get blockchain information
BLOCKCHAIN_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getBlockchains","params":{},"id":1}' http://127.0.0.1:9650/ext/P)
echo "Blockchain info: $BLOCKCHAIN_INFO"

# Extract blockchain ID
BLOCKCHAIN_ID=$(echo "$BLOCKCHAIN_INFO" | jq -r ".result.blockchains[] | select(.name==\"$BLOCKCHAIN_NAME\") | .id")
echo "Blockchain ID: $BLOCKCHAIN_ID"

if [ -n "$BLOCKCHAIN_ID" ] && [ "$BLOCKCHAIN_ID" != "null" ]; then
    # Check if blockchain is bootstrapped
    BOOTSTRAP_STATUS=$(curl -s -X POST -H "Content-Type: application/json" --data "{\"jsonrpc\":\"2.0\",\"method\":\"info.isBootstrapped\",\"params\":{\"chain\":\"$BLOCKCHAIN_ID\"},\"id\":1}" http://127.0.0.1:9650/ext/info)
    echo "Bootstrap status: $BOOTSTRAP_STATUS"
    
    if echo "$BOOTSTRAP_STATUS" | grep -q '"result":true'; then
        echo "✅ Blockchain is bootstrapped!"
        BOOTSTRAP_SUCCESS=true
    else
        echo "❌ Blockchain is not bootstrapped"
        BOOTSTRAP_SUCCESS=false
    fi
else
    echo "❌ Could not find blockchain ID"
    BOOTSTRAP_SUCCESS=false
fi

# Step 7: Final Results
echo
echo "Step 7: Test Results Summary"
echo "============================"
echo "Test: Standard Subnet-EVM Bootstrap"
echo "Blockchain: $BLOCKCHAIN_NAME"
echo "Timestamp: $(date)"
echo

if [ "$RPC_SUCCESS" = true ] && [ "$BOOTSTRAP_SUCCESS" = true ]; then
    echo "🎉 SUCCESS: Standard Subnet-EVM bootstrap completed successfully!"
    echo "✅ Network: Running"
    echo "✅ Blockchain: Bootstrapped"
    echo "✅ RPC: Accessible and responding"
    echo "✅ RPC URL: $RPC_URL"
    echo
    echo "CONCLUSION: Bootstrap process works correctly with standard Subnet-EVM"
    echo "NEXT STEP: Compare with custom VM to identify differences"
    
elif [ "$RPC_SUCCESS" = true ] && [ "$BOOTSTRAP_SUCCESS" = false ]; then
    echo "⚠️  PARTIAL SUCCESS: RPC works but bootstrap incomplete"
    echo "✅ Network: Running"
    echo "❌ Blockchain: Not bootstrapped"
    echo "✅ RPC: Accessible"
    echo
    echo "CONCLUSION: RPC can work even without full bootstrap"
    echo "INVESTIGATION NEEDED: Why bootstrap status shows false"
    
elif [ "$RPC_SUCCESS" = false ] && [ "$BOOTSTRAP_SUCCESS" = true ]; then
    echo "⚠️  PARTIAL SUCCESS: Bootstrap complete but RPC inaccessible"
    echo "✅ Network: Running"
    echo "✅ Blockchain: Bootstrapped"
    echo "❌ RPC: Not accessible"
    echo
    echo "CONCLUSION: Bootstrap can complete but RPC registration fails"
    echo "INVESTIGATION NEEDED: RPC endpoint registration issue"
    
else
    echo "❌ FAILURE: Standard Subnet-EVM bootstrap failed"
    echo "❌ Network: Issues detected"
    echo "❌ Blockchain: Not bootstrapped"
    echo "❌ RPC: Not accessible"
    echo
    echo "CONCLUSION: Bootstrap issue affects standard Subnet-EVM too"
    echo "ROOT CAUSE: Fundamental bootstrap problem, not custom VM specific"
fi

echo
echo "Log file: $TEST_LOG"
echo "Network status available via: avalanche network status"
echo "Logs available in: ~/.avalanche-cli/local/"
echo
echo "=== TEST COMPLETE ==="
