# SuperNet - Enterprise Blockchain Infrastructure

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Node.js Version](https://img.shields.io/badge/node-%3E%3D18.0.0-brightgreen)](https://nodejs.org/)
[![Solidity Version](https://img.shields.io/badge/solidity-%5E0.8.19-blue)](https://soliditylang.org/)
[![Build Status](https://img.shields.io/badge/build-passing-brightgreen)](https://github.com/ethanj/supernet-monorepo)

**SuperNet** is a production-ready blockchain infrastructure built on Avalanche Subnet technology, featuring enterprise-grade smart contracts, comprehensive developer tooling, and professional-grade deployment automation.

## 🚀 Quick Start

### Prerequisites

- **Node.js** 18.0.0 or higher
- **Docker** and Docker Compose
- **Git** for version control
- **Python** 3.8+ (for some utilities)

### Installation

```bash
# Clone the repository
git clone https://github.com/ethanj/supernet-monorepo.git
cd supernet-monorepo

# Install dependencies
npm install

# Setup development environment
npm run setup:dev

# Deploy complete stack
npm run deploy:stack
```

### Verify Installation

```bash
# Validate deployment
npm run validate:deployment

# Run integration tests
npm run test:integration

# Check service status
npm run status:services
```

## 📋 Table of Contents

- [Architecture Overview](#architecture-overview)
- [Features](#features)
- [Installation & Setup](#installation--setup)
- [Development Guide](#development-guide)
- [API Documentation](#api-documentation)
- [Deployment](#deployment)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)

## 🏗️ Architecture Overview

SuperNet implements a multi-layer blockchain infrastructure:

```
┌─────────────────────────────────────────────────────────────┐
│                    Application Layer                        │
├─────────────────────────────────────────────────────────────┤
│  Faucet UI  │  Explorer  │  Demo Environment  │  Admin Tools │
├─────────────────────────────────────────────────────────────┤
│                    Service Layer                            │
├─────────────────────────────────────────────────────────────┤
│ Faucet Backend │ Explorer API │ Performance Monitor │ Utils │
├─────────────────────────────────────────────────────────────┤
│                  Smart Contract Layer                       │
├─────────────────────────────────────────────────────────────┤
│  KeyValueManager  │  Access Control  │  Batch Operations   │
├─────────────────────────────────────────────────────────────┤
│                   Precompile Layer                          │
├─────────────────────────────────────────────────────────────┤
│              Key-Value Store Precompile                     │
├─────────────────────────────────────────────────────────────┤
│                 Avalanche Subnet                            │
└─────────────────────────────────────────────────────────────┘
```

### Core Components

- **Avalanche Subnet**: Custom blockchain with KV precompile
- **Smart Contracts**: Enterprise-grade contracts with role-based access control
- **Faucet System**: Token distribution with rate limiting and security
- **Explorer**: Transaction and block explorer with real-time updates
- **Developer Tools**: Comprehensive testing and deployment automation

## ✨ Features

### 🔐 Enterprise Security

- Role-based access control (RBAC)
- Input validation and sanitization
- Rate limiting and DDoS protection
- Comprehensive audit logging

### ⚡ High Performance

- Gas-optimized smart contracts
- Batch operations for efficiency
- Circuit breaker patterns
- Automatic retry mechanisms

### 🛠️ Developer Experience

- Complete testing framework (Hardhat + Foundry)
- Automated deployment scripts
- Performance monitoring tools
- Comprehensive error handling

### 🎭 Demo & Presentation

- Multiple demo scenarios
- Automated environment setup
- Professional presentation materials
- Real-time monitoring dashboards

## 🔧 Installation & Setup

### Development Environment

1. **Clone and Install**

   ```bash
   git clone https://github.com/ethanj/supernet-monorepo.git
   cd supernet-monorepo
   npm install
   ```

2. **Environment Configuration**

   ```bash
   # Copy environment template
   cp .env.example .env

   # Edit configuration
   nano .env
   ```

3. **Start Development Stack**

   ```bash
   # Start LocalNet
   npm run start:localnet

   # Deploy smart contracts
   npm run deploy:contracts

   # Start all services
   npm run start:services
   ```

### Production Environment

See [Production Deployment Guide](docs/deployment/production-deployment.md) for detailed instructions.

## 👨‍💻 Development Guide

### Project Structure

```
supernet-monorepo/
├── smart-contracts/          # Smart contract development
│   ├── contracts/           # Solidity contracts
│   ├── scripts/            # Deployment scripts
│   ├── test/               # Contract tests
│   └── hardhat.config.ts   # Hardhat configuration
├── tooling/                # Development tools
│   ├── faucet/            # Token faucet service
│   ├── explorer/          # Blockchain explorer
│   └── monitoring/        # Performance monitoring
├── scripts/               # Automation scripts
│   ├── utils/            # Utility libraries
│   ├── demo/             # Demo environment
│   └── performance/      # Performance testing
├── docs/                 # Documentation
└── tests/               # Integration tests
```

### Development Workflow

1. **Create Feature Branch**

   ```bash
   git checkout -b feature/your-feature-name
   ```

2. **Develop and Test**

   ```bash
   # Run unit tests
   npm run test:unit

   # Run integration tests
   npm run test:integration

   # Run performance tests
   npm run test:performance
   ```

3. **Validate Changes**

   ```bash
   # Lint code
   npm run lint

   # Validate deployment
   npm run validate:deployment

   # Run security checks
   npm run security:check
   ```

4. **Submit Pull Request**
   - Ensure all tests pass
   - Update documentation
   - Follow commit message conventions

### Smart Contract Development

```bash
# Navigate to smart contracts
cd smart-contracts

# Compile contracts
npm run compile

# Run tests
npm run test

# Deploy to local network
npm run deploy:local

# Interact with contracts
npm run interact
```

### Available Scripts

| Command | Description |
|---------|-------------|
| `npm run deploy:stack` | Deploy complete infrastructure stack |
| `npm run validate:deployment` | Validate all deployed components |
| `npm run test:integration` | Run comprehensive integration tests |
| `npm run demo:setup` | Setup demo environment |
| `npm run demo:happy-path` | Run stakeholder demo |
| `npm run demo:technical` | Run technical deep dive demo |
| `npm run demo:performance` | Run performance showcase demo |
| `npm run start:localnet` | Start Avalanche LocalNet |
| `npm run start:services` | Start all application services |
| `npm run status:services` | Check service health status |

## 📚 API Documentation

### Smart Contract APIs

#### KeyValueManager Contract

```solidity
// Set a key-value pair
function set(bytes32 key, bytes value) external;

// Get value by key
function get(bytes32 key) external view returns (bytes);

// Check if key exists
function exists(bytes32 key) external view returns (bool);

// Batch operations
function batchSet((bytes32,bytes)[] pairs) external returns ((bool,bytes32,string)[]);
```

### REST APIs

#### Faucet API

```bash
# Request tokens
POST /api/drip
{
  "address": "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6"
}

# Check faucet status
GET /health
```

#### Explorer API

```bash
# Get transaction details
GET /api/v1/transactions/{hash}

# Get block information
GET /api/v1/blocks/{number}

# Health check
GET /api/v1/health
```

For complete API documentation, see [API Reference](docs/api/README.md).

## 🚀 Deployment

### Local Development

```bash
# Quick setup
npm run deploy:stack

# Manual setup
npm run start:localnet
npm run deploy:contracts
npm run start:services
```

### Production Deployment

1. **Infrastructure Setup**

   ```bash
   # Setup cloud infrastructure
   npm run deploy:infrastructure

   # Configure monitoring
   npm run setup:monitoring
   ```

2. **Application Deployment**

   ```bash
   # Deploy to production
   npm run deploy:production

   # Validate deployment
   npm run validate:production
   ```

3. **Post-Deployment**

   ```bash
   # Run health checks
   npm run health:check

   # Setup monitoring alerts
   npm run setup:alerts
   ```

See [Production Deployment Guide](docs/deployment/production-deployment.md) for detailed instructions.

## 🧪 Testing

### Test Categories

- **Unit Tests**: Individual component testing
- **Integration Tests**: Cross-component testing
- **Performance Tests**: Load and stress testing
- **Security Tests**: Vulnerability assessment
- **End-to-End Tests**: Complete workflow testing

### Running Tests

```bash
# All tests
npm test

# Specific test categories
npm run test:unit
npm run test:integration
npm run test:performance
npm run test:security
npm run test:e2e

# Test coverage
npm run test:coverage
```

### Test Configuration

Tests are configured in:

- `jest.config.js` - Jest configuration
- `hardhat.config.ts` - Smart contract tests
- `foundry.toml` - Foundry test configuration

## 🔍 Troubleshooting

### Common Issues

#### Services Not Starting

**Problem**: Services fail to start or become unresponsive

**Solutions**:

```bash
# Check service status
npm run status:services

# Restart services
npm run restart:services

# Check logs
npm run logs:services

# Reset environment
npm run reset:environment
```

#### Smart Contract Deployment Fails

**Problem**: Contract deployment errors

**Solutions**:

```bash
# Check network connectivity
npm run check:network

# Validate configuration
npm run validate:config

# Redeploy contracts
npm run deploy:contracts --force
```

#### Performance Issues

**Problem**: Slow response times or high latency

**Solutions**:

```bash
# Run performance diagnostics
npm run diagnose:performance

# Check resource usage
npm run check:resources

# Optimize configuration
npm run optimize:config
```

### Getting Help

- **Documentation**: Check [docs/](docs/) directory
- **Issues**: Create GitHub issue with detailed description
- **Community**: Join our Discord server
- **Support**: Contact support@supernet.dev

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guide](CONTRIBUTING.md) for details.

### Development Setup

1. Fork the repository
2. Create feature branch
3. Make changes with tests
4. Submit pull request

### Code Standards

- Follow TypeScript/Solidity style guides
- Maintain test coverage >95%
- Update documentation
- Follow commit message conventions

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Avalanche team for subnet technology
- OpenZeppelin for security standards
- Hardhat and Foundry teams for development tools
- Community contributors and testers

---

**SuperNet** - Enterprise Blockchain Infrastructure
*Built with ❤️ for the decentralized future*
