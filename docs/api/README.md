# SuperNet API Documentation

This document provides comprehensive API documentation for all SuperNet services, including smart contracts, REST APIs, and WebSocket endpoints.

## 📋 Table of Contents

- [Smart Contract APIs](#smart-contract-apis)
- [Faucet API](#faucet-api)
- [Explorer API](#explorer-api)
- [RPC API](#rpc-api)
- [Authentication](#authentication)
- [Rate Limiting](#rate-limiting)
- [Error Handling](#error-handling)
- [Code Examples](#code-examples)

## 🔗 Smart Contract APIs

### KeyValueManager Contract

**Contract Address**: `0x...` (see deployment files)  
**ABI**: Available in `smart-contracts/artifacts/`

#### Core Functions

##### `set(bytes32 key, bytes value)`

Stores a key-value pair in the contract.

**Parameters**:
- `key` (bytes32): The key to store
- `value` (bytes): The value to associate with the key

**Returns**: None (transaction)

**Events**: `KeySet(bytes32 indexed key, bytes value, address indexed setter)`

**Example**:
```solidity
// Solidity
keyValueManager.set(keccak256("myKey"), abi.encode("myValue"));
```

```javascript
// JavaScript (ethers.js)
const key = ethers.keccak256(ethers.toUtf8Bytes("myKey"));
const value = ethers.toUtf8Bytes("myValue");
await contract.set(key, value);
```

##### `get(bytes32 key) returns (bytes)`

Retrieves the value associated with a key.

**Parameters**:
- `key` (bytes32): The key to look up

**Returns**: `bytes` - The value associated with the key

**Example**:
```javascript
const key = ethers.keccak256(ethers.toUtf8Bytes("myKey"));
const value = await contract.get(key);
const decodedValue = ethers.toUtf8String(value);
```

##### `exists(bytes32 key) returns (bool)`

Checks if a key exists in storage.

**Parameters**:
- `key` (bytes32): The key to check

**Returns**: `bool` - True if the key exists, false otherwise

**Example**:
```javascript
const key = ethers.keccak256(ethers.toUtf8Bytes("myKey"));
const exists = await contract.exists(key);
```

##### `batchSet((bytes32,bytes)[] pairs) returns ((bool,bytes32,string)[])`

Sets multiple key-value pairs in a single transaction.

**Parameters**:
- `pairs` (tuple[]): Array of (key, value) pairs

**Returns**: Array of (success, key, errorMessage) tuples

**Example**:
```javascript
const pairs = [
  [ethers.keccak256(ethers.toUtf8Bytes("key1")), ethers.toUtf8Bytes("value1")],
  [ethers.keccak256(ethers.toUtf8Bytes("key2")), ethers.toUtf8Bytes("value2")]
];
const results = await contract.batchSet(pairs);
```

#### Access Control Functions

##### `hasRole(bytes32 role, address account) returns (bool)`

Checks if an account has a specific role.

**Parameters**:
- `role` (bytes32): The role to check
- `account` (address): The account to check

**Returns**: `bool` - True if the account has the role

##### `grantRole(bytes32 role, address account)`

Grants a role to an account (admin only).

**Parameters**:
- `role` (bytes32): The role to grant
- `account` (address): The account to grant the role to

##### `revokeRole(bytes32 role, address account)`

Revokes a role from an account (admin only).

**Parameters**:
- `role` (bytes32): The role to revoke
- `account` (address): The account to revoke the role from

#### Emergency Functions

##### `pause()`

Pauses all contract operations (pauser role only).

##### `unpause()`

Unpauses contract operations (pauser role only).

## 🚰 Faucet API

**Base URL**: `http://localhost:3000` (development) / `https://faucet.supernet.example.com` (production)

### Endpoints

#### `POST /api/drip`

Requests tokens from the faucet.

**Request Body**:
```json
{
  "address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6"
}
```

**Response**:
```json
{
  "success": true,
  "txHash": "0x1234567890abcdef...",
  "amount": "1000000000000000000",
  "message": "Tokens sent successfully"
}
```

**Error Response**:
```json
{
  "success": false,
  "error": "Rate limit exceeded",
  "retryAfter": 3600
}
```

#### `GET /health`

Health check endpoint.

**Response**:
```json
{
  "status": "healthy",
  "timestamp": "2024-01-11T10:30:00Z",
  "version": "1.0.0"
}
```

#### `GET /api/status`

Faucet status and configuration.

**Response**:
```json
{
  "balance": "1000000000000000000000",
  "dripAmount": "1000000000000000000",
  "cooldownPeriod": 3600,
  "isActive": true
}
```

### Rate Limiting

- **Per Address**: 1 request per hour
- **Global**: 100 requests per minute
- **Headers**: Rate limit information in response headers

```
X-RateLimit-Limit: 1
X-RateLimit-Remaining: 0
X-RateLimit-Reset: 1641902400
```

## 🔍 Explorer API

**Base URL**: `http://localhost:4000` (development) / `https://explorer.supernet.example.com` (production)

### Endpoints

#### `GET /api/v1/health`

Health check endpoint.

**Response**:
```json
{
  "status": "healthy",
  "timestamp": "2024-01-11T10:30:00Z",
  "version": "1.0.0"
}
```

#### `GET /api/v1/transactions/{hash}`

Get transaction details by hash.

**Parameters**:
- `hash` (string): Transaction hash

**Response**:
```json
{
  "hash": "0x1234567890abcdef...",
  "blockNumber": 12345,
  "blockHash": "0xabcdef1234567890...",
  "transactionIndex": 0,
  "from": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6",
  "to": "0x8ba1f109551bD432803012645Hac136c30C6756",
  "value": "1000000000000000000",
  "gasPrice": "25000000000",
  "gasUsed": "21000",
  "status": 1,
  "timestamp": "2024-01-11T10:30:00Z"
}
```

#### `GET /api/v1/blocks/{number}`

Get block details by number.

**Parameters**:
- `number` (integer): Block number

**Response**:
```json
{
  "number": 12345,
  "hash": "0xabcdef1234567890...",
  "parentHash": "0x1234567890abcdef...",
  "timestamp": "2024-01-11T10:30:00Z",
  "gasLimit": "8000000",
  "gasUsed": "1500000",
  "transactionCount": 10,
  "transactions": ["0x...", "0x..."]
}
```

#### `GET /api/v1/addresses/{address}`

Get address information and transaction history.

**Parameters**:
- `address` (string): Ethereum address

**Response**:
```json
{
  "address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6",
  "balance": "1000000000000000000",
  "transactionCount": 25,
  "transactions": [
    {
      "hash": "0x...",
      "blockNumber": 12345,
      "value": "1000000000000000000",
      "timestamp": "2024-01-11T10:30:00Z"
    }
  ]
}
```

## 🌐 RPC API

**Endpoint**: `http://localhost:9650/ext/bc/C/rpc` (development) / `https://rpc.supernet.example.com` (production)

### Standard Ethereum JSON-RPC Methods

SuperNet supports all standard Ethereum JSON-RPC methods:

#### `eth_getBalance`

Get account balance.

**Request**:
```json
{
  "jsonrpc": "2.0",
  "method": "eth_getBalance",
  "params": ["0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6", "latest"],
  "id": 1
}
```

**Response**:
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0xde0b6b3a7640000"
}
```

#### `eth_sendTransaction`

Send a transaction.

**Request**:
```json
{
  "jsonrpc": "2.0",
  "method": "eth_sendTransaction",
  "params": [{
    "from": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6",
    "to": "0x8ba1f109551bD432803012645Hac136c30C6756",
    "value": "0xde0b6b3a7640000",
    "gas": "0x5208",
    "gasPrice": "0x5d21dba00"
  }],
  "id": 1
}
```

**Response**:
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0x1234567890abcdef..."
}
```

### Custom RPC Methods

#### `supernet_getKVValue`

Get value from KV precompile directly.

**Request**:
```json
{
  "jsonrpc": "2.0",
  "method": "supernet_getKVValue",
  "params": ["0x1234567890abcdef..."],
  "id": 1
}
```

**Response**:
```json
{
  "jsonrpc": "2.0",
  "id": 1,
  "result": "0x6d7956616c7565"
}
```

## 🔐 Authentication

### API Key Authentication

For production environments, API keys are required for certain endpoints.

**Header**:
```
X-API-Key: your-api-key-here
```

### JWT Authentication

For administrative endpoints, JWT tokens are required.

**Header**:
```
Authorization: Bearer your-jwt-token-here
```

## ⚡ Rate Limiting

### Default Limits

| Service | Endpoint | Limit | Window |
|---------|----------|-------|--------|
| Faucet | `/api/drip` | 1 per address | 1 hour |
| Faucet | All endpoints | 100 requests | 1 minute |
| Explorer | All endpoints | 1000 requests | 1 minute |
| RPC | All methods | 10000 requests | 1 minute |

### Rate Limit Headers

All responses include rate limit information:

```
X-RateLimit-Limit: 1000
X-RateLimit-Remaining: 999
X-RateLimit-Reset: 1641902400
X-RateLimit-Window: 60
```

## ❌ Error Handling

### Standard Error Format

All APIs return errors in a consistent format:

```json
{
  "error": {
    "code": "INVALID_ADDRESS",
    "message": "The provided address is not valid",
    "details": {
      "address": "0xinvalid",
      "expectedFormat": "0x followed by 40 hexadecimal characters"
    }
  }
}
```

### Common Error Codes

| Code | Description | HTTP Status |
|------|-------------|-------------|
| `INVALID_ADDRESS` | Invalid Ethereum address | 400 |
| `RATE_LIMIT_EXCEEDED` | Rate limit exceeded | 429 |
| `INSUFFICIENT_BALANCE` | Insufficient faucet balance | 503 |
| `TRANSACTION_FAILED` | Transaction execution failed | 500 |
| `NOT_FOUND` | Resource not found | 404 |
| `UNAUTHORIZED` | Authentication required | 401 |
| `FORBIDDEN` | Access denied | 403 |

## 💻 Code Examples

### JavaScript/TypeScript

```javascript
import { ethers } from 'ethers';
import axios from 'axios';

// Connect to SuperNet
const provider = new ethers.JsonRpcProvider('http://localhost:9650/ext/bc/C/rpc');
const wallet = new ethers.Wallet('your-private-key', provider);

// Request tokens from faucet
async function requestTokens(address) {
  const response = await axios.post('http://localhost:3000/api/drip', {
    address: address
  });
  return response.data;
}

// Interact with smart contract
async function setKeyValue(contractAddress, key, value) {
  const abi = ['function set(bytes32 key, bytes value) external'];
  const contract = new ethers.Contract(contractAddress, abi, wallet);
  
  const keyHash = ethers.keccak256(ethers.toUtf8Bytes(key));
  const valueBytes = ethers.toUtf8Bytes(value);
  
  const tx = await contract.set(keyHash, valueBytes);
  await tx.wait();
  
  return tx.hash;
}
```

### Python

```python
from web3 import Web3
import requests

# Connect to SuperNet
w3 = Web3(Web3.HTTPProvider('http://localhost:9650/ext/bc/C/rpc'))

# Request tokens from faucet
def request_tokens(address):
    response = requests.post('http://localhost:3000/api/drip', 
                           json={'address': address})
    return response.json()

# Interact with smart contract
def set_key_value(contract_address, key, value, private_key):
    account = w3.eth.account.from_key(private_key)
    
    # Contract ABI (simplified)
    abi = [{"inputs": [{"name": "key", "type": "bytes32"}, 
                      {"name": "value", "type": "bytes"}], 
           "name": "set", "type": "function"}]
    
    contract = w3.eth.contract(address=contract_address, abi=abi)
    
    key_hash = w3.keccak(text=key)
    value_bytes = value.encode('utf-8')
    
    transaction = contract.functions.set(key_hash, value_bytes).build_transaction({
        'from': account.address,
        'nonce': w3.eth.get_transaction_count(account.address),
        'gas': 100000,
        'gasPrice': w3.to_wei('25', 'gwei')
    })
    
    signed_txn = w3.eth.account.sign_transaction(transaction, private_key)
    tx_hash = w3.eth.send_raw_transaction(signed_txn.rawTransaction)
    
    return tx_hash.hex()
```

### cURL Examples

```bash
# Request tokens from faucet
curl -X POST http://localhost:3000/api/drip \
  -H "Content-Type: application/json" \
  -d '{"address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6"}'

# Get transaction details
curl http://localhost:4000/api/v1/transactions/0x1234567890abcdef...

# RPC call
curl -X POST http://localhost:9650/ext/bc/C/rpc \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "method": "eth_getBalance",
    "params": ["0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6", "latest"],
    "id": 1
  }'
```

---

For more examples and detailed integration guides, see the [Developer Resources](../dev/README.md) section.
