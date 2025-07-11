# SuperNet API Examples with curl

This guide provides comprehensive curl examples for interacting with all SuperNet services.

## 🔧 Prerequisites

Ensure SuperNet is running:

```bash
# Start SuperNet stack
./scripts/start_demo.sh

# Verify all services are healthy
./scripts/health_check.sh full
```

## 💧 Faucet API Examples

### Request Test AVAX

```bash
# Request 1 AVAX for an address
curl -X POST http://localhost:3000/api/drip \
  -H 'Content-Type: application/json' \
  -d '{
    "address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"
  }'

# Expected response:
{
  "success": true,
  "txHash": "0x1234567890abcdef...",
  "amount": "1000000000000000000",
  "message": "Successfully sent 1 AVAX to 0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"
}
```

### Check Faucet Status

```bash
# Get faucet health and balance
curl http://localhost:3000/api/status

# Expected response:
{
  "status": "healthy",
  "balance": "1000000000000000000000",
  "network": "localnet",
  "chainId": 99999,
  "rpcUrl": "http://localhost:9650/ext/bc/C/rpc"
}
```

### Get Transaction History

```bash
# Get recent faucet transactions
curl "http://localhost:3000/api/history?limit=10&offset=0"

# Expected response:
{
  "transactions": [
    {
      "txHash": "0x1234567890abcdef...",
      "recipient": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b",
      "amount": "1000000000000000000",
      "timestamp": "2024-01-01T12:00:00Z",
      "status": "confirmed"
    }
  ],
  "total": 1,
  "limit": 10,
  "offset": 0
}
```

## ⛓️ LocalNet RPC Examples

### Basic Health Check

```bash
# Check LocalNet health
curl http://localhost:9650/ext/health

# Expected response:
{
  "checks": {
    "network": {
      "message": {
        "healthy": true
      },
      "timestamp": "2024-01-01T12:00:00Z"
    }
  },
  "healthy": true
}
```

### Get Network Info

```bash
# Get network information
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_chainId",
    "params": [],
    "id": 1
  }'

# Expected response:
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0x1869f"
}
```

### Get Latest Block

```bash
# Get latest block number
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_blockNumber",
    "params": [],
    "id": 1
  }'

# Get latest block details
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_getBlockByNumber",
    "params": ["latest", true],
    "id": 1
  }'
```

### Check Account Balance

```bash
# Get account balance
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_getBalance",
    "params": ["0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b", "latest"],
    "id": 1
  }'

# Expected response:
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0xde0b6b3a7640000"
}
```

## 🔑 KV Precompile Examples

### Check if Key Exists

```bash
# Check if a key exists in KV store
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_call",
    "params": [{
      "to": "0x0300000000000000000000000000000000000001",
      "data": "0x9013e617000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
    }, "latest"],
    "id": 1
  }'

# Expected response:
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0x0000000000000000000000000000000000000000000000000000000000000000"
}
```

### Get Value by Key

```bash
# Get value for a specific key
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_call",
    "params": [{
      "to": "0x0300000000000000000000000000000000000001",
      "data": "0x693ec85e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
    }, "latest"],
    "id": 1
  }'
```

### Estimate Gas for KV Operations

```bash
# Estimate gas for set operation
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_estimateGas",
    "params": [{
      "to": "0x0300000000000000000000000000000000000001",
      "data": "0xe942b516000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000040000000000000000000000000000000000000000000000000000000000000000c48656c6c6f20576f726c64210000000000000000000000000000000000000000"
    }],
    "id": 1
  }'
```

## 📊 GraphQL API Examples

### Query Recent Blocks

```bash
# Get recent blocks via GraphQL
curl -X POST http://localhost:8080/v1/graphql \
  -H 'Content-Type: application/json' \
  -d '{
    "query": "query GetRecentBlocks { blocks(limit: 5, order_by: {blockNumber: desc}) { blockHash blockNumber blockTimestamp transactions_count } }"
  }'
```

### Query KV Operations

```bash
# Get KV precompile operations
curl -X POST http://localhost:8080/v1/graphql \
  -H 'Content-Type: application/json' \
  -d '{
    "query": "query GetKVOperations { logs(where: {contractAddress: {_eq: \"\\\\x0300000000000000000000000000000000000001\"}}, limit: 10, order_by: {blockNumber: desc}) { txHash blockNumber topic0 topic1 data } }"
  }'
```

### Query Address Transactions

```bash
# Get transactions for a specific address
curl -X POST http://localhost:8080/v1/graphql \
  -H 'Content-Type: application/json' \
  -d '{
    "query": "query GetAddressTransactions($address: bytea!) { transactions(where: {_or: [{fromAddress: {_eq: $address}}, {toAddress: {_eq: $address}}]}, limit: 10, order_by: {blockNumber: desc}) { txHash fromAddress toAddress value gasUsed } }",
    "variables": {
      "address": "\\\\x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b"
    }
  }'
```

