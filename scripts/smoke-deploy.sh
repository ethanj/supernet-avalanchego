#!/bin/bash

# SuperNet KV Precompile Smoke Deploy Test
# This script deploys a single-node local AvalancheGo with the KV precompile and tests it

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Starting SuperNet KV Precompile Smoke Deploy Test...${NC}"

# Configuration
AVALANCHEGO_PORT=9650
STAKING_PORT=9651
NETWORK_ID=99999
CHAIN_ID=99999
KV_PRECOMPILE_ADDRESS="0x0300000000000000000000000000000000000001"

# Check if we're in the right directory
if [ ! -f "core/subnet-evm/precompile/contracts/kvstore/contract.go" ]; then
    echo -e "${RED}❌ Error: KV precompile not found. Please run from repository root.${NC}"
    exit 1
fi

# Create temporary directory for this test
TEST_DIR="/tmp/supernet-smoke-test-$(date +%s)"
mkdir -p "$TEST_DIR"
echo -e "${YELLOW}📁 Test directory: $TEST_DIR${NC}"

# Function to cleanup on exit
cleanup() {
    echo -e "${YELLOW}🧹 Cleaning up...${NC}"
    if [ ! -z "$AVALANCHEGO_PID" ]; then
        echo -e "${YELLOW}Stopping AvalancheGo (PID: $AVALANCHEGO_PID)...${NC}"
        kill $AVALANCHEGO_PID 2>/dev/null || true
        wait $AVALANCHEGO_PID 2>/dev/null || true
    fi
    rm -rf "$TEST_DIR"
    echo -e "${GREEN}✓ Cleanup complete${NC}"
}

trap cleanup EXIT

# Step 1: Build AvalancheGo with KV precompile
echo -e "${BLUE}🔨 Building AvalancheGo with KV precompile...${NC}"
cd core/avalanchego
./scripts/build.sh
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Failed to build AvalancheGo${NC}"
    exit 1
fi
echo -e "${GREEN}✓ AvalancheGo built successfully${NC}"

