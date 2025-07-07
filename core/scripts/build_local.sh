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
    ./scripts/build.sh
    cp build/subnet-evm.so ../../build/
    cd ..
    echo -e "${GREEN}✓ Subnet-EVM built successfully${NC}"
else
    echo -e "${RED}✗ Subnet-EVM directory not found. Run git submodule update --init first.${NC}"
    exit 1
fi

# Build precompiles
echo -e "${YELLOW}Building KV Precompile...${NC}"
cd precompiles/kvstore
go build -o ../../../build/kvstore-test ./cmd/test/
cd ../..

# Generate ABI
echo -e "${YELLOW}Generating ABI files...${NC}"
cd precompiles/kvstore
go run ./cmd/abi/ > ../../../build/kvstore.abi.json
cd ../..

# Build benchmarks
echo -e "${YELLOW}Building benchmarks...${NC}"
cd bench
go build -o ../../build/bench-runner ./cmd/
cd ..

# Build test utilities
echo -e "${YELLOW}Building test utilities...${NC}"
cd tests
go build -o ../../build/test-runner ./cmd/
cd ..

# Set permissions
chmod +x ../build/avalanchego
chmod +x ../build/bench-runner
chmod +x ../build/test-runner

echo -e "${GREEN}✓ All components built successfully${NC}"
echo -e "${GREEN}Build artifacts available in ../build/${NC}"
echo ""
echo "Next steps:"
echo "1. Run tests: go test -v ./..."
echo "2. Start LocalNet: docker-compose -f ../ops/compose/localnet.yaml up -d"
echo "3. Run benchmarks: ../build/bench-runner"
