#!/bin/bash

# SuperNet Upstream Update Script
# Updates git subtrees from upstream Avalanche Labs repositories

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}SuperNet Upstream Update${NC}"
echo "========================="

# Navigate to repository root
cd "$(dirname "$0")/.."

# Function to update a subtree
update_subtree() {
    local name=$1
    local prefix=$2
    local remote_url=$3
    local branch=$4
    
    echo -e "\n${YELLOW}Updating $name...${NC}"
    
    # Fetch latest from upstream
    echo "Fetching from upstream..."
    cd "$prefix"
    git fetch upstream
    cd - > /dev/null
    
    # Update subtree
    echo "Updating subtree..."
    git subtree pull --prefix="$prefix" "$remote_url" "$branch" --squash
    
    echo -e "${GREEN}✓ $name updated successfully${NC}"
}

# Check if we're on the right branch
current_branch=$(git branch --show-current)
if [ "$current_branch" != "git-subtree-integration" ] && [ "$current_branch" != "main" ] && [ "$current_branch" != "master" ]; then
    echo -e "${YELLOW}⚠ Warning: You're on branch '$current_branch'. Consider switching to main/master branch.${NC}"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for uncommitted changes
if ! git diff-index --quiet HEAD --; then
    echo -e "${RED}✗ You have uncommitted changes. Please commit or stash them first.${NC}"
    exit 1
fi

echo "Current status: Clean working directory"

# Update avalanchego
update_subtree "AvalancheGo" "core/avalanchego" "https://github.com/ethanj/supernet-avalanchego.git" "master"

# Update subnet-evm
update_subtree "Subnet-EVM" "core/subnet-evm" "https://github.com/ethanj/supernet-subnet-evm.git" "master"

# Restore KV precompile if it was overwritten
echo -e "\n${YELLOW}Checking KV precompile...${NC}"
if [ ! -f "core/subnet-evm/precompile/contracts/kvstore/contract.go" ]; then
    echo "KV precompile missing, restoring from backup..."
    mkdir -p core/subnet-evm/precompile/contracts/kvstore
    cp -r backup/kvstore-precompile/* core/subnet-evm/precompile/contracts/kvstore/
    
    # Re-register in registry
    if ! grep -q "kvstore" core/subnet-evm/precompile/registry/registry.go; then
        sed -i.bak '/_ "github.com\/ava-labs\/subnet-evm\/precompile\/contracts\/warp"/a\
\
	_ "github.com/ava-labs/subnet-evm/precompile/contracts/kvstore"' core/subnet-evm/precompile/registry/registry.go
        rm -f core/subnet-evm/precompile/registry/registry.go.bak
    fi
    
    echo -e "${GREEN}✓ KV precompile restored${NC}"
else
    echo -e "${GREEN}✓ KV precompile is present${NC}"
fi

# Test build
echo -e "\n${YELLOW}Testing build...${NC}"
cd core
if ./scripts/build_local.sh > /tmp/build_test.log 2>&1; then
    echo -e "${GREEN}✓ Build test successful${NC}"
else
    echo -e "${RED}✗ Build test failed${NC}"
    echo "Build log:"
    cat /tmp/build_test.log
    exit 1
fi
cd ..

# Test KV precompile
echo -e "\n${YELLOW}Testing KV precompile...${NC}"
cd core/subnet-evm/precompile/contracts/kvstore
if go test -v -run "TestKVStore_Set" > /tmp/kvstore_test.log 2>&1; then
    echo -e "${GREEN}✓ KV precompile tests passed${NC}"
else
    echo -e "${RED}✗ KV precompile tests failed${NC}"
    echo "Test log:"
    cat /tmp/kvstore_test.log
    exit 1
fi
cd ../../../../..

echo -e "\n${BLUE}Update Summary${NC}"
echo "=============="
echo -e "${GREEN}✓ AvalancheGo updated from upstream${NC}"
echo -e "${GREEN}✓ Subnet-EVM updated from upstream${NC}"
echo -e "${GREEN}✓ KV precompile preserved/restored${NC}"
echo -e "${GREEN}✓ Build test passed${NC}"
echo -e "${GREEN}✓ KV precompile tests passed${NC}"

echo -e "\n${YELLOW}Next steps:${NC}"
echo "1. Review changes: git diff HEAD~2"
echo "2. Test thoroughly: ./scripts/localnet.sh start"
echo "3. Commit changes: git add -A && git commit -m 'Update upstream dependencies'"
echo "4. Push to remote: git push origin <branch>"

echo -e "\n${GREEN}🎉 Upstream update completed successfully!${NC}"

# Cleanup
rm -f /tmp/build_test.log /tmp/kvstore_test.log
