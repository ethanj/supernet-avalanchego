#!/bin/bash

# SuperNet KV Precompile ABI and Go Bindings Generator
# This script generates Go bindings from the KV precompile ABI

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔧 Generating KV Precompile ABI and Go bindings...${NC}"

# Check if we're in the right directory
if [ ! -f "core/subnet-evm/precompile/contracts/kvstore/contract.abi" ]; then
    echo -e "${RED}❌ Error: KV precompile ABI not found. Please run from repository root.${NC}"
    exit 1
fi

# Create build directory if it doesn't exist
mkdir -p build

# Copy ABI to build directory
echo -e "${YELLOW}📋 Copying ABI to build directory...${NC}"
cp core/subnet-evm/precompile/contracts/kvstore/contract.abi build/kvstore.abi.json

# Check if abigen is available
if ! command -v abigen &> /dev/null; then
    echo -e "${YELLOW}⚠️  abigen not found. Installing...${NC}"
    
    # Try to install abigen
    if command -v go &> /dev/null; then
        echo -e "${BLUE}Installing abigen via go install...${NC}"
        go install github.com/ethereum/go-ethereum/cmd/abigen@latest
        
        # Add GOPATH/bin to PATH if not already there
        export PATH=$PATH:$(go env GOPATH)/bin
    else
        echo -e "${RED}❌ Error: Go not found. Please install Go first.${NC}"
        exit 1
    fi
fi

# Verify abigen is now available
if ! command -v abigen &> /dev/null; then
    echo -e "${RED}❌ Error: abigen still not available after installation attempt.${NC}"
    echo -e "${YELLOW}Please install abigen manually:${NC}"
    echo -e "  go install github.com/ethereum/go-ethereum/cmd/abigen@latest"
    exit 1
fi

echo -e "${GREEN}✓ abigen found${NC}"

# Generate Go bindings
echo -e "${YELLOW}🔨 Generating Go bindings...${NC}"
abigen \
    --abi build/kvstore.abi.json \
    --pkg kvstore \
    --type KVStore \
    --out build/kvstore.go

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Go bindings generated successfully${NC}"
else
    echo -e "${RED}❌ Error generating Go bindings${NC}"
    exit 1
fi

# Generate TypeScript bindings for tooling
echo -e "${YELLOW}🔨 Generating TypeScript bindings...${NC}"

# Check if typechain is available
if command -v npx &> /dev/null; then
    # Create a temporary package.json for typechain
    cat > /tmp/typechain-package.json << EOF
{
  "name": "temp-typechain",
  "version": "1.0.0",
  "devDependencies": {
    "@typechain/ethers-v6": "^0.5.1",
    "typechain": "^8.3.2"
  }
}
EOF

    # Install typechain temporarily
    echo -e "${BLUE}Installing TypeScript binding generator...${NC}"
    cd /tmp
    npm install --package-lock-only --no-save --silent
    
    # Generate TypeScript bindings
    cd - > /dev/null
    npx --package=typechain --package=@typechain/ethers-v6 -- typechain \
        --target ethers-v6 \
        --out-dir build/types \
        build/kvstore.abi.json
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ TypeScript bindings generated successfully${NC}"
    else
        echo -e "${YELLOW}⚠️  TypeScript bindings generation failed (optional)${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  npm/npx not found. Skipping TypeScript bindings (optional)${NC}"
fi

# Create a summary file
echo -e "${YELLOW}📝 Creating bindings summary...${NC}"
cat > build/README.md << EOF
# SuperNet KV Precompile Bindings

This directory contains generated bindings for the SuperNet KV precompile.

## Files

- \`kvstore.abi.json\` - Contract ABI (Application Binary Interface)
- \`kvstore.go\` - Go language bindings
- \`types/\` - TypeScript bindings (if generated)

## Usage

### Go Bindings

\`\`\`go
import (
    "github.com/ava-labs/libevm/common"
    "github.com/ava-labs/libevm/ethclient"
    kvstore "path/to/build"
)

// Connect to the network
client, err := ethclient.Dial("http://localhost:9650/ext/bc/C/rpc")
if err != nil {
    log.Fatal(err)
}

// Create contract instance
contractAddr := common.HexToAddress("0x0300000000000000000000000000000000000001")
contract, err := kvstore.NewKVStore(contractAddr, client)
if err != nil {
    log.Fatal(err)
}

// Use the contract
key := [32]byte{1, 2, 3} // Your 32-byte key
value := []byte("Hello, World!")

tx, err := contract.Set(auth, key, value)
if err != nil {
    log.Fatal(err)
}
\`\`\`

### TypeScript Bindings

\`\`\`typescript
import { KVStore__factory } from './types';
import { ethers } from 'ethers';

const provider = new ethers.JsonRpcProvider('http://localhost:9650/ext/bc/C/rpc');
const contract = KVStore__factory.connect(
    '0x0300000000000000000000000000000000000001',
    provider
);

// Use the contract
const key = ethers.keccak256(ethers.toUtf8Bytes('mykey'));
const value = ethers.toUtf8Bytes('Hello, World!');

const tx = await contract.set(key, value);
await tx.wait();
\`\`\`

## Contract Address

The KV precompile is deployed at: \`0x0300000000000000000000000000000000000001\`

## Generated

Generated on: $(date)
Generator: scripts/generate-bindings.sh
EOF

echo -e "${GREEN}🎉 Bindings generation complete!${NC}"
echo -e "${BLUE}Files generated:${NC}"
echo -e "  📄 build/kvstore.abi.json"
echo -e "  🐹 build/kvstore.go"
if [ -d "build/types" ]; then
    echo -e "  📘 build/types/ (TypeScript)"
fi
echo -e "  📖 build/README.md"
echo -e ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Import the Go bindings in your application"
echo -e "  2. Use the ABI in your frontend/tooling"
echo -e "  3. Test the bindings with the smoke-deploy script"
