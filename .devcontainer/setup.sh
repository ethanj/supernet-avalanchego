#!/bin/bash

# SuperNet Development Container Setup Script
# This script runs after the devcontainer is created

set -e

echo "🚀 Setting up SuperNet development environment..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Install pnpm for Node.js tooling
echo -e "${BLUE}Installing pnpm...${NC}"
npm install -g pnpm@8.10.0

# Set up pre-commit hooks
echo -e "${BLUE}Setting up pre-commit hooks...${NC}"
if [ -f ".pre-commit-config.yaml" ]; then
    pre-commit install
    echo -e "${GREEN}✓ Pre-commit hooks installed${NC}"
else
    echo -e "${YELLOW}⚠ No .pre-commit-config.yaml found${NC}"
fi

# Initialize Go modules if needed
echo -e "${BLUE}Initializing Go modules...${NC}"
if [ -d "core/avalanchego" ] && [ -f "core/avalanchego/go.mod" ]; then
    cd core/avalanchego
    go mod download
    go mod tidy
    cd ../..
    echo -e "${GREEN}✓ AvalancheGo dependencies ready${NC}"
fi

if [ -d "core/subnet-evm" ] && [ -f "core/subnet-evm/go.mod" ]; then
    cd core/subnet-evm
    go mod download
    go mod tidy
    cd ../..
    echo -e "${GREEN}✓ Subnet-EVM dependencies ready${NC}"
fi

# Set up tooling workspace
echo -e "${BLUE}Setting up tooling workspace...${NC}"
if [ -f "tooling/package.json" ]; then
    cd tooling
    pnpm install
    cd ..
    echo -e "${GREEN}✓ Tooling dependencies installed${NC}"
fi

# Create build directory
echo -e "${BLUE}Creating build directory...${NC}"
mkdir -p build
echo -e "${GREEN}✓ Build directory created${NC}"

# Set up git configuration for container
echo -e "${BLUE}Configuring git...${NC}"
git config --global --add safe.directory /workspace
git config --global init.defaultBranch main
echo -e "${GREEN}✓ Git configured${NC}"

# Install additional Go tools
echo -e "${BLUE}Installing Go development tools...${NC}"
go install github.com/ethereum/go-ethereum/cmd/abigen@latest
go install github.com/go-delve/delve/cmd/dlv@latest
go install golang.org/x/tools/cmd/goimports@latest
go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest
echo -e "${GREEN}✓ Go tools installed${NC}"

# Verify installations
echo -e "${BLUE}Verifying installations...${NC}"
echo -e "${YELLOW}Go version:${NC} $(go version)"
echo -e "${YELLOW}Node version:${NC} $(node --version)"
echo -e "${YELLOW}pnpm version:${NC} $(pnpm --version)"
echo -e "${YELLOW}Docker version:${NC} $(docker --version)"

# Display helpful information
echo -e "\n${GREEN}🎉 SuperNet development environment is ready!${NC}"
echo -e "\n${BLUE}Quick start commands:${NC}"
echo -e "  ${YELLOW}Build core components:${NC} cd core && ./scripts/build_local.sh"
echo -e "  ${YELLOW}Run tests:${NC} go test -v ./..."
echo -e "  ${YELLOW}Start LocalNet:${NC} docker-compose -f ops/compose/localnet.yaml up -d"
echo -e "  ${YELLOW}Start tooling:${NC} docker-compose -f ops/compose/tooling.yaml up -d"
echo -e "\n${BLUE}Useful ports:${NC}"
echo -e "  ${YELLOW}9650:${NC} AvalancheGo RPC"
echo -e "  ${YELLOW}3000:${NC} Faucet"
echo -e "  ${YELLOW}4000:${NC} Block Explorer"
echo -e "  ${YELLOW}3001:${NC} Grafana"
echo -e "\n${GREEN}Happy coding! 🚀${NC}"
