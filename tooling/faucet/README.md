# SuperNet Faucet

A production-ready token faucet service for SuperNet LocalNet, providing rate-limited token distribution via REST API.

## Features

- 🚰 **Simple REST API** - Single endpoint for token distribution
- 🛡️ **Rate Limiting** - Redis-backed rate limiting to prevent abuse
- 🔒 **Security** - Input validation, gas estimation, and error handling
- 📊 **Monitoring** - Health checks, metrics, and comprehensive logging
- 🐳 **Docker Ready** - Multi-architecture Docker images and compose files
- 🧪 **Well Tested** - Comprehensive unit and integration tests
- ⚡ **High Performance** - Efficient ethers.js integration with proper gas management

## Quick Start

### Prerequisites

- Node.js 20+
- Redis (for rate limiting)
- SuperNet LocalNet running on port 9650

### Installation

```bash
# Clone and navigate to faucet directory
cd tooling/faucet

# Install dependencies
npm install

# Copy environment template
cp .env.example .env

# Edit .env with your configuration
nano .env
```

### Configuration

Update `.env` with your settings:

```env
# Required: Private key for faucet wallet (without 0x prefix)
PRIVATE_KEY=56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027

# Required: RPC URL for LocalNet
RPC_URL=http://localhost:9650/ext/bc/C/rpc

# Optional: Customize drip amount (default: 1 AVAX)
DRIP_AMOUNT=1000000000000000000

# Optional: Rate limiting (default: 1 request per hour)
RATE_LIMIT_MAX=1
RATE_LIMIT_WINDOW_MS=3600000
```

### Development

```bash
# Start in development mode
npm run dev

# Run tests
npm test

# Run tests with coverage
npm run test:coverage

# Build for production
npm run build
```

### Docker Deployment

```bash
# Build Docker image
./scripts/build-docker.sh

# Run with Docker Compose
docker-compose up -d

# View logs
docker-compose logs -f faucet

# Stop services
docker-compose down
```

## API Reference

### POST /api/drip

Send tokens to a specified address.

**Request:**
```json
{
  "address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b5Da5e"
}
```

**Response (Success):**
```json
{
  "success": true,
  "txHash": "0x1234567890abcdef...",
  "amount": "1000000000000000000",
  "recipient": "0x742d35Cc6634C0532925a3b8D4C9db96C4b5Da5e",
  "timestamp": 1703123456
}
```

**Response (Rate Limited):**
```json
{
  "success": false,
  "error": "Rate limit exceeded. Try again in 3542 seconds.",
  "code": "RATE_LIMIT_EXCEEDED",
  "retryAfter": 3542
}
```

### GET /health

Health check endpoint.

**Response:**
```json
{
  "status": "healthy",
  "timestamp": 1703123456,
  "version": "1.0.0",
  "services": {
    "rpc": true,
    "redis": true
  },
  "faucet": {
    "balance": "100.0"
  }
}
```

### GET /api/metrics

Operational metrics for monitoring.

**Response:**
```json
{
  "totalDrips": 42,
  "totalAmount": "42000000000000000000",
  "successfulDrips": 40,
  "failedDrips": 2,
  "averageGasUsed": 21000,
  "lastDripTimestamp": 1703123456,
  "faucetBalance": "100.0",
  "uptime": 86400000
}
```

## Rate Limiting

The faucet implements Redis-backed rate limiting with the following headers:

- `X-RateLimit-Limit`: Maximum requests allowed
- `X-RateLimit-Remaining`: Requests remaining in current window
- `X-RateLimit-Reset`: When the rate limit resets
- `Retry-After`: Seconds until retry is allowed (when rate limited)

## Error Handling

The faucet returns appropriate HTTP status codes and error messages:

- `400` - Invalid request (malformed address, missing fields)
- `429` - Rate limit exceeded
- `503` - Service unavailable (insufficient funds, network issues)
- `500` - Internal server error

## Security Considerations

### Private Key Management

- **Development**: Use the provided test private key
- **Production**: Use a dedicated wallet with limited funds
- **Storage**: Store private keys in secure secret management systems
- **Rotation**: Rotate private keys regularly
- **Monitoring**: Monitor wallet for unauthorized transactions

### Network Security

- Use HTTPS in production
- Implement proper CORS policies
- Use rate limiting to prevent abuse
- Monitor for unusual activity patterns

### Operational Security

- Run with non-root user in containers
- Use read-only file systems where possible
- Implement proper logging and monitoring
- Regular security updates

## Monitoring

### Health Checks

- `/health` - Basic health status
- `/api/status` - Detailed service status
- `/api/metrics` - Operational metrics

### Logging

The faucet provides structured logging with different levels:

- `error` - Critical errors requiring attention
- `warn` - Warning conditions
- `info` - General operational messages
- `debug` - Detailed debugging information

### Metrics

Key metrics to monitor:

- **Success Rate**: Percentage of successful drips
- **Response Time**: API response times
- **Error Rate**: Rate of failed requests
- **Wallet Balance**: Faucet wallet balance
- **Rate Limit Hits**: Rate limiting effectiveness

## Development

### Project Structure

```
src/
├── index.ts              # Application entry point
├── types/                # TypeScript type definitions
├── utils/                # Utility functions and configuration
├── services/             # Business logic services
├── middleware/           # Express middleware
├── routes/               # API route handlers
└── tests/                # Test files
```

### Testing

```bash
# Run all tests
npm test

# Run tests in watch mode
npm run test:watch

# Run tests with coverage
npm run test:coverage

# Run specific test file
npm test -- blockchain.test.ts
```

### Contributing

1. Follow TypeScript best practices
2. Maintain test coverage above 80%
3. Use conventional commit messages
4. Update documentation for API changes

## Deployment

### Docker

```bash
# Build production image
./scripts/build-docker.sh

# Push to registry
PUSH=true ./scripts/build-docker.sh

# Deploy with compose
docker-compose up -d
```

### Environment Variables

See `.env.example` for all available configuration options.

### Scaling

For high-traffic deployments:

- Use multiple faucet instances behind a load balancer
- Use Redis Cluster for rate limiting storage
- Implement circuit breakers for RPC calls
- Monitor wallet balance and implement auto-refill

## Troubleshooting

### Common Issues

**"Insufficient funds" errors:**
- Check faucet wallet balance
- Ensure gas price settings are appropriate
- Verify network connectivity

**Rate limiting not working:**
- Check Redis connectivity
- Verify Redis configuration
- Check rate limit settings

**RPC connection issues:**
- Verify RPC URL is accessible
- Check network connectivity
- Verify LocalNet is running

### Debug Mode

Enable debug logging:

```env
LOG_LEVEL=debug
DEBUG=true
```

## License

MIT License - see LICENSE file for details.

## Support

For issues and questions:

1. Check the troubleshooting section
2. Review logs for error details
3. Open an issue in the repository
4. Contact the development team
