# Testing Best Practices

This guide outlines comprehensive testing strategies and best practices for SuperNet development, ensuring high-quality, reliable code across all components.

## 📋 Testing Philosophy

### Core Principles

- **Test-Driven Development (TDD)**: Write tests before implementation when possible
- **Comprehensive Coverage**: Aim for >95% test coverage
- **Fast Feedback**: Tests should run quickly and provide immediate feedback
- **Reliable Tests**: Tests should be deterministic and not flaky
- **Clear Intent**: Tests should clearly express what they're testing

### Testing Pyramid

```
    /\
   /  \     E2E Tests (Few)
  /____\    
 /      \   Integration Tests (Some)
/__________\ Unit Tests (Many)
```

- **Unit Tests (70%)**: Test individual functions and classes
- **Integration Tests (20%)**: Test component interactions
- **End-to-End Tests (10%)**: Test complete user workflows

## 🧪 Test Categories

### 1. Unit Tests

Test individual functions, classes, and components in isolation.

#### Smart Contract Unit Tests

```typescript
// test/KeyValueManager.test.ts
import { expect } from "chai";
import { ethers } from "hardhat";
import { KeyValueManager } from "../typechain-types";

describe("KeyValueManager", function () {
    let keyValueManager: KeyValueManager;
    let owner: any;
    let writer: any;
    let user: any;

    beforeEach(async function () {
        [owner, writer, user] = await ethers.getSigners();
        
        const KeyValueManagerFactory = await ethers.getContractFactory("KeyValueManager");
        keyValueManager = await KeyValueManagerFactory.deploy();
        await keyValueManager.waitForDeployment();
        
        // Grant writer role
        const WRITER_ROLE = await keyValueManager.WRITER_ROLE();
        await keyValueManager.grantRole(WRITER_ROLE, writer.address);
    });

    describe("set function", function () {
        it("should allow writers to set key-value pairs", async function () {
            const key = ethers.keccak256(ethers.toUtf8Bytes("test-key"));
            const value = ethers.toUtf8Bytes("test-value");

            await expect(keyValueManager.connect(writer).set(key, value))
                .to.emit(keyValueManager, "KeySet")
                .withArgs(key, value, writer.address);

            const storedValue = await keyValueManager.get(key);
            expect(storedValue).to.equal(ethers.hexlify(value));
        });

        it("should reject non-writers", async function () {
            const key = ethers.keccak256(ethers.toUtf8Bytes("test-key"));
            const value = ethers.toUtf8Bytes("test-value");

            await expect(keyValueManager.connect(user).set(key, value))
                .to.be.revertedWith("AccessControl: account");
        });

        it("should handle empty values", async function () {
            const key = ethers.keccak256(ethers.toUtf8Bytes("empty-key"));
            const value = "0x";

            await keyValueManager.connect(writer).set(key, value);
            const storedValue = await keyValueManager.get(key);
            expect(storedValue).to.equal("0x");
        });
    });

    describe("batch operations", function () {
        it("should handle multiple key-value pairs", async function () {
            const pairs = [
                [ethers.keccak256(ethers.toUtf8Bytes("key1")), ethers.toUtf8Bytes("value1")],
                [ethers.keccak256(ethers.toUtf8Bytes("key2")), ethers.toUtf8Bytes("value2")],
                [ethers.keccak256(ethers.toUtf8Bytes("key3")), ethers.toUtf8Bytes("value3")]
            ];

            const results = await keyValueManager.connect(writer).batchSet(pairs);
            
            // Verify all operations succeeded
            for (let i = 0; i < pairs.length; i++) {
                const [key, expectedValue] = pairs[i];
                const storedValue = await keyValueManager.get(key);
                expect(storedValue).to.equal(ethers.hexlify(expectedValue));
            }
        });

        it("should handle partial failures gracefully", async function () {
            // Test with some invalid operations
            const pairs = [
                [ethers.keccak256(ethers.toUtf8Bytes("valid-key")), ethers.toUtf8Bytes("valid-value")],
                [ethers.ZeroHash, ethers.toUtf8Bytes("invalid-key")], // Invalid key
                [ethers.keccak256(ethers.toUtf8Bytes("another-valid")), ethers.toUtf8Bytes("valid")]
            ];

            const results = await keyValueManager.connect(writer).batchSet(pairs);
            
            // Check results array
            expect(results[0][0]).to.be.true; // First operation should succeed
            expect(results[1][0]).to.be.false; // Second should fail
            expect(results[2][0]).to.be.true; // Third should succeed
        });
    });
});
```

