#!/bin/bash
set -e

echo "🔧 Fixing Validator Bootstrap Configuration..."

# Wait for validator 1 to be ready
echo "⏳ Waiting for validator 1 to be ready..."
for i in {1..30}; do
    if curl -s -f http://localhost:9650/ext/health >/dev/null 2>&1; then
        echo "✅ Validator 1 is ready"
        break
    fi
    echo "   Attempt $i/30..."
    sleep 2
done

# Get Node ID from validator 1
echo "🔍 Getting Node ID from validator 1..."
NODE1_ID=$(curl -s -X POST -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' \
    http://localhost:9650/ext/info | jq -r '.result.nodeID')

if [ "$NODE1_ID" = "null" ] || [ -z "$NODE1_ID" ]; then
    echo "❌ Failed to get Node ID from validator 1"
    exit 1
fi

echo "📋 Validator 1 Node ID: $NODE1_ID"

# Stop other validators
echo "🛑 Stopping validators 2-5..."
docker stop supernet-validator-2 supernet-validator-3 supernet-validator-4 supernet-validator-5 2>/dev/null || true

# Remove stopped containers
docker rm supernet-validator-2 supernet-validator-3 supernet-validator-4 supernet-validator-5 2>/dev/null || true

# Restart validator 2 with correct bootstrap settings
echo "🚀 Starting validator 2 with bootstrap config..."
docker run -d \
    --name supernet-validator-2 \
    --hostname avalanchego-2 \
    --network compose_supernet-localnet \
    -p 9652:9650 -p 9653:9651 \
    -v avalanchego-2-data:/root/.avalanchego \
    avaplatform/avalanchego:v1.13.2 \
    /avalanchego/build/avalanchego \
    --network-id=12345 \
    --http-host=0.0.0.0 \
    --http-port=9650 \
    --staking-port=9651 \
    --public-ip=127.0.0.1 \
    --db-dir=/root/.avalanchego/db \
    --log-level=info \
    --api-metrics-enabled=true \
    --bootstrap-ips=avalanchego-1:9651 \
    --bootstrap-ids=$NODE1_ID \
    --snow-sample-size=2 \
    --snow-quorum-size=2 \
    --snow-commit-threshold=5

# Restart validator 3 with correct bootstrap settings
echo "🚀 Starting validator 3 with bootstrap config..."
docker run -d \
    --name supernet-validator-3 \
    --hostname avalanchego-3 \
    --network compose_supernet-localnet \
    -p 9654:9650 -p 9655:9651 \
    -v avalanchego-3-data:/root/.avalanchego \
    avaplatform/avalanchego:v1.13.2 \
    /avalanchego/build/avalanchego \
    --network-id=12345 \
    --http-host=0.0.0.0 \
    --http-port=9650 \
    --staking-port=9651 \
    --public-ip=127.0.0.1 \
    --db-dir=/root/.avalanchego/db \
    --log-level=info \
    --api-metrics-enabled=true \
    --bootstrap-ips=avalanchego-1:9651 \
    --bootstrap-ids=$NODE1_ID \
    --snow-sample-size=2 \
    --snow-quorum-size=2 \
    --snow-commit-threshold=5

# Restart validator 4 with correct bootstrap settings
echo "🚀 Starting validator 4 with bootstrap config..."
docker run -d \
    --name supernet-validator-4 \
    --hostname avalanchego-4 \
    --network compose_supernet-localnet \
    -p 9656:9650 -p 9657:9651 \
    -v avalanchego-4-data:/root/.avalanchego \
    avaplatform/avalanchego:v1.13.2 \
    /avalanchego/build/avalanchego \
    --network-id=12345 \
    --http-host=0.0.0.0 \
    --http-port=9650 \
    --staking-port=9651 \
    --public-ip=127.0.0.1 \
    --db-dir=/root/.avalanchego/db \
    --log-level=info \
    --api-metrics-enabled=true \
    --bootstrap-ips=avalanchego-1:9651 \
    --bootstrap-ids=$NODE1_ID \
    --snow-sample-size=2 \
    --snow-quorum-size=2 \
    --snow-commit-threshold=5

# Restart validator 5 with correct bootstrap settings
echo "🚀 Starting validator 5 with bootstrap config..."
docker run -d \
    --name supernet-validator-5 \
    --hostname avalanchego-5 \
    --network compose_supernet-localnet \
    -p 9658:9650 -p 9659:9651 \
    -v avalanchego-5-data:/root/.avalanchego \
    avaplatform/avalanchego:v1.13.2 \
    /avalanchego/build/avalanchego \
    --network-id=12345 \
    --http-host=0.0.0.0 \
    --http-port=9650 \
    --staking-port=9651 \
    --public-ip=127.0.0.1 \
    --db-dir=/root/.avalanchego/db \
    --log-level=info \
    --api-metrics-enabled=true \
    --bootstrap-ips=avalanchego-1:9651 \
    --bootstrap-ids=$NODE1_ID \
    --snow-sample-size=2 \
    --snow-quorum-size=2 \
    --snow-commit-threshold=5

echo "✅ All validators restarted with correct bootstrap configuration"
echo "⏳ Waiting for validators to connect..."

# Wait for validators to become healthy
sleep 10

# Check validator status
echo "📊 Checking validator status..."
for port in 9650 9652 9654 9656 9658; do
    if curl -s -f http://localhost:$port/ext/health >/dev/null 2>&1; then
        echo "✅ Validator on port $port is healthy"
    else
        echo "⚠️  Validator on port $port is not ready yet"
    fi
done

echo "🎉 Bootstrap fix completed!"
