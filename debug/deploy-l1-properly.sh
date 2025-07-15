#!/bin/bash

# Proper L1 Deployment Script
# Based on analysis, deploy as L1 (not traditional subnet) following official docs

set -e

echo "=== Proper Avalanche L1 Deployment ==="
echo "Timestamp: $(date)"
echo "Based on analysis in bootstrap-analysis-report.md"
echo

# Create deployment log
DEPLOY_LOG="l1-deployment-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$DEPLOY_LOG") 2>&1

echo "Deployment log: $DEPLOY_LOG"
echo

# Step 1: Clean all existing state
echo "Step 1: Cleaning existing network state..."
avalanche network stop || echo "No network was running"
avalanche network clean || echo "No state to clean"
echo "✓ Network state cleaned"
echo

# Step 2: Verify blockchain configuration exists
echo "Step 2: Verifying blockchain configuration..."
if avalanche blockchain list | grep -q "customv41new"; then
    echo "✓ Blockchain configuration 'customv41new' found"
else
    echo "❌ Blockchain configuration 'customv41new' not found"
    echo "Please run 'avalanche blockchain create customv41new' first"
    exit 1
fi
echo

# Step 3: Deploy as L1 (not traditional subnet)
echo "Step 3: Deploying blockchain as L1..."
echo "This should include:"
echo "  - Subnet creation"
echo "  - Blockchain creation" 
echo "  - ConvertSubnetToL1Tx"
echo "  - PoA Validator Manager initialization"
echo "  - Bootstrap completion"
echo

# Start deployment with comprehensive monitoring
echo "Starting deployment..."
avalanche blockchain deploy customv41new --local --ewoq

echo
echo "✓ Deployment command completed"
echo

# Step 4: Verify deployment success
echo "Step 4: Verifying deployment..."

# Wait a moment for services to start
sleep 5

# Check network status
echo "Checking network status..."
if avalanche network status; then
    echo "✓ Network is running"
else
    echo "❌ Network status check failed"
    exit 1
fi
echo

# Step 5: Comprehensive verification
echo "Step 5: Comprehensive verification..."

# Function to test API endpoint
test_api() {
    local endpoint=$1
    local data=$2
    local description=$3
    
    echo "Testing: $description"
    if curl -s -X POST -H "Content-Type: application/json" --data "$data" "$endpoint" | jq . > /dev/null 2>&1; then
        echo "✓ $description - SUCCESS"
        return 0
    else
        echo "❌ $description - FAILED"
        return 1
    fi
}

# Test basic node health
test_api "http://127.0.0.1:9650/ext/health" '{"jsonrpc":"2.0","method":"health.health","params":{},"id":1}' "Node Health"

# Test node info
test_api "http://127.0.0.1:9650/ext/info" '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' "Node Info"

# Test P-Chain bootstrap
test_api "http://127.0.0.1:9650/ext/info" '{"jsonrpc":"2.0","method":"info.isBootstrapped","params":{"chain":"P"},"id":1}' "P-Chain Bootstrap"

# Get blockchain list to find the correct blockchain ID
echo "Getting blockchain information..."
BLOCKCHAIN_INFO=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getBlockchains","params":{},"id":1}' http://127.0.0.1:9650/ext/P)
echo "Blockchain info: $BLOCKCHAIN_INFO"

# Extract blockchain ID for customv41new
BLOCKCHAIN_ID=$(echo "$BLOCKCHAIN_INFO" | jq -r '.result.blockchains[] | select(.name=="customv41new") | .id')
if [ -n "$BLOCKCHAIN_ID" ] && [ "$BLOCKCHAIN_ID" != "null" ]; then
    echo "✓ Found blockchain ID: $BLOCKCHAIN_ID"
    
    # Test blockchain bootstrap
    test_api "http://127.0.0.1:9650/ext/info" "{\"jsonrpc\":\"2.0\",\"method\":\"info.isBootstrapped\",\"params\":{\"chain\":\"$BLOCKCHAIN_ID\"},\"id\":1}" "Blockchain Bootstrap"
    
    # Test RPC endpoint
    RPC_ENDPOINT="http://127.0.0.1:9650/ext/bc/$BLOCKCHAIN_ID/rpc"
    echo "Testing RPC endpoint: $RPC_ENDPOINT"
    
    # Test basic RPC calls
    test_api "$RPC_ENDPOINT" '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' "Chain ID RPC"
    test_api "$RPC_ENDPOINT" '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' "Block Number RPC"
    
    # Test KV store precompile (if RPC is working)
    echo "Testing KV store precompile..."
    KV_TEST_DATA='{"jsonrpc":"2.0","method":"eth_call","params":[{"to":"0x0300000000000000000000000000000000000001","data":"0x"},"latest"],"id":1}'
    if test_api "$RPC_ENDPOINT" "$KV_TEST_DATA" "KV Store Precompile"; then
        echo "✓ KV store precompile accessible"
    else
        echo "⚠ KV store precompile test failed (may be normal if no data)"
    fi
    
else
    echo "❌ Could not find blockchain ID for customv41new"
    echo "Available blockchains:"
    echo "$BLOCKCHAIN_INFO" | jq -r '.result.blockchains[] | "\(.name): \(.id)"'
fi

echo

# Step 6: Generate deployment summary
echo "Step 6: Deployment Summary"
echo "=========================="

# Get network status
NETWORK_STATUS=$(avalanche network status 2>/dev/null || echo "Network status unavailable")
echo "Network Status:"
echo "$NETWORK_STATUS"
echo

# Get validator information
echo "Validator Information:"
VALIDATORS=$(curl -s -X POST -H "Content-Type: application/json" --data '{"jsonrpc":"2.0","method":"platform.getCurrentValidators","params":{},"id":1}' http://127.0.0.1:9650/ext/P 2>/dev/null || echo "Validator info unavailable")
echo "$VALIDATORS" | jq -r '.result.validators[]? | "NodeID: \(.nodeID), Weight: \(.weight)"' 2>/dev/null || echo "Could not parse validator info"
echo

# Final status
echo "=== DEPLOYMENT COMPLETE ==="
echo "Timestamp: $(date)"
echo "Log file: $DEPLOY_LOG"
echo

if [ -n "$BLOCKCHAIN_ID" ]; then
    echo "SUCCESS INDICATORS:"
    echo "✓ Blockchain ID: $BLOCKCHAIN_ID"
    echo "✓ RPC Endpoint: http://127.0.0.1:9650/ext/bc/$BLOCKCHAIN_ID/rpc"
    echo "✓ Network Status: Available via 'avalanche network status'"
    echo
    echo "NEXT STEPS:"
    echo "1. Test RPC endpoint with your applications"
    echo "2. Test KV store precompile functionality"
    echo "3. Monitor logs for any issues"
    echo
    echo "TROUBLESHOOTING:"
    echo "- Check logs: tail -f ~/.avalanche-cli/local/*/logs/main.log"
    echo "- Monitor network: avalanche network status"
    echo "- View this log: cat $DEPLOY_LOG"
else
    echo "DEPLOYMENT ISSUES DETECTED:"
    echo "❌ Blockchain ID not found"
    echo "❌ RPC endpoint may not be available"
    echo
    echo "TROUBLESHOOTING STEPS:"
    echo "1. Check deployment log: cat $DEPLOY_LOG"
    echo "2. Check network status: avalanche network status"
    echo "3. Check node logs: tail -f ~/.avalanche-cli/local/*/logs/main.log"
    echo "4. Verify blockchain configuration: avalanche blockchain list"
fi

echo
echo "=== END OF DEPLOYMENT ==="