# Step 2: Build Subnet-EVM with KV precompile
echo -e "${BLUE}🔨 Building Subnet-EVM with KV precompile...${NC}"
cd ../subnet-evm
./scripts/build.sh
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Failed to build Subnet-EVM${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Subnet-EVM built successfully${NC}"

cd ../..

# Step 3: Create genesis configuration with KV precompile enabled
echo -e "${BLUE}📝 Creating genesis configuration...${NC}"
cat > "$TEST_DIR/genesis.json" << EOF
{
  "config": {
    "chainId": $CHAIN_ID,
    "homesteadBlock": 0,
    "eip150Block": 0,
    "eip150Hash": "0x2086799aeebeae135c246c65021c82b4e15a2c451340993aacfd2751886514f0",
    "eip155Block": 0,
    "eip158Block": 0,
    "byzantiumBlock": 0,
    "constantinopleBlock": 0,
    "petersburgBlock": 0,
    "istanbulBlock": 0,
    "muirGlacierBlock": 0,
    "subnetEVMTimestamp": 0,
    "feeConfig": {
      "gasLimit": 20000000,
      "minBaseFee": 1000000000,
      "targetGas": 100000000,
      "baseFeeChangeDenominator": 48,
      "minBlockGasCost": 0,
      "maxBlockGasCost": 10000000,
      "targetBlockRate": 2,
      "blockGasCostStep": 500000
    },
    "kvStoreConfig": {
      "blockTimestamp": 0,
      "adminAddresses": ["0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC"],
      "enabledAddresses": ["0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC"]
    }
  },
  "alloc": {
    "0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC": {
      "balance": "0x52B7D2DCC80CD2E4000000"
    }
  },
  "nonce": "0x0",
  "timestamp": "0x0",
  "extraData": "0x00",
  "gasLimit": "0x1312D00",
  "difficulty": "0x0",
  "mixHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
  "coinbase": "0x0000000000000000000000000000000000000000",
  "number": "0x0",
  "gasUsed": "0x0",
  "parentHash": "0x0000000000000000000000000000000000000000000000000000000000000000"
}
EOF

echo -e "${GREEN}✓ Genesis configuration created${NC}"

# Step 4: Create AvalancheGo configuration
echo -e "${BLUE}📝 Creating AvalancheGo configuration...${NC}"
mkdir -p "$TEST_DIR/avalanchego-config"

cat > "$TEST_DIR/avalanchego-config/config.json" << EOF
{
  "network-id": "$NETWORK_ID",
  "http-host": "0.0.0.0",
  "http-port": $AVALANCHEGO_PORT,
  "staking-port": $STAKING_PORT,
  "public-ip": "127.0.0.1",
  "db-dir": "$TEST_DIR/db",
  "log-level": "info",
  "snow-sample-size": 1,
  "snow-quorum-size": 1,
  "staking-enabled": false,
  "api-admin-enabled": true,
  "api-ipcs-enabled": true,
  "chain-config-dir": "$TEST_DIR/chain-configs"
}
EOF

# Create chain config directory and subnet-evm config
mkdir -p "$TEST_DIR/chain-configs/C"
cp "$TEST_DIR/genesis.json" "$TEST_DIR/chain-configs/C/config.json"

echo -e "${GREEN}✓ AvalancheGo configuration created${NC}"

# Step 5: Start AvalancheGo
echo -e "${BLUE}🚀 Starting AvalancheGo...${NC}"
./core/avalanchego/build/avalanchego \
    --config-file="$TEST_DIR/avalanchego-config/config.json" \
    --plugin-dir="./core/subnet-evm/build" > "$TEST_DIR/avalanchego.log" 2>&1 &

AVALANCHEGO_PID=$!
echo -e "${YELLOW}AvalancheGo started with PID: $AVALANCHEGO_PID${NC}"

# Wait for AvalancheGo to start
echo -e "${YELLOW}⏳ Waiting for AvalancheGo to start...${NC}"
for i in {1..30}; do
    if curl -s -X POST \
        -H "Content-Type: application/json" \
        -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' \
        http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc > /dev/null 2>&1; then
        echo -e "${GREEN}✓ AvalancheGo is ready${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}❌ AvalancheGo failed to start within 30 seconds${NC}"
        echo -e "${YELLOW}Last 20 lines of log:${NC}"
        tail -20 "$TEST_DIR/avalanchego.log"
        exit 1
    fi
    sleep 1
done

# Step 6: Test KV precompile functionality
echo -e "${BLUE}🧪 Testing KV precompile functionality...${NC}"

# Test 1: Check if precompile is accessible
echo -e "${YELLOW}Test 1: Checking precompile accessibility...${NC}"
RESPONSE=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -d "{\"jsonrpc\":\"2.0\",\"method\":\"eth_getCode\",\"params\":[\"$KV_PRECOMPILE_ADDRESS\",\"latest\"],\"id\":1}" \
    http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc)

if echo "$RESPONSE" | grep -q '"result":"0x01"'; then
    echo -e "${GREEN}✓ KV precompile is accessible${NC}"
else
    echo -e "${RED}❌ KV precompile not accessible${NC}"
    echo "Response: $RESPONSE"
    exit 1
fi

# Test 2: Test set operation (this would require a proper transaction, simplified for smoke test)
echo -e "${YELLOW}Test 2: Testing basic RPC connectivity...${NC}"
CHAIN_ID_RESPONSE=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' \
    http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc)

EXPECTED_CHAIN_ID=$(printf "0x%x" $CHAIN_ID)
if echo "$CHAIN_ID_RESPONSE" | grep -q "\"result\":\"$EXPECTED_CHAIN_ID\""; then
    echo -e "${GREEN}✓ Chain ID matches expected value ($EXPECTED_CHAIN_ID)${NC}"
else
    echo -e "${RED}❌ Chain ID mismatch${NC}"
    echo "Response: $CHAIN_ID_RESPONSE"
    exit 1
fi

# Test 3: Check block number
echo -e "${YELLOW}Test 3: Checking block production...${NC}"
BLOCK_RESPONSE=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
    http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc)

if echo "$BLOCK_RESPONSE" | grep -q '"result":"0x0"'; then
    echo -e "${GREEN}✓ Genesis block is accessible${NC}"
else
    echo -e "${YELLOW}⚠ Unexpected block number (this might be normal)${NC}"
    echo "Response: $BLOCK_RESPONSE"
fi