#### Utility Function Unit Tests

```typescript
// test/utils/SecurityValidator.test.ts
import { expect } from "chai";
import { securityValidator } from "../../scripts/utils/SecurityValidator";

describe("SecurityValidator", function () {
    describe("validateAddress", function () {
        it("should accept valid Ethereum addresses", function () {
            const validAddresses = [
                "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6",
                "0x0000000000000000000000000000000000000000",
                "0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"
            ];

            validAddresses.forEach(address => {
                expect(() => securityValidator.validateAddress(address)).to.not.throw();
            });
        });

        it("should reject invalid addresses", function () {
            const invalidAddresses = [
                "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b", // Too short
                "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b66", // Too long
                "742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6", // Missing 0x
                "0xGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG", // Invalid characters
                "", // Empty string
                null, // Null
                undefined // Undefined
            ];

            invalidAddresses.forEach(address => {
                expect(() => securityValidator.validateAddress(address)).to.throw();
            });
        });
    });

    describe("sanitizeInput", function () {
        it("should remove dangerous characters", function () {
            const dangerousInputs = [
                "<script>alert('xss')</script>",
                "'; DROP TABLE users; --",
                "../../../etc/passwd"
            ];

            dangerousInputs.forEach(input => {
                const sanitized = securityValidator.sanitizeInput(input);
                expect(sanitized).to.not.contain("<script>");
                expect(sanitized).to.not.contain("DROP TABLE");
                expect(sanitized).to.not.contain("../");
            });
        });
    });
});
```

### 2. Integration Tests

Test interactions between multiple components.

#### Service Integration Tests

```typescript
// test/integration/faucet-integration.test.ts
import { expect } from "chai";
import axios from "axios";
import { ethers } from "ethers";

describe("Faucet Integration", function () {
    const FAUCET_URL = "http://localhost:3000";
    const RPC_URL = "http://localhost:9650/ext/bc/C/rpc";
    let provider: ethers.JsonRpcProvider;

    before(async function () {
        provider = new ethers.JsonRpcProvider(RPC_URL);
        
        // Ensure services are running
        await waitForService(FAUCET_URL + "/health", 30000);
        await waitForService(RPC_URL, 30000);
    });

    it("should successfully drip tokens to valid address", async function () {
        const testAddress = "0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6";
        
        // Get initial balance
        const initialBalance = await provider.getBalance(testAddress);
        
        // Request tokens from faucet
        const response = await axios.post(FAUCET_URL + "/api/drip", {
            address: testAddress
        });
        
        expect(response.status).to.equal(200);
        expect(response.data.success).to.be.true;
        expect(response.data.txHash).to.be.a("string");
        
        // Wait for transaction to be mined
        await waitForTransaction(response.data.txHash);
        
        // Verify balance increased
        const finalBalance = await provider.getBalance(testAddress);
        expect(finalBalance).to.be.gt(initialBalance);
    });

    it("should enforce rate limiting", async function () {
        const testAddress = "0x8ba1f109551bD432803012645Hac136c30C6756";
        
        // First request should succeed
        const response1 = await axios.post(FAUCET_URL + "/api/drip", {
            address: testAddress
        });
        expect(response1.data.success).to.be.true;
        
        // Second request should be rate limited
        try {
            await axios.post(FAUCET_URL + "/api/drip", {
                address: testAddress
            });
            expect.fail("Should have been rate limited");
        } catch (error) {
            expect(error.response.status).to.equal(429);
        }
    });

    async function waitForService(url: string, timeout: number): Promise<void> {
        const startTime = Date.now();
        while (Date.now() - startTime < timeout) {
            try {
                await axios.get(url);
                return;
            } catch (error) {
                await new Promise(resolve => setTimeout(resolve, 1000));
            }
        }
        throw new Error(`Service at ${url} not available within ${timeout}ms`);
    }

    async function waitForTransaction(txHash: string): Promise<void> {
        let receipt = null;
        while (!receipt) {
            receipt = await provider.getTransactionReceipt(txHash);
            if (!receipt) {
                await new Promise(resolve => setTimeout(resolve, 1000));
            }
        }
    }
});
```

