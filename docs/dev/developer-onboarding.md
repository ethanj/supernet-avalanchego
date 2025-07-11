# Developer Onboarding Guide

Welcome to SuperNet! This guide will help you get up and running with SuperNet development in under 30 minutes.

## 🎯 Learning Objectives

By the end of this guide, you will:

- ✅ Have a complete SuperNet development environment running
- ✅ Understand the architecture and key components
- ✅ Deploy and interact with smart contracts
- ✅ Build your first SuperNet application
- ✅ Know where to find help and resources

## 📋 Prerequisites

### Required Knowledge

- **JavaScript/TypeScript**: Intermediate level
- **Blockchain Basics**: Understanding of transactions, addresses, gas
- **Smart Contracts**: Basic Solidity knowledge helpful
- **Command Line**: Comfortable with terminal/command prompt

### System Requirements

- **Node.js**: 18.0.0 or higher
- **Git**: Latest version
- **Docker**: 20.10+ (for local blockchain)
- **Code Editor**: VS Code recommended

## 🚀 Quick Setup (5 minutes)

### 1. Clone and Install

```bash
# Clone the repository
git clone https://github.com/ethanj/supernet-monorepo.git
cd supernet-monorepo

# Install dependencies
npm install

# Verify installation
npm run --version
```

### 2. Start Development Environment

```bash
# Start the complete development stack
npm run deploy:stack

# This will:
# - Start LocalNet (5-node Avalanche network)
# - Deploy smart contracts
# - Start faucet service
# - Start block explorer
# - Run validation tests
```

### 3. Verify Everything Works

```bash
# Check all services are running
npm run status:services

# Run integration tests
npm run test:integration

# Expected output: All services healthy ✅
```

## 🏗️ Architecture Deep Dive (10 minutes)

### System Overview

SuperNet consists of four main layers:

```
┌─────────────────────────────────────────┐
│           Application Layer             │  ← Your apps go here
├─────────────────────────────────────────┤
│            Service Layer                │  ← Faucet, Explorer, APIs
├─────────────────────────────────────────┤
│         Smart Contract Layer           │  ← Business logic
├─────────────────────────────────────────┤
│    Avalanche Subnet + KV Precompile    │  ← Blockchain infrastructure
└─────────────────────────────────────────┘
```

### Key Components

#### 1. Avalanche Subnet

- **Purpose**: Custom blockchain optimized for key-value storage
- **Features**: 5-node LocalNet for development
- **RPC Endpoint**: `http://localhost:9650/ext/bc/C/rpc`

#### 2. KV Precompile

- **Purpose**: Native key-value storage at the blockchain level
- **Address**: `0x0300000000000000000000000000000000000001`
- **Benefits**: Gas-efficient storage operations

#### 3. Smart Contracts

- **KeyValueManager**: Main contract for application logic
- **Features**: Role-based access, batch operations, emergency controls
- **Location**: `smart-contracts/contracts/`

#### 4. Application Services

- **Faucet**: Token distribution for testing
- **Explorer**: Transaction and block explorer
- **Monitoring**: Performance and health monitoring

### Development Workflow

```mermaid
graph LR
    A[Write Code] --> B[Test Locally]
    B --> C[Deploy to LocalNet]
    C --> D[Integration Test]
    D --> E[Deploy to Testnet]
    E --> F[Production Deploy]
```

## 💻 Your First Smart Contract (10 minutes)

### 1. Explore Existing Contracts

```bash
# Navigate to smart contracts
cd smart-contracts

# View the main contract
cat contracts/KeyValueManager.sol

# Check deployment configuration
cat hardhat.config.ts
```

### 2. Deploy and Interact

```bash
# Compile contracts
npm run compile

# Deploy to LocalNet
npm run deploy:local

# Interact with deployed contract
npm run interact
```

### 3. Create Your Own Contract

