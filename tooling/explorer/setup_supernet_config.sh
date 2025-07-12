#!/bin/bash
# SuperNet Blockscout Configuration Setup

set -e

echo "🔧 Setting up SuperNet Blockscout configuration..."

# Ensure custom CSS is loaded
if [ -f "/app/apps/block_scout_web/assets/css/custom.css" ]; then
    echo "✅ Custom CSS found"
else
    echo "❌ Custom CSS not found"
    exit 1
fi

# Ensure custom JavaScript is loaded
if [ -f "/app/apps/block_scout_web/assets/js/kv_precompile.js" ]; then
    echo "✅ KV Precompile JavaScript found"
else
    echo "❌ KV Precompile JavaScript not found"
    exit 1
fi

# Ensure logos are in place
if [ -d "/app/apps/block_scout_web/priv/static/images/" ]; then
    echo "✅ Images directory found"
else
    echo "❌ Images directory not found"
    exit 1
fi

# Create KV precompile contract info if it doesn't exist
mkdir -p /app/apps/block_scout_web/priv/static/contracts/
cat > /app/apps/block_scout_web/priv/static/contracts/kv_precompile.json << 'EOL'
{
  "address": "0x0300000000000000000000000000000000000001",
  "name": "KV Precompile",
  "description": "SuperNet Key-Value storage precompile contract",
  "functions": [
    {
      "name": "set",
      "signature": "set(bytes32,bytes)",
      "description": "Store a value for a key"
    },
    {
      "name": "get",
      "signature": "get(bytes32)",
      "description": "Retrieve a value by key"
    },
    {
      "name": "exists",
      "signature": "exists(bytes32)",
      "description": "Check if a key exists"
    },
    {
      "name": "delete",
      "signature": "delete(bytes32)",
      "description": "Delete a key-value pair"
    },
    {
      "name": "keys",
      "signature": "keys()",
      "description": "Get all stored keys"
    }
  ],
  "events": [
    {
      "name": "KeySet",
      "signature": "KeySet(bytes32,bytes32,address)",
      "description": "Emitted when a key is set"
    },
    {
      "name": "KeyDeleted",
      "signature": "KeyDeleted(bytes32,address)",
      "description": "Emitted when a key is deleted"
    }
  ]
}
EOL

echo "✅ KV Precompile contract info created"

# Test database connection
echo "🔍 Testing database connection..."
timeout 30 sh -c 'until pg_isready -h db -U supernet; do echo "Waiting for database..."; sleep 1; done'
echo "✅ Database connection successful"

# Test RPC connection
echo "🔍 Testing RPC connection..."
if curl -s -X POST -H "Content-Type: application/json" \
   -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
   "http://host.docker.internal:9650/ext/bc/C/rpc" > /dev/null; then
    echo "✅ RPC connection successful"
else
    echo "⚠️  RPC connection failed - continuing anyway (node may not be running yet)"
fi

echo "🎉 SuperNet Blockscout configuration setup complete!"