### 3. End-to-End Tests

Test complete user workflows from start to finish.

#### Complete User Journey Test

```typescript
// test/e2e/user-journey.test.ts
import { expect } from "chai";
import { ethers } from "ethers";
import axios from "axios";
import { RobustContractWrapper } from "../../scripts/utils/RobustContractWrapper";

describe("Complete User Journey", function () {
    this.timeout(60000); // 60 second timeout for E2E tests

    let provider: ethers.JsonRpcProvider;
    let wallet: ethers.Wallet;
    let contractWrapper: RobustContractWrapper;

    before(async function () {
        // Setup
        provider = new ethers.JsonRpcProvider("http://localhost:9650/ext/bc/C/rpc");
        wallet = new ethers.Wallet(
            "0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027",
            provider
        );

        // Load contract
        const deploymentFile = require("../../smart-contracts/deployments/supernet_local-99999.json");
        const contractAddress = deploymentFile.contracts.KeyValueManager.address;
        const abi = require("../../smart-contracts/artifacts/contracts/KeyValueManager.sol/KeyValueManager.json").abi;

        contractWrapper = new RobustContractWrapper(contractAddress, abi, provider, wallet);
    });

    it("should complete full user journey: faucet -> contract -> explorer", async function () {
        // Step 1: Request tokens from faucet
        const faucetResponse = await axios.post("http://localhost:3000/api/drip", {
            address: wallet.address
        });
        expect(faucetResponse.data.success).to.be.true;

        // Step 2: Store data in smart contract
        const key = ethers.keccak256(ethers.toUtf8Bytes("e2e-test-key"));
        const value = ethers.toUtf8Bytes("E2E test value");

        const receipt = await contractWrapper.write("set", [key, value]);
        expect(receipt.status).to.equal(1);

        // Step 3: Verify data was stored
        const storedValue = await contractWrapper.read("get", [key]);
        expect(storedValue).to.equal(ethers.hexlify(value));

        // Step 4: Verify transaction appears in explorer
        const explorerResponse = await axios.get(
            `http://localhost:4000/api/v1/transactions/${receipt.transactionHash}`
        );
        expect(explorerResponse.status).to.equal(200);
        expect(explorerResponse.data.hash).to.equal(receipt.transactionHash);
    });
});
```

## 🚀 Performance Testing

### Load Testing

```typescript
// test/performance/load-test.ts
import { expect } from "chai";
import { ethers } from "ethers";
import { RobustContractWrapper } from "../../scripts/utils/RobustContractWrapper";