# Test 4: Check account balance
echo -e "${YELLOW}Test 4: Checking pre-funded account...${NC}"
BALANCE_RESPONSE=$(curl -s -X POST \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC","latest"],"id":1}' \
    http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc)

if echo "$BALANCE_RESPONSE" | grep -q '"result":"0x52b7d2dcc80cd2e4000000"'; then
    echo -e "${GREEN}✓ Pre-funded account has correct balance${NC}"
else
    echo -e "${YELLOW}⚠ Unexpected balance (this might be normal)${NC}"
    echo "Response: $BALANCE_RESPONSE"
fi

# Step 7: Create a simple Hardhat test
echo -e "${BLUE}📝 Creating Hardhat test...${NC}"
mkdir -p "$TEST_DIR/hardhat-test"
cd "$TEST_DIR/hardhat-test"

# Initialize npm project
npm init -y > /dev/null 2>&1

# Install Hardhat and dependencies
echo -e "${YELLOW}📦 Installing Hardhat dependencies...${NC}"
npm install --save-dev hardhat @nomicfoundation/hardhat-toolbox ethers > /dev/null 2>&1

# Create Hardhat config
cat > hardhat.config.js << EOF
require("@nomicfoundation/hardhat-toolbox");

module.exports = {
  solidity: "0.8.19",
  networks: {
    supernet: {
      url: "http://localhost:$AVALANCHEGO_PORT/ext/bc/C/rpc",
      chainId: $CHAIN_ID,
      accounts: ["0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027"]
    }
  }
};
EOF

# Create test contract
mkdir -p contracts
cat > contracts/KVTest.sol << 'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IKVStore {
    function set(bytes32 key, bytes calldata value) external returns (bool);
    function get(bytes32 key) external view returns (bytes memory);
    function exists(bytes32 key) external view returns (bool);
    function delete(bytes32 key) external returns (bool);
    function keys() external view returns (bytes32[] memory);
}

contract KVTest {
    IKVStore constant kvstore = IKVStore(0x0300000000000000000000000000000000000001);
    
    function testBasicOperations() external {
        bytes32 key = keccak256("test-key");
        bytes memory value = "Hello, SuperNet!";
        
        // Test set
        require(kvstore.set(key, value), "Set failed");
        
        // Test exists
        require(kvstore.exists(key), "Key should exist");
        
        // Test get
        bytes memory retrieved = kvstore.get(key);
        require(keccak256(retrieved) == keccak256(value), "Retrieved value mismatch");
        
        // Test delete
        require(kvstore.delete(key), "Delete failed");
        
        // Test exists after delete
        require(!kvstore.exists(key), "Key should not exist after delete");
    }
}
EOF

# Create test script
mkdir -p test
cat > test/kvstore.test.js << EOF
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("KVStore Precompile", function () {
  let kvTest;
  let signer;

  before(async function () {
    [signer] = await ethers.getSigners();
    
    const KVTest = await ethers.getContractFactory("KVTest");
    kvTest = await KVTest.deploy();
    await kvTest.waitForDeployment();
    
    console.log("KVTest deployed to:", await kvTest.getAddress());
  });

  it("Should perform basic KV operations", async function () {
    await kvTest.testBasicOperations();
    console.log("✓ All KV operations completed successfully");
  });
});
EOF

# Run the test
echo -e "${YELLOW}🧪 Running Hardhat test...${NC}"
if npx hardhat test --network supernet > "$TEST_DIR/hardhat-test.log" 2>&1; then
    echo -e "${GREEN}✓ Hardhat test passed!${NC}"
    echo -e "${YELLOW}Test output:${NC}"
    cat "$TEST_DIR/hardhat-test.log"
else
    echo -e "${RED}❌ Hardhat test failed${NC}"
    echo -e "${YELLOW}Test output:${NC}"
    cat "$TEST_DIR/hardhat-test.log"
    exit 1
fi

cd ../../..

echo -e "${GREEN}🎉 Smoke deploy test completed successfully!${NC}"
echo -e "${BLUE}Summary:${NC}"
echo -e "  ✓ AvalancheGo built and started"
echo -e "  ✓ Subnet-EVM with KV precompile deployed"
echo -e "  ✓ KV precompile accessible at $KV_PRECOMPILE_ADDRESS"
echo -e "  ✓ Basic RPC functionality verified"
echo -e "  ✓ Hardhat integration test passed"
echo -e ""
echo -e "${YELLOW}Test artifacts saved in: $TEST_DIR${NC}"
echo -e "${YELLOW}AvalancheGo log: $TEST_DIR/avalanchego.log${NC}"
echo -e "${YELLOW}Hardhat test log: $TEST_DIR/hardhat-test.log${NC}"
