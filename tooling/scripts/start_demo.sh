#!/bin/bash

# SuperNet Demo Stack Startup Script
# Starts LocalNet + complete tooling stack for demonstration

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Starting SuperNet Demo Stack${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "${RED}✗ Docker is not installed${NC}"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}✗ Docker Compose is not installed${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Prerequisites checked${NC}"

# Navigate to project root
cd "$(dirname "$0")/../.."

# Build core components if not already built
if [ ! -f "build/avalanchego" ]; then
    echo -e "${YELLOW}Building core components...${NC}"
    cd core && ./scripts/build_local.sh && cd ..
fi

# Stop any existing services
echo -e "${YELLOW}Stopping existing services...${NC}"
docker-compose -f ops/compose/localnet.yaml down 2>/dev/null || true
docker-compose -f ops/compose/tooling.yaml down 2>/dev/null || true
docker-compose -f tooling/explorer/docker-compose.yml down 2>/dev/null || true

# Start LocalNet
echo -e "${YELLOW}Starting LocalNet (5 validators)...${NC}"
docker-compose -f ops/compose/localnet.yaml up -d

# Wait for network to be ready
echo -e "${YELLOW}Waiting for network startup...${NC}"
timeout 120 bash -c '
while ! curl -s -X POST --data "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"eth_chainId\",\"params\":[]}" -H "Content-Type: application/json" http://localhost:9650/ext/bc/C/rpc > /dev/null 2>&1; do
    echo -n "."
    sleep 2
done
'

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ LocalNet is ready${NC}"
else
    echo -e "${RED}✗ LocalNet failed to start${NC}"
    exit 1
fi

# Start tooling stack
echo -e "${YELLOW}Starting tooling stack...${NC}"
docker-compose -f ops/compose/tooling.yaml up -d

# Start explorer
echo -e "${YELLOW}Starting block explorer...${NC}"
cd tooling/explorer && docker-compose up -d && cd ../..

# Wait for services to be ready
echo -e "${YELLOW}Waiting for services to be ready...${NC}"
sleep 10

# Health checks
echo -e "${YELLOW}Running health checks...${NC}"

# Check RPC
if curl -s -X POST --data '{"jsonrpc":"2.0","id":1,"method":"eth_chainId","params":[]}' -H 'Content-Type: application/json' http://localhost:9650/ext/bc/C/rpc > /dev/null; then
    echo -e "${GREEN}✓ RPC endpoint healthy${NC}"
else
    echo -e "${RED}✗ RPC endpoint not responding${NC}"
fi

# Check faucet
if curl -s -f http://localhost:3000/health > /dev/null; then
    echo -e "${GREEN}✓ Faucet service healthy${NC}"
else
    echo -e "${YELLOW}⚠ Faucet service not ready yet${NC}"
fi

# Check explorer (may take longer to start)
if curl -s -f http://localhost:4000/api/v1/health > /dev/null; then
    echo -e "${GREEN}✓ Block explorer healthy${NC}"
else
    echo -e "${YELLOW}⚠ Block explorer starting up (may take 2-3 minutes)${NC}"
fi

# Check Grafana
if curl -s -f http://localhost:3001/api/health > /dev/null; then
    echo -e "${GREEN}✓ Grafana healthy${NC}"
else
    echo -e "${YELLOW}⚠ Grafana not ready yet${NC}"
fi

echo ""
echo -e "${GREEN}🎉 SuperNet Demo Stack Started!${NC}"
echo ""
echo -e "${BLUE}Available Services:${NC}"
echo "  📡 RPC Endpoint:    http://localhost:9650/ext/bc/C/rpc"
echo "  💰 Faucet:         http://localhost:3000"
echo "  🔍 Block Explorer:  http://localhost:4000"
echo "  📊 Grafana:        http://localhost:3001 (admin/admin)"
echo "  🔗 Chain ID:       99999"
echo ""
echo -e "${BLUE}Quick Commands:${NC}"
echo "  • Get test tokens:  curl -X POST http://localhost:3000/drip -d '{\"address\":\"0x...\"}' -H 'Content-Type: application/json'"
echo "  • Check balance:    curl -X POST http://localhost:9650/ext/bc/C/rpc -d '{\"jsonrpc\":\"2.0\",\"method\":\"eth_getBalance\",\"params\":[\"0x...\",\"latest\"],\"id\":1}' -H 'Content-Type: application/json'"
echo "  • View logs:        docker-compose -f ops/compose/localnet.yaml logs -f"
echo "  • Stop demo:        docker-compose -f ops/compose/localnet.yaml down && docker-compose -f ops/compose/tooling.yaml down"
echo ""
echo -e "${GREEN}Demo is ready for testing!${NC}"
