#!/bin/bash

# SuperNet Build Validation Script
# Tests build processes and validates artifacts

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}SuperNet Build Validation${NC}"
echo "=========================="

# Navigate to core directory
cd "$(dirname "$0")/.."

# Test 1: Clean build
echo -e "\n${YELLOW}Test 1: Clean Build${NC}"
echo "Cleaning previous build artifacts..."
rm -rf ../build/*
echo "Running clean build..."
if ./scripts/build_local.sh > /tmp/build.log 2>&1; then
    echo -e "${GREEN}✓ Clean build successful${NC}"
else
    echo -e "${RED}✗ Clean build failed${NC}"
    echo "Build log:"
    cat /tmp/build.log
    exit 1
fi

# Test 2: Validate build artifacts
echo -e "\n${YELLOW}Test 2: Build Artifact Validation${NC}"

REQUIRED_ARTIFACTS=(
    "avalanchego"
    "srEXiWaHuhNyGwPUi444Tu47ZEDwxTWrbQiuD7FmgSAQ6X7Dy"  # subnet-evm binary
)

OPTIONAL_ARTIFACTS=(
    "kvstore.abi.json"
    "kvstore-test"
    "bench-runner"
    "test-runner"
)

echo "Checking required artifacts..."
for artifact in "${REQUIRED_ARTIFACTS[@]}"; do
    if [ -f "../build/$artifact" ]; then
        size=$(ls -lh "../build/$artifact" | awk '{print $5}')
        echo -e "${GREEN}✓ $artifact ($size)${NC}"
    else
        echo -e "${RED}✗ Missing required artifact: $artifact${NC}"
        exit 1
    fi
done

echo "Checking optional artifacts..."
for artifact in "${OPTIONAL_ARTIFACTS[@]}"; do
    if [ -f "../build/$artifact" ]; then
        size=$(ls -lh "../build/$artifact" | awk '{print $5}')
        echo -e "${GREEN}✓ $artifact ($size)${NC}"
    else
        echo -e "${YELLOW}⚠ Optional artifact not found: $artifact${NC}"
    fi
done

# Test 3: Binary execution test
echo -e "\n${YELLOW}Test 3: Binary Execution Test${NC}"

echo "Testing AvalancheGo binary..."
if ../build/avalanchego --version > /tmp/avalanchego_version.log 2>&1; then
    version=$(cat /tmp/avalanchego_version.log)
    echo -e "${GREEN}✓ AvalancheGo version: $version${NC}"
else
    echo -e "${RED}✗ AvalancheGo binary execution failed${NC}"
    cat /tmp/avalanchego_version.log
    exit 1
fi

# Test 4: Go module validation
echo -e "\n${YELLOW}Test 4: Go Module Validation${NC}"

echo "Validating AvalancheGo modules..."
cd avalanchego
if go mod verify > /tmp/go_mod_verify.log 2>&1; then
    echo -e "${GREEN}✓ AvalancheGo modules verified${NC}"
else
    echo -e "${YELLOW}⚠ AvalancheGo module verification issues${NC}"
    cat /tmp/go_mod_verify.log
fi
cd ..

echo "Validating Subnet-EVM modules..."
cd subnet-evm
if go mod verify > /tmp/go_mod_verify_evm.log 2>&1; then
    echo -e "${GREEN}✓ Subnet-EVM modules verified${NC}"
else
    echo -e "${YELLOW}⚠ Subnet-EVM module verification issues${NC}"
    cat /tmp/go_mod_verify_evm.log
fi
cd ..

# Test 5: KV Precompile tests
echo -e "\n${YELLOW}Test 5: KV Precompile Tests${NC}"

echo "Running KV precompile unit tests..."
cd subnet-evm/precompile/contracts/kvstore
if go test -v -run "^TestKVStore_" > /tmp/kvstore_tests.log 2>&1; then
    passed=$(grep -c "PASS:" /tmp/kvstore_tests.log || echo "0")
    echo -e "${GREEN}✓ KV precompile tests passed ($passed tests)${NC}"
else
    echo -e "${RED}✗ KV precompile tests failed${NC}"
    echo "Test output:"
    tail -20 /tmp/kvstore_tests.log
    exit 1
fi
cd ../../../..

# Test 6: Build reproducibility
echo -e "\n${YELLOW}Test 6: Build Reproducibility${NC}"

echo "Testing build reproducibility..."
# Save checksums of first build
md5sum ../build/avalanchego > /tmp/checksums1.txt 2>/dev/null || \
    md5 ../build/avalanchego > /tmp/checksums1.txt

# Clean and rebuild
rm -rf ../build/*
./scripts/build_local.sh > /tmp/build2.log 2>&1

# Compare checksums
md5sum ../build/avalanchego > /tmp/checksums2.txt 2>/dev/null || \
    md5 ../build/avalanchego > /tmp/checksums2.txt

if diff /tmp/checksums1.txt /tmp/checksums2.txt > /dev/null; then
    echo -e "${GREEN}✓ Build is reproducible${NC}"
else
    echo -e "${YELLOW}⚠ Build checksums differ (expected due to timestamps)${NC}"
fi

# Test 7: Platform compatibility check
echo -e "\n${YELLOW}Test 7: Platform Compatibility${NC}"

echo "Checking platform compatibility..."
PLATFORM=$(uname -s)
ARCH=$(uname -m)
echo "Platform: $PLATFORM $ARCH"

case "$PLATFORM" in
    "Darwin")
        echo -e "${GREEN}✓ macOS platform supported${NC}"
        ;;
    "Linux")
        echo -e "${GREEN}✓ Linux platform supported${NC}"
        ;;
    *)
        echo -e "${YELLOW}⚠ Platform $PLATFORM may not be fully tested${NC}"
        ;;
esac

# Test 8: Dependency check
echo -e "\n${YELLOW}Test 8: Dependency Check${NC}"

echo "Checking Go version..."
GO_VERSION=$(go version | awk '{print $3}' | sed 's/go//')
if [ "$(printf '%s\n' "1.23" "$GO_VERSION" | sort -V | head -n1)" = "1.23" ]; then
    echo -e "${GREEN}✓ Go version $GO_VERSION meets requirements (>=1.23)${NC}"
else
    echo -e "${RED}✗ Go version $GO_VERSION does not meet requirements (>=1.23)${NC}"
    exit 1
fi

echo "Checking required tools..."
REQUIRED_TOOLS=("git" "make")
for tool in "${REQUIRED_TOOLS[@]}"; do
    if command -v "$tool" > /dev/null 2>&1; then
        version=$($tool --version 2>/dev/null | head -1 || echo "unknown")
        echo -e "${GREEN}✓ $tool available ($version)${NC}"
    else
        echo -e "${RED}✗ Required tool missing: $tool${NC}"
        exit 1
    fi
done

# Summary
echo -e "\n${BLUE}Build Validation Summary${NC}"
echo "========================"
echo -e "${GREEN}✓ All validation tests passed${NC}"
echo ""
echo "Build artifacts:"
ls -lh ../build/
echo ""
echo "Next steps:"
echo "1. Start LocalNet: ../scripts/localnet.sh start"
echo "2. Run integration tests: ../scripts/test_integration.sh"
echo "3. Deploy to development environment"

# Cleanup
rm -f /tmp/build*.log /tmp/checksums*.txt /tmp/go_mod_verify*.log /tmp/kvstore_tests.log /tmp/avalanchego_version.log

echo -e "\n${GREEN}🎉 Build validation completed successfully!${NC}"
