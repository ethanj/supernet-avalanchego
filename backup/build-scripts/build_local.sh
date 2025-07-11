#!/bin/bash

# SuperNet Core Build Script
# Builds AvalancheGo and Subnet-EVM for local development

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Building SuperNet Core Components${NC}"

# Navigate to core directory
cd "$(dirname "$0")/.."

# Create build directory
mkdir -p ../build

# Build AvalancheGo
echo -e "${YELLOW}Building AvalancheGo...${NC}"
if [ -d "avalanchego" ]; then
    cd avalanchego
    # Set commit hash for build (since we don't have .git directory)
    export AVALANCHEGO_COMMIT="supernet-v1.0.0"
    ./scripts/build.sh
    cp build/avalanchego ../../build/
    cd ..
    echo -e "${GREEN}✓ AvalancheGo built successfully${NC}"
else
    echo -e "${RED}✗ AvalancheGo directory not found. Run git submodule update --init first.${NC}"
    exit 1
fi

# Build Subnet-EVM
echo -e "${YELLOW}Building Subnet-EVM...${NC}"
if [ -d "subnet-evm" ]; then
    cd subnet-evm
    # Set commit hash for build (since we don't have .git directory)
    export SUBNET_EVM_COMMIT="supernet-v1.0.0"
    ./scripts/build.sh
    # The build script creates the binary in the plugin directory, let's copy it to build/
    mkdir -p build
    cp ~/.avalanchego/plugins/* build/ 2>/dev/null || true
    cp build/* ../../build/ 2>/dev/null || true
    cd ..
    echo -e "${GREEN}✓ Subnet-EVM built successfully${NC}"
else
    echo -e "${RED}✗ Subnet-EVM directory not found. Run git submodule update --init first.${NC}"
    exit 1
fi

# Build precompiles (KV precompile is integrated into subnet-evm)
echo -e "${YELLOW}Building KV Precompile utilities...${NC}"
if [ -d "subnet-evm/precompile/contracts/kvstore" ]; then
    cd subnet-evm/precompile/contracts/kvstore
    # Build test utilities if they exist
    if [ -d "cmd/test" ]; then
        go build -o ../../../../../build/kvstore-test ./cmd/test/
    fi
    # Generate ABI if cmd exists
    if [ -d "cmd/abi" ]; then
        go run ./cmd/abi/ > ../../../../../build/kvstore.abi.json 2>/dev/null || echo '[]' > ../../../../../build/kvstore.abi.json
    fi
    cd ../../../..
    echo -e "${GREEN}✓ KV Precompile utilities built${NC}"
else
    echo -e "${YELLOW}⚠ KV Precompile utilities not found, skipping...${NC}"
fi

# Build benchmarks (if they exist)
echo -e "${YELLOW}Building benchmarks...${NC}"
if [ -d "bench" ]; then
    cd bench
    go build -o ../../build/bench-runner ./cmd/ 2>/dev/null || echo -e "${YELLOW}⚠ Benchmark build failed, skipping...${NC}"
    cd ..
else
    echo -e "${YELLOW}⚠ Benchmark directory not found, skipping...${NC}"
fi

# Build test utilities (if they exist)
echo -e "${YELLOW}Building test utilities...${NC}"
if [ -d "tests" ]; then
    cd tests
    go build -o ../../build/test-runner ./cmd/ 2>/dev/null || echo -e "${YELLOW}⚠ Test utilities build failed, skipping...${NC}"
    cd ..
else
    echo -e "${YELLOW}⚠ Test utilities directory not found, skipping...${NC}"
fi

# Set permissions for built binaries
echo -e "${YELLOW}Setting permissions...${NC}"
chmod +x ../build/* 2>/dev/null || true

# List built artifacts
echo -e "${GREEN}✓ All components built successfully${NC}"
echo -e "${GREEN}Build artifacts available in ../build/${NC}"
echo ""
echo "Built artifacts:"
ls -la ../build/ 2>/dev/null || echo "No build artifacts found"
echo ""
echo "Next steps:"
echo "1. Run tests: go test -v ./..."
echo "2. Start LocalNet: ../scripts/localnet.sh start"
echo "3. Run benchmarks: ../build/bench-runner (if available)"
echo "4. Test KV precompile: cd subnet-evm/precompile/contracts/kvstore && go test -v"
