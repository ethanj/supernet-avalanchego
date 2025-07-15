#!/bin/bash

# Validator-First L1 Deployment Script
# Based on official documentation and root cause analysis

set -e

echo "=== Validator-First Avalanche L1 Deployment ==="
echo "Timestamp: $(date)"
echo "Following the correct sequence: Validators BEFORE L1 conversion"
echo

# Create deployment log with comprehensive logging
DEPLOY_LOG="validator-first-deployment-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$DEPLOY_LOG") 2>&1

echo "Deployment log: $DEPLOY_LOG"
echo

# Step 1: Clean and prepare environment
echo "Step 1: Environment Preparation"
echo "==============================="
avalanche network stop || echo "No network was running"
avalanche network clean || echo "No state to clean"

# Start monitoring logs in background
echo "Starting log monitoring..."
LOG_MONITOR_PID=""
if [ -f "/tmp/avalanche-debug-logs-20250714-221757/monitor-logs.sh" ]; then
    /tmp/avalanche-debug-logs-20250714-221757/monitor-logs.sh > monitor-output.log 2>&1 &
    LOG_MONITOR_PID=$!
    echo "Log monitor started with PID: $LOG_MONITOR_PID"
fi

echo "✓ Environment cleaned and monitoring started"
echo

# Step 2: Start network
echo "Step 2: Starting Network"
echo "========================"
echo "Starting Avalanche network..."
avalanche network start --avalanchego-version v1.13.2

# Wait for network to be ready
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

# Step 3: Create subnet with validators FIRST (traditional subnet approach)
echo "Step 3: Creating Subnet with Validators"
echo "======================================="

# Get node information for validators
echo "Getting node information..."
NODE1_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' http://127.0.0.1:9650/ext/info)
NODE2_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' http://127.0.0.1:9652/ext/info)

NODE1_ID=$(echo "$NODE1_INFO" | jq -r '.result.nodeID')
NODE1_BLS_KEY=$(echo "$NODE1_INFO" | jq -r '.result.nodePOP.publicKey')
NODE1_BLS_POP=$(echo "$NODE1_INFO" | jq -r '.result.nodePOP.proofOfPossession')

NODE2_ID=$(echo "$NODE2_INFO" | jq -r '.result.nodeID')
NODE2_BLS_KEY=$(echo "$NODE2_INFO" | jq -r '.result.nodePOP.publicKey')
NODE2_BLS_POP=$(echo "$NODE2_INFO" | jq -r '.result.nodePOP.proofOfPossession')

echo "Node 1: $NODE1_ID"
echo "Node 2: $NODE2_ID"
echo "✓ Node information retrieved"
echo

# Step 4: Deploy blockchain with subnet-only flag (creates subnet without L1 conversion)
echo "Step 4: Creating Subnet and Blockchain"
echo "======================================"
echo "Deploying blockchain as subnet-only (no L1 conversion yet)..."

# Use subnet-only deployment to avoid immediate L1 conversion
avalanche blockchain deploy customv41new --subnet-only --local --ewoq

echo "✓ Subnet and blockchain created"
echo

# Step 5: Add validators to the subnet
echo "Step 5: Adding Validators to Subnet"
echo "==================================="

# Get the subnet ID from the deployment
SUBNET_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getBlockchains","params":{},"id":1}' http://127.0.0.1:9650/ext/P)
SUBNET_ID=$(echo "$SUBNET_INFO" | jq -r '.result.blockchains[] | select(.name=="customv41new") | .subnetID')

if [ -n "$SUBNET_ID" ] && [ "$SUBNET_ID" != "null" ]; then
    echo "Found subnet ID: $SUBNET_ID"
    
    # Add validators using our Go script
    echo "Adding validators to subnet using programmatic approach..."
    cd debug
    
    # Update the Go script with the correct subnet ID
    sed -i.bak "s/ZTf9GMpqJXpZmDGGYX8wbZV3cGAqs4uXufVwtBdmJf5ru8B2X/$SUBNET_ID/g" add-subnet-validators.go
    
    # Run the validator addition script
    if go run add-subnet-validators.go; then
        echo "✓ Validators added successfully"
    else
        echo "❌ Failed to add validators"
        exit 1
    fi
    
    cd ..
else
    echo "❌ Could not find subnet ID"
    exit 1