Create `contracts/MyFirstContract.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./KeyValueManager.sol";

contract MyFirstContract {
    KeyValueManager public kvManager;
    
    constructor(address _kvManager) {
        kvManager = KeyValueManager(_kvManager);
    }
    
    function storeMessage(string memory message) external {
        bytes32 key = keccak256(abi.encodePacked("message", msg.sender));
        kvManager.set(key, abi.encode(message));
    }
    
    function getMessage() external view returns (string memory) {
        bytes32 key = keccak256(abi.encodePacked("message", msg.sender));
        bytes memory data = kvManager.get(key);
        return abi.decode(data, (string));
    }
}
```

### 4. Deploy Your Contract

Create `scripts/deploy-my-contract.ts`:

```typescript
import { ethers } from "hardhat";

async function main() {
    // Get the KeyValueManager address
    const kvManagerAddress = "0x..."; // From deployment output
    
    // Deploy your contract
    const MyFirstContract = await ethers.getContractFactory("MyFirstContract");
    const myContract = await MyFirstContract.deploy(kvManagerAddress);
    
    await myContract.waitForDeployment();
    
    console.log("MyFirstContract deployed to:", await myContract.getAddress());
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
```

```bash
# Deploy your contract
npx hardhat run scripts/deploy-my-contract.ts --network local
```

## 🌐 Building Your First DApp (10 minutes)

### 1. Frontend Setup

Create a simple HTML file to interact with your contract:

```html
<!DOCTYPE html>
<html>
<head>
    <title>My First SuperNet DApp</title>
    <script src="https://cdn.ethers.io/lib/ethers-5.7.2.umd.min.js"></script>
</head>
<body>
    <h1>SuperNet Message DApp</h1>
    
    <div>
        <input type="text" id="messageInput" placeholder="Enter your message">
        <button onclick="storeMessage()">Store Message</button>
    </div>
    
    <div>
        <button onclick="getMessage()">Get My Message</button>
        <p id="messageOutput"></p>
    </div>

    <script>
        const RPC_URL = 'http://localhost:9650/ext/bc/C/rpc';
        const CONTRACT_ADDRESS = '0x...'; // Your contract address
        const CONTRACT_ABI = [
            "function storeMessage(string memory message) external",
            "function getMessage() external view returns (string memory)"
        ];

        let provider, signer, contract;

        async function init() {
            if (typeof window.ethereum !== 'undefined') {
                provider = new ethers.providers.Web3Provider(window.ethereum);
                await provider.send("eth_requestAccounts", []);
                signer = provider.getSigner();
            } else {
                provider = new ethers.providers.JsonRpcProvider(RPC_URL);
                // Use a test private key for demo
                signer = new ethers.Wallet('0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027', provider);
            }
            
            contract = new ethers.Contract(CONTRACT_ADDRESS, CONTRACT_ABI, signer);
        }

        async function storeMessage() {
            const message = document.getElementById('messageInput').value;
            try {
                const tx = await contract.storeMessage(message);
                await tx.wait();
                alert('Message stored successfully!');
            } catch (error) {
                alert('Error: ' + error.message);
            }
        }

        async function getMessage() {
            try {
                const message = await contract.getMessage();
                document.getElementById('messageOutput').textContent = message;
            } catch (error) {
                alert('Error: ' + error.message);
            }
        }

        // Initialize when page loads
        window.onload = init;
    </script>
</body>
</html>
```

### 2. Test Your DApp

```bash
# Start a simple HTTP server
python3 -m http.server 8080

# Open http://localhost:8080 in your browser
# Connect MetaMask to http://localhost:9650/ext/bc/C/rpc
# Test storing and retrieving messages
```

## 🧪 Testing Your Code (5 minutes)

### 1. Write Unit Tests

Create `test/MyFirstContract.test.ts`:

```typescript
import { expect } from "chai";
import { ethers } from "hardhat";

describe("MyFirstContract", function () {
    let kvManager: any;
    let myContract: any;
    let owner: any;

    beforeEach(async function () {
        [owner] = await ethers.getSigners();
        
        // Deploy KeyValueManager first
        const KVManager = await ethers.getContractFactory("KeyValueManager");
        kvManager = await KVManager.deploy();
        
        // Deploy your contract
        const MyFirstContract = await ethers.getContractFactory("MyFirstContract");
        myContract = await MyFirstContract.deploy(await kvManager.getAddress());
    });

    it("Should store and retrieve messages", async function () {
        const message = "Hello SuperNet!";
        
        // Store message
        await myContract.storeMessage(message);
        
        // Retrieve message
        const retrievedMessage = await myContract.getMessage();
        expect(retrievedMessage).to.equal(message);
    });
});
```

