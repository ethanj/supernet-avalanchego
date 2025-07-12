#!/bin/bash
set -e

echo "🔧 Fixing Validator Bootstrap Configuration (v2)..."

# Get Node ID and IP from validator 1
echo "🔍 Getting Node ID and IP from validator 1..."
NODE1_ID=$(curl -s -X POST -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"info.getNodeID","params":{},"id":1}' \
    http://localhost:9650/ext/info | jq -r '.result.nodeID')

NODE1_IP=$(docker inspect supernet-validator-1 --format='{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')

if [ "$NODE1_ID" = "null" ] || [ -z "$NODE1_ID" ] || [ -z "$NODE1_IP" ]; then
    echo "❌ Failed to get Node ID or IP from validator 1"
    echo "   Node ID: $NODE1_ID"
    echo "   IP: $NODE1_IP"
    exit 1
fi

echo "📋 Validator 1 Node ID: $NODE1_ID"
echo "📋 Validator 1 IP: $NODE1_IP"

# Stop other validators
echo "🛑 Stopping validators 2-5..."
docker stop supernet-validator-2 supernet-validator-3 supernet-validator-4 supernet-validator-5 2>/dev/null || true
docker rm supernet-validator-2 supernet-validator-3 supernet-validator-4 supernet-validator-5 2>/dev/null || true

# Restart validators with correct IP-based bootstrap settings
for i in {2..5}; do
    port_offset=$((i-1))
    http_port=$((9650 + port_offset*2))
    staking_port=$((9651 + port_offset*2))

    echo "🚀 Starting validator $i with bootstrap config (ports $http_port:$staking_port)..."

    docker run -d \
        --name supernet-validator-$i \
        --hostname avalanchego-$i \
        --network compose_supernet-localnet \
        -p $http_port:9650 -p $staking_port:9651 \
        -v avalanchego-$i-data:/root/.avalanchego \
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
        --bootstrap-ips=$NODE1_IP:9651 \
        --bootstrap-ids=$NODE1_ID \
        --snow-sample-size=2 \
        --snow-quorum-size=2 \
        --snow-commit-threshold=5
done

echo "✅ All validators restarted with correct IP-based bootstrap configuration"
echo "⏳ Waiting for validators to connect..."

# Wait for validators to bootstrap
sleep 20

# Check validator status
echo "📊 Checking validator status..."
for port in 9650 9652 9654 9656 9658; do
    if curl -s -f http://localhost:$port/ext/health >/dev/null 2>&1; then
        echo "✅ Validator on port $port is healthy"
    else
        echo "⚠️  Validator on port $port is not ready yet"
    fi
done

# Check if C-Chain is bootstrapped
echo "🔗 Checking C-Chain status..."
if curl -s -X POST -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["latest",false],"id":1}' \
    http://localhost:9650/ext/bc/C/rpc | grep -q "result"; then
    echo "✅ C-Chain is ready for transactions"
else
    echo "⚠️  C-Chain is still bootstrapping"
fi

echo "🎉 Bootstrap fix completed!"
