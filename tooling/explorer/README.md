# SuperNet Explorer

A customized Blockscout explorer for the SuperNet blockchain with enhanced support for KV precompile transactions and SuperNet-specific features.

## Features

### 🎨 Custom Branding
- SuperNet-themed UI with custom colors and logos
- Professional gradient backgrounds and styling
- Responsive design for all device sizes

### 🔑 KV Precompile Support
- Automatic detection of KV precompile transactions
- Enhanced transaction display with function identification
- Special badges and highlighting for KV operations
- Detailed precompile contract information

### 📊 Enhanced Analytics
- Real-time blockchain statistics
- Transaction type categorization
- Performance metrics and monitoring
- Custom dashboards for SuperNet data

### 🛠️ Developer Features
- API endpoints for all blockchain data
- WebSocket support for real-time updates
- Custom JavaScript enhancements
- Comprehensive health checks

## Quick Start

### Prerequisites
- Docker and Docker Compose
- Running SuperNet node (localhost:9650)
- PostgreSQL database
- Redis cache

### 1. Start the Explorer

```bash
# From the project root
cd tooling/explorer
docker-compose up -d
```

### 2. Access the Explorer

- **Web Interface**: http://localhost:4000
- **API Documentation**: http://localhost:4000/api-docs
- **Health Check**: http://localhost:4000/api/v1/health

### 3. Verify Setup

```bash
# Run integration tests
npm run test:explorer
```

## Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_URL` | PostgreSQL connection string | `postgresql://supernet:password@db:5432/blockscout` |
| `ETHEREUM_JSONRPC_HTTP_URL` | SuperNet RPC endpoint | `http://host.docker.internal:9650/ext/bc/C/rpc` |
| `CHAIN_ID` | Network chain ID | `99999` |
| `COIN` | Native token symbol | `AVAX` |
| `LOGO` | Custom logo path | `/images/supernet_logo.svg` |
| `LOGO_FOOTER` | Footer logo path | `/images/supernet_logo_footer.svg` |

### KV Precompile Configuration

The explorer automatically detects and enhances KV precompile transactions:

- **Address**: `0x0300000000000000000000000000000000000001`
- **Functions**: `set`, `get`, `exists`, `delete`, `keys`
- **Events**: `KeySet`, `KeyDeleted`

## Architecture

### Components

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Web Frontend  │    │   API Server    │    │   Database      │
│   (Blockscout)  │◄──►│   (Phoenix)     │◄──►│   (PostgreSQL)  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         │                       │                       │
         ▼                       ▼                       ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Custom JS     │    │   Blockchain    │    │   Redis Cache   │
│   Enhancements  │    │   (SuperNet)    │    │   (Sessions)    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

### Custom Enhancements

1. **JavaScript Enhancements** (`kv_precompile.js`)
   - Real-time transaction detection
   - Dynamic UI updates
   - Function signature recognition

2. **Custom Styling** (`custom.css`)
   - SuperNet branding
   - KV precompile highlighting
   - Responsive design improvements

3. **Configuration** (`supernet_config.exs`)
   - Precompile definitions
   - Custom features
   - Branding settings

## API Endpoints

### Standard Blockscout APIs

- `GET /api/v1/stats` - Blockchain statistics
- `GET /api/v1/blocks` - Recent blocks
- `GET /api/v1/transactions` - Recent transactions
- `GET /api/v1/addresses/{hash}` - Address information
- `GET /api/v1/transactions/{hash}` - Transaction details

### Custom SuperNet APIs

- `GET /api/v1/kv-precompile/stats` - KV precompile statistics
- `GET /api/v1/kv-precompile/transactions` - KV transactions only
- `GET /api/v1/health` - Health check endpoint

## Development

### Building Custom Image

```bash
# Build the custom Blockscout image
docker build -f Dockerfile.custom -t supernet-explorer:latest ../../

# Run with custom configuration
docker-compose up --build
```

### Local Development

```bash
# Install dependencies
mix deps.get

# Setup database
mix ecto.setup

# Start development server
mix phx.server
```

### Testing

```bash
# Run integration tests
npm run test:explorer

# Test specific functionality
node scripts/test_explorer_integration.js
```

## Monitoring

### Health Checks

The explorer includes comprehensive health monitoring:

- **Database connectivity**
- **Redis availability**
- **Blockchain node connection**
- **API responsiveness**

### Metrics

Available metrics include:

- Block indexing rate
- Transaction processing speed
- API response times
- Error rates and types
- KV precompile usage statistics

### Logs

Logs are available through Docker:

```bash
# View explorer logs
docker-compose logs -f blockscout

# View database logs
docker-compose logs -f db

# View all services
docker-compose logs -f
```

## Troubleshooting

### Common Issues

1. **Explorer not loading**
   - Check if SuperNet node is running
   - Verify database connection
   - Check Docker container status

2. **Transactions not appearing**
   - Verify RPC endpoint configuration
   - Check indexing status in logs
   - Ensure sufficient database storage

3. **KV precompile not detected**
   - Verify precompile address in configuration
   - Check custom JavaScript loading
   - Review transaction input data

### Debug Commands

```bash
# Check container status
docker-compose ps

# View logs
docker-compose logs blockscout

# Access database
docker-compose exec db psql -U supernet -d blockscout

# Test API endpoints
curl http://localhost:4000/api/v1/health
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:

- Create an issue in the repository
- Check the troubleshooting section
- Review Blockscout documentation
- Contact the SuperNet development team