### 2. Run Tests

```bash
# Run your tests
npm run test

# Run with coverage
npm run test:coverage
```

## 🔧 Development Tools

### Essential Commands

```bash
# Development workflow
npm run deploy:stack          # Start everything
npm run validate:deployment   # Check all services
npm run test:integration     # Run integration tests

# Smart contract development
cd smart-contracts
npm run compile              # Compile contracts
npm run test                # Run contract tests
npm run deploy:local        # Deploy to LocalNet

# Debugging and monitoring
npm run logs:services       # View service logs
npm run status:services     # Check service health
npm run demo:setup         # Setup demo environment
```

### VS Code Extensions

Install these recommended extensions:

- **Solidity**: Syntax highlighting for smart contracts
- **Hardhat**: Solidity development tools
- **Thunder Client**: API testing
- **GitLens**: Enhanced Git integration

### Browser Setup

1. **Install MetaMask**: Browser extension for wallet functionality
2. **Add SuperNet Network**:
   - Network Name: SuperNet Local
   - RPC URL: `http://localhost:9650/ext/bc/C/rpc`
   - Chain ID: 99999
   - Currency Symbol: AVAX

## 📚 Learning Resources

### Documentation

- **[API Reference](../api/README.md)**: Complete API documentation
- **[Architecture Guide](../architecture/README.md)**: Deep dive into system design
- **[Deployment Guide](../deployment/production-deployment.md)**: Production deployment
- **[Testing Guide](../testing/README.md)**: Comprehensive testing strategies

### Code Examples

- **[Smart Contract Examples](../../smart-contracts/examples/)**: Sample contracts
- **[Integration Examples](../../examples/)**: Full application examples
- **[Demo Applications](../../scripts/demo/)**: Working demo scenarios

### External Resources

- **[Avalanche Documentation](https://docs.avax.network/)**: Avalanche platform docs
- **[Hardhat Documentation](https://hardhat.org/docs)**: Smart contract development
- **[Ethers.js Documentation](https://docs.ethers.io/)**: JavaScript blockchain library
- **[Solidity Documentation](https://docs.soliditylang.org/)**: Smart contract language

## 🆘 Getting Help

### Common Issues

#### LocalNet Won't Start

```bash
# Check Docker is running
docker ps

# Reset environment
npm run reset:environment
npm run deploy:stack
```

#### Smart Contract Deployment Fails

```bash
# Check network connectivity
npm run check:network

# Verify configuration
npm run validate:config

# Force redeploy
npm run deploy:contracts --force
```

#### Tests Failing

```bash
# Clean and reinstall
npm run clean
npm install
npm run test
```

### Support Channels

- **GitHub Issues**: Report bugs and request features
- **Discord**: Real-time community support
- **Documentation**: Comprehensive guides and references
- **Stack Overflow**: Tag questions with `supernet`

## 🎯 Next Steps

### Beginner Projects

1. **Message Board**: Build a decentralized message board
2. **Token Tracker**: Create a simple token balance tracker
3. **Voting System**: Implement a basic voting mechanism

### Intermediate Projects

1. **NFT Marketplace**: Build an NFT trading platform
2. **DeFi Protocol**: Create a simple lending/borrowing system
3. **DAO Platform**: Implement decentralized governance

### Advanced Projects

1. **Cross-Chain Bridge**: Connect SuperNet to other blockchains
2. **Layer 2 Solution**: Build scaling solutions
3. **Custom Precompiles**: Extend blockchain functionality

### Contributing

1. **Fork the Repository**: Start contributing to SuperNet
2. **Join the Community**: Participate in discussions and planning
3. **Write Documentation**: Help improve developer resources
4. **Build Tools**: Create developer productivity tools

---

**Welcome to the SuperNet developer community!** 🎉

*Ready to build the future of decentralized applications? Let's get started!*
