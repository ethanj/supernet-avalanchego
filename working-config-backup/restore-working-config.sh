#!/bin/bash

# Restore Working Configuration Script
# This script restores the working configuration from fixit-augment-attempt branch
# to make any branch work with the custom VM and KV store precompile

set -e

echo "🔧 Restoring working configuration..."

# Get the script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

echo "📁 Script directory: $SCRIPT_DIR"
echo "📁 Repository root: $REPO_ROOT"

# Step 1: Copy environment configuration
echo "1️⃣ Copying .envrc environment configuration..."
cp "$SCRIPT_DIR/.envrc" "$REPO_ROOT/.envrc"
echo "   ✅ .envrc copied"

# Step 2: Set up subnet-evm to working commit
echo "2️⃣ Setting up subnet-evm to working commit..."
cd "$REPO_ROOT/core/subnet-evm"

# Get the working commit hash
WORKING_COMMIT=$(cat "$SCRIPT_DIR/subnet-evm-commit.txt")
echo "   📝 Working commit: $WORKING_COMMIT"

# Checkout the working commit
git checkout "$WORKING_COMMIT"
echo "   ✅ Checked out working commit"

# Copy working go.mod and go.sum
cp "$SCRIPT_DIR/subnet-evm-go.mod" go.mod
cp "$SCRIPT_DIR/subnet-evm-go.sum" go.sum
echo "   ✅ Go dependencies restored"

# Step 3: Copy working VM binary
echo "3️⃣ Copying working VM binary..."
cd "$REPO_ROOT"
cp "$SCRIPT_DIR/custom_vm_working.bin" "build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei"
echo "   ✅ Working VM binary copied to build/plugins/"

# Step 4: Clean conflicting VM binaries
echo "4️⃣ Cleaning conflicting VM binaries..."
cd "$REPO_ROOT/build/plugins"
rm -f supernet-vm supernet-vm-fresh
echo "   ✅ Conflicting VM binaries removed"

# Step 5: Load environment
echo "5️⃣ Loading environment..."
cd "$REPO_ROOT"
if command -v direnv >/dev/null 2>&1; then
    direnv allow
    echo "   ✅ Environment loaded with direnv"
else
    echo "   ⚠️  direnv not found, you may need to source .envrc manually"
fi

echo ""
echo "🎉 Working configuration restored successfully!"
echo ""
echo "📋 Next steps:"
echo "   1. Run: avalanche network clean"
echo "   2. Run: avalanche network start --avalanchego-version v1.13.2"
echo "   3. Run: avalanche blockchain deploy customv41new --local --ewoq"
echo ""
echo "🔍 Expected results:"
echo "   ✅ ConvertSubnetToL1Tx should complete 100%"
echo "   ✅ Bootstrap should complete in seconds"
echo "   ✅ RPC endpoint should be accessible"
echo "   ✅ KV store precompile should be available at 0x0300000000000000000000000000000000000001"
echo ""