describe("Performance Tests", function () {
    this.timeout(300000); // 5 minute timeout

    let contractWrapper: RobustContractWrapper;

    before(async function () {
        // Setup contract wrapper
        const provider = new ethers.JsonRpcProvider("http://localhost:9650/ext/bc/C/rpc");
        const wallet = new ethers.Wallet(
            "0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027",
            provider
        );

        const deploymentFile = require("../../smart-contracts/deployments/supernet_local-99999.json");
        const contractAddress = deploymentFile.contracts.KeyValueManager.address;
        const abi = require("../../smart-contracts/artifacts/contracts/KeyValueManager.sol/KeyValueManager.json").abi;

        contractWrapper = new RobustContractWrapper(contractAddress, abi, provider, wallet);
    });

    it("should handle concurrent transactions", async function () {
        const concurrentOps = 10;
        const promises = [];

        const startTime = Date.now();

        for (let i = 0; i < concurrentOps; i++) {
            const key = ethers.keccak256(ethers.toUtf8Bytes(`concurrent-key-${i}`));
            const value = ethers.toUtf8Bytes(`concurrent-value-${i}`);
            
            promises.push(contractWrapper.write("set", [key, value]));
        }

        const results = await Promise.all(promises);
        const endTime = Date.now();

        // Verify all transactions succeeded
        results.forEach(receipt => {
            expect(receipt.status).to.equal(1);
        });

        // Performance assertions
        const totalTime = endTime - startTime;
        const avgTime = totalTime / concurrentOps;
        
        console.log(`Concurrent operations: ${concurrentOps}`);
        console.log(`Total time: ${totalTime}ms`);
        console.log(`Average time per operation: ${avgTime}ms`);

        // Assert reasonable performance (adjust thresholds as needed)
        expect(avgTime).to.be.lessThan(5000); // Less than 5 seconds per operation
        expect(totalTime).to.be.lessThan(30000); // Less than 30 seconds total
    });

    it("should handle batch operations efficiently", async function () {
        const batchSize = 50;
        const pairs = [];

        for (let i = 0; i < batchSize; i++) {
            pairs.push([
                ethers.keccak256(ethers.toUtf8Bytes(`batch-key-${i}`)),
                ethers.toUtf8Bytes(`batch-value-${i}`)
            ]);
        }

        const startTime = Date.now();
        const receipt = await contractWrapper.write("batchSet", [pairs]);
        const endTime = Date.now();

        expect(receipt.status).to.equal(1);

        const totalTime = endTime - startTime;
        const timePerOperation = totalTime / batchSize;

        console.log(`Batch size: ${batchSize}`);
        console.log(`Total time: ${totalTime}ms`);
        console.log(`Time per operation: ${timePerOperation}ms`);

        // Batch operations should be more efficient than individual operations
        expect(timePerOperation).to.be.lessThan(100); // Less than 100ms per operation in batch
    });
});
```

## 🔧 Test Configuration

### Jest Configuration

```javascript
// jest.config.js
module.exports = {
    preset: 'ts-jest',
    testEnvironment: 'node',
    roots: ['<rootDir>/test'],
    testMatch: ['**/__tests__/**/*.ts', '**/?(*.)+(spec|test).ts'],
    transform: {
        '^.+\\.ts$': 'ts-jest',
    },
    collectCoverageFrom: [
        'scripts/**/*.{ts,js}',
        'smart-contracts/scripts/**/*.{ts,js}',
        '!**/*.d.ts',
        '!**/node_modules/**',
        '!**/test/**',
    ],
    coverageThreshold: {
        global: {
            branches: 95,
            functions: 95,
            lines: 95,
            statements: 95,
        },
    },
    setupFilesAfterEnv: ['<rootDir>/test/setup.ts'],
    testTimeout: 30000,
};
```

### Test Setup

```typescript
// test/setup.ts
import { config } from 'dotenv';

// Load test environment variables
config({ path: '.env.test' });

// Global test setup
beforeAll(async () => {
    // Setup test database, start services, etc.
    console.log('Setting up test environment...');
});

afterAll(async () => {
    // Cleanup test environment
    console.log('Cleaning up test environment...');
});

// Global error handler for unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
    console.error('Unhandled Rejection at:', promise, 'reason:', reason);
    process.exit(1);
});
```

## 📊 Test Execution

### Running Tests

```bash
# Run all tests
npm test

# Run specific test categories
npm run test:unit
npm run test:integration
npm run test:e2e
npm run test:performance

# Run tests with coverage
npm run test:coverage

# Run tests in watch mode
npm run test:watch

# Run tests for specific files
npm test -- --testPathPattern=KeyValueManager

# Run tests with verbose output
npm test -- --verbose
```

### Continuous Integration

```yaml
# .github/workflows/test.yml
name: Test Suite

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Setup Node.js
      uses: actions/setup-node@v3
      with:
        node-version: '18'
        cache: 'npm'
    
    - name: Install dependencies
      run: npm ci
    
    - name: Start test environment
      run: npm run deploy:stack
    
    - name: Run unit tests
      run: npm run test:unit
    
    - name: Run integration tests
      run: npm run test:integration
    
    - name: Run E2E tests
      run: npm run test:e2e
    
    - name: Upload coverage reports
      uses: codecov/codecov-action@v3
```

## 🎯 Best Practices Summary

### Do's

- ✅ Write tests before or alongside implementation
- ✅ Use descriptive test names that explain the scenario
- ✅ Follow the AAA pattern (Arrange, Act, Assert)
- ✅ Test both happy paths and error cases
- ✅ Use proper setup and teardown
- ✅ Mock external dependencies appropriately
- ✅ Maintain high test coverage (>95%)
- ✅ Keep tests fast and reliable

### Don'ts

- ❌ Don't test implementation details
- ❌ Don't write flaky tests that sometimes fail
- ❌ Don't skip error case testing
- ❌ Don't use real external services in tests
- ❌ Don't write tests that depend on each other
- ❌ Don't ignore test failures
- ❌ Don't write overly complex test logic

---

**Testing is not just about finding bugs - it's about building confidence in our code and enabling fearless refactoring.**