## 🔗 REST API Examples

### Get Blocks

```bash
# Get recent blocks
curl "http://localhost:8080/api/rest/blocks?limit=5"

# Get specific block
curl "http://localhost:8080/api/rest/blocks/100"
```

### Get Transactions

```bash
# Get recent transactions
curl "http://localhost:8080/api/rest/transactions?limit=10"

# Get specific transaction
curl "http://localhost:8080/api/rest/transactions/0x1234567890abcdef..."
```

### Get KV Statistics

```bash
# Get KV operation statistics
curl "http://localhost:8080/api/rest/kv/stats"

# Expected response:
{
  "kvSetOperations": {"aggregate": {"count": 150}},
  "kvDeleteOperations": {"aggregate": {"count": 25}},
  "logsAggregate": {"aggregate": {"count": 175}}
}

# Get KV operations
curl "http://localhost:8080/api/rest/kv/operations?limit=10"
```

### Search Transactions

```bash
# Search transactions by address
curl "http://localhost:8080/api/rest/search/transactions?address=\\x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b&limit=10"
```

## 📈 Monitoring API Examples

### Prometheus Metrics

```bash
# Get current TPS
curl "http://localhost:9090/api/v1/query?query=rate(precompile_kvstore_total_operations[1m])*60"

# Get P95 latency
curl "http://localhost:9090/api/v1/query?query=histogram_quantile(0.95,rate(precompile_kvstore_execution_time_bucket[5m]))"

# Get error rate
curl "http://localhost:9090/api/v1/query?query=(rate(precompile_kvstore_error_count[5m])/rate(precompile_kvstore_total_operations[5m]))*100"
```

### Health Checks

```bash
# Check all service health
curl http://localhost:9650/ext/health          # LocalNet
curl http://localhost:3000/health              # Faucet
curl http://localhost:8080/healthz             # GraphQL API
curl http://localhost:9090/-/healthy           # Prometheus
curl http://localhost:3001/api/health          # Grafana
```

## 🔧 Advanced Examples

### Batch RPC Requests

```bash
# Multiple RPC calls in one request
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '[
    {
      "jsonrpc": "2.0",
      "method": "eth_blockNumber",
      "params": [],
      "id": 1
    },
    {
      "jsonrpc": "2.0",
      "method": "eth_chainId",
      "params": [],
      "id": 2
    }
  ]'
```

### Complex GraphQL Query

```bash
# Complex query with multiple data sources
curl -X POST http://localhost:8080/v1/graphql \
  -H 'Content-Type: application/json' \
  -d '{
    "query": "query ComplexQuery { blocks(limit: 1, order_by: {blockNumber: desc}) { blockNumber transactions { txHash logs(where: {contractAddress: {_eq: \"\\\\x0300000000000000000000000000000000000001\"}}) { topic0 data } } } }"
  }'
```

### Performance Testing

```bash
# Simple performance test
for i in {1..10}; do
  time curl -s http://localhost:9650/ext/health > /dev/null
done

# Load test faucet
for i in {1..5}; do
  curl -X POST http://localhost:3000/api/drip \
    -H 'Content-Type: application/json' \
    -d "{\"address\": \"0x$(openssl rand -hex 20)\"}" &
done
wait
```

## 🐛 Debugging Examples

### Check Service Logs

```bash
# View service logs
docker logs supernet-faucet --tail 50
docker logs supernet-blockscout --tail 50
docker logs avalanchego-1 --tail 50
docker logs supernet-hasura --tail 50
```

### Test Network Connectivity

```bash
# Test internal network connectivity
docker exec supernet-faucet curl http://avalanchego-1:9650/ext/health
docker exec supernet-hasura curl http://blockscout-db:5432
```

### Validate Data Consistency

```bash
# Compare block numbers across services
echo "LocalNet block:"
curl -s -X POST http://localhost:9650/ext/bc/C/rpc \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' | jq -r '.result'

echo "Explorer block:"
curl -s "http://localhost:8080/api/rest/blocks?limit=1" | jq -r '.blocks[0].blockNumber'
```

---

**💡 Pro Tips:**

1. **Use jq**: Install `jq` for better JSON formatting: `curl ... | jq`
2. **Save responses**: Use `-o filename.json` to save responses
3. **Add timing**: Use `time curl ...` to measure response times
4. **Batch operations**: Use arrays for multiple GraphQL queries
5. **Error handling**: Check HTTP status codes with `-w "%{http_code}"`

**🔗 Related Documentation:**
- [KV Precompile API Reference](../abi/kvstore.md)
- [Faucet API Documentation](../../tooling/faucet/API.md)
- [GraphQL Schema Explorer](http://localhost:8080/console)