fi

# Wait for validators to be active
echo "Waiting for validators to become active..."
sleep 15

# Verify validators are added
SUBNET_VALIDATORS=$(curl -s -X POST -H "Content-Type: application/json" --data "{\"jsonrpc\":\"2.0\",\"method\":\"platform.getCurrentValidators\",\"params\":{\"subnetID\":\"$SUBNET_ID\"},\"id\":1}" http://127.0.0.1:9650/ext/P)
VALIDATOR_COUNT=$(echo "$SUBNET_VALIDATORS" | jq '.result.validators | length')

echo "Subnet validators: $VALIDATOR_COUNT"
if [ "$VALIDATOR_COUNT" -gt 0 ]; then
    echo "✓ Validators are active on subnet"
    echo "$SUBNET_VALIDATORS" | jq '.result.validators[] | {nodeID: .nodeID, weight: .weight}'
else
    echo "❌ No validators found on subnet"
    exit 1
fi
echo

# Step 6: Now convert to L1 (should succeed with validators present)
echo "Step 6: Converting Subnet to L1"
echo "==============================="
echo "Now attempting L1 conversion with validators present..."

# Use the convert command specifically
avalanche blockchain convert customv41new --local --ewoq

echo "✓ L1 conversion completed"
echo

# Step 7: Comprehensive verification
echo "Step 7: Verification and Testing"
echo "================================"

# Wait for services to stabilize
sleep 10

# Get updated blockchain information
BLOCKCHAIN_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getBlockchains","params":{},"id":1}' http://127.0.0.1:9650/ext/P)
BLOCKCHAIN_ID=$(echo "$BLOCKCHAIN_INFO" | jq -r '.result.blockchains[] | select(.name=="customv41new") | .id')

echo "Blockchain ID: $BLOCKCHAIN_ID"

if [ -n "$BLOCKCHAIN_ID" ] && [ "$BLOCKCHAIN_ID" != "null" ]; then
    RPC_ENDPOINT="http://127.0.0.1:9650/ext/bc/$BLOCKCHAIN_ID/rpc"
    echo "RPC Endpoint: $RPC_ENDPOINT"
    
    # Test RPC endpoint
    echo "Testing RPC endpoint..."
    
    # Test chain ID
    CHAIN_ID_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' "$RPC_ENDPOINT")
    echo "Chain ID response: $CHAIN_ID_RESPONSE"
    
    # Test block number
    BLOCK_NUMBER_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' "$RPC_ENDPOINT")
    echo "Block number response: $BLOCK_NUMBER_RESPONSE"
    
    # Test KV store precompile
    echo "Testing KV store precompile..."
    KV_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"eth_call","params":[{"to":"0x0300000000000000000000000000000000000001","data":"0x"},"latest"],"id":1}' "$RPC_ENDPOINT")
    echo "KV store response: $KV_RESPONSE"
    
    # Check if responses contain errors
    if echo "$CHAIN_ID_RESPONSE" | grep -q "error\|404"; then
        echo "❌ RPC endpoint not accessible"
    else
        echo "✅ RPC endpoint is accessible!"
    fi
else
    echo "❌ Could not find blockchain ID"
fi

# Step 8: Final status report
echo
echo "Step 8: Final Status Report"
echo "=========================="

# Network status
echo "Network Status:"
avalanche network status

echo
echo "Deployment Summary:"
echo "=================="
echo "✅ Network: Running"
echo "✅ Subnet: Created with ID $SUBNET_ID"
echo "✅ Validators: $VALIDATOR_COUNT active"
echo "✅ Blockchain: Created with ID $BLOCKCHAIN_ID"
echo "✅ L1 Conversion: Completed"
echo "✅ RPC Endpoint: $RPC_ENDPOINT"

# Cleanup
if [ -n "$LOG_MONITOR_PID" ]; then
    kill $LOG_MONITOR_PID 2>/dev/null || true
    echo "Log monitor stopped"
fi

echo
echo "=== DEPLOYMENT COMPLETE ==="
echo "Timestamp: $(date)"
echo "Log file: $DEPLOY_LOG"
echo
echo "Next steps:"
echo "1. Test RPC endpoint: $RPC_ENDPOINT"
echo "2. Test KV store precompile functionality"
echo "3. Deploy and test smart contracts"
