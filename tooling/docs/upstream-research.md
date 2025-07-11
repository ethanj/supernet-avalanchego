# Upstream OSS Repository Research

This document contains research findings on the upstream open-source repositories that will be used as reference for SuperNet tooling development.

## Avalanche Faucet (ava-labs/avalanche-faucet)

### Repository Overview
- **URL**: https://github.com/ava-labs/avalanche-faucet
- **Language**: TypeScript/Node.js
- **Architecture**: Express.js server with React frontend
- **Live Instance**: https://faucet.avax.network/

### Key Features
1. **Multi-chain Support**: Supports multiple EVM chains with configurable parameters
2. **Rate Limiting**: Per-chain and global rate limiting with Redis backend
3. **Captcha Integration**: Google reCAPTCHA v3 for bot protection
4. **Configurable Drip Amounts**: Different amounts per chain
5. **Transaction Handling**: Concurrent transaction processing with nonce management

### Architecture Components
- **Server**: Express.js with TypeScript
- **Frontend**: React with TypeScript
- **Database**: Redis for rate limiting
- **Authentication**: Google reCAPTCHA v3
- **Blockchain Integration**: ethers.js for transaction handling

### Configuration Structure
```json
{
  "ID": "string",
  "NAME": "string", 
  "TOKEN": "string",
  "RPC": "string",
  "CHAINID": "number",
  "EXPLORER": "string",
  "IMAGE": "string",
  "MAX_PRIORITY_FEE": "string",
  "MAX_FEE": "string", 
  "DRIP_AMOUNT": "number",
  "RATELIMIT": {
    "MAX_LIMIT": "number",
    "WINDOW_SIZE": "number"
  }
}
```

### Key APIs
- `GET /health` - Health check
- `GET /api/faucetAddress?chain=C` - Get faucet address
- `GET /api/getBalance?chain=C` - Get faucet balance  
- `POST /api/sendToken` - Send tokens to address

### Rate Limiting Strategy
- **Global Rate Limiter**: 40 requests per minute across all endpoints
- **Per-Chain Rate Limiter**: Configurable per chain (e.g., 1 request per 1440 minutes)
- **IP Detection**: Handles reverse proxies with configurable trust levels
- **Failed Request Handling**: Failed requests don't count toward chain limits but do count toward global limits

### Security Features
- Captcha verification with configurable threshold scores
- Input validation and sanitization
- Private key management via environment variables
- Support for different private keys per chain

### Deployment Options
- Docker containerization
- Environment variable configuration
- Support for multiple hosting environments

## Blockscout (blockscout/blockscout)

### Repository Overview
- **URL**: https://github.com/blockscout/blockscout
- **Language**: Elixir/Phoenix (backend), TypeScript/Next.js (frontend)
- **Architecture**: Microservices with separate indexer, API, and frontend
- **Live Instances**: Multiple chains (Ethereum, Polygon, etc.)

### Key Components

#### Backend (Elixir/Phoenix)
- **Indexer**: Processes blockchain data and stores in PostgreSQL
- **API**: REST and GraphQL APIs for data access
- **WebSocket**: Real-time updates
- **Database**: PostgreSQL for blockchain data storage

#### Frontend (TypeScript/Next.js)
- **User Interface**: Modern React-based explorer interface
- **API Integration**: Connects to backend APIs
- **Wallet Integration**: MetaMask and other wallet support
- **Responsive Design**: Mobile and desktop optimized

#### Microservices (Rust)
- **Smart Contract Verifier**: Contract verification service
- **Visualizer**: Smart contract visualization (sol2uml)
- **Sig Provider**: Function signature provider
- **Stats Service**: Statistics and analytics

### Architecture Patterns
1. **Umbrella Project**: Elixir umbrella structure for modularity
2. **Separate Services**: Independent microservices for specific functionality
3. **Database-First**: PostgreSQL as primary data store
4. **API-Driven**: RESTful and GraphQL APIs
5. **Real-time Updates**: WebSocket for live data

### Key Features
- **Multi-chain Support**: Configurable for different EVM chains
- **Smart Contract Verification**: Multiple verification methods
- **Token Support**: ERC-20, ERC-721, ERC-1155 tokens
- **Transaction Analysis**: Detailed transaction and block exploration
- **Search Functionality**: Address, transaction, block search
- **API Access**: Comprehensive APIs for developers

### Deployment Requirements
- **Hardware**: 4-8 cores, 8-32GB RAM, SSD storage
- **Software**: Erlang/OTP 26, Elixir 1.15.x, PostgreSQL 12-14, Node.js 18.x
- **Network**: Archive node access with tracing enabled

### Configuration Options
- **Environment Variables**: Extensive configuration via ENV vars
- **Chain-Specific Settings**: RPC URLs, chain IDs, block times
- **Feature Flags**: Enable/disable specific features
- **Branding**: Customizable logos, colors, names
- **Integrations**: External service integrations

### API Capabilities
- **REST API**: Standard HTTP endpoints
- **GraphQL**: Flexible query interface  
- **WebSocket**: Real-time subscriptions
- **ETH RPC**: Ethereum-compatible RPC methods

## Implementation Recommendations for SuperNet

### Faucet Implementation
1. **Strip Complexity**: Remove coupon service and complex captcha as specified
2. **Simplify Rate Limiting**: Use express-rate-limit with Redis
3. **Focus on Core API**: Implement minimal `/drip` endpoint
4. **Use ethers.js**: Follow Avalanche faucet's blockchain integration pattern
5. **Environment Configuration**: Use similar configuration structure

### Explorer Implementation  
1. **Use Docker Compose**: Leverage Blockscout's containerized deployment
2. **Custom Theming**: Apply SuperNet branding and colors
3. **KV Precompile Integration**: Configure to index KV precompile events
4. **Simplified Setup**: Use docker-compose for easier deployment
5. **Environment Overrides**: Configure for LocalNet parameters

### Development Approach
1. **Fork and Strip**: Start with upstream repositories and remove unnecessary features
2. **Containerization**: Use Docker for consistent deployment
3. **Configuration-Driven**: Make everything configurable via environment variables
4. **Testing Focus**: Implement comprehensive testing as specified
5. **Documentation**: Maintain clear setup and usage documentation

### Integration Points
- **LocalNet RPC**: Both services connect to same RPC endpoint
- **Shared Redis**: Faucet and explorer can share Redis instance
- **Monitoring**: Both integrate with Prometheus/Grafana stack
- **Health Checks**: Implement consistent health check endpoints
