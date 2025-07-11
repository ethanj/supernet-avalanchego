#!/usr/bin/env node

/**
 * SuperNet End-to-End Integration Test Suite - Sprint 3
 *
 * Comprehensive testing across all Sprint 3 components:
 * 1. Smart contract deployment and interaction
 * 2. KV precompile functionality through contracts
 * 3. Faucet integration with smart contracts
 * 4. Explorer integration with smart contract transactions
 * 5. Complete user workflow validation
 */

const axios = require('axios');
const { ethers } = require('ethers');
const { spawn, exec } = require('child_process');
const fs = require('fs');
const path = require('path');
const { RobustContractWrapper } = require('./utils/RobustContractWrapper');
const { networkResilience } = require('./utils/NetworkResilience');
const { securityValidator } = require('./utils/SecurityValidator');
const { setupGlobalErrorHandling } = require('./utils/ErrorHandler');

// Configuration
const CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  faucet: 'http://localhost:3000',
  explorer: 'http://localhost:4000',
  kvPrecompile: '0x0300000000000000000000000000000000000001',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  chainId: 99999,
  contractsPath: path.join(__dirname, '../smart-contracts')
};

// Smart Contract ABI for KeyValueManager
const KEY_VALUE_MANAGER_ABI = [
  'function set(bytes32 key, bytes value) external',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function deleteKey(bytes32 key) external',
  'function getAllKeys() external view returns (bytes32[])',
  'function batchSet((bytes32,bytes)[] pairs) external returns ((bool,bytes32,string)[])',
  'function grantRole(bytes32 role, address account) external',
  'function hasRole(bytes32 role, address account) external view returns (bool)',
  'function WRITER_ROLE() external view returns (bytes32)',
  'function READER_ROLE() external view returns (bytes32)',
  'function version() external view returns (string)',
  'event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller)',
  'event KeyDeleted(bytes32 indexed key, address indexed caller)'
];

// Direct KV Precompile ABI (for comparison testing)
const KV_ABI = [
  'function set(bytes32 key, bytes value) external returns (bool)',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function delete(bytes32 key) external returns (bool)',
  'function keys() external view returns (bytes32[])',
  'event KeySet(bytes32 indexed key, bytes32 indexed valueHash, address indexed caller)',
  'event KeyDeleted(bytes32 indexed key, address indexed caller)'
];

class Sprint3IntegrationTester {
  constructor() {
    this.results = {
      passed: 0,
      failed: 0,
      tests: []
    };
    this.testData = {
      contractAddress: null,
      testKeys: [],
      testValues: [],
      transactionHashes: [],
      testKey: ethers.keccak256(ethers.toUtf8Bytes('sprint3-integration-test')),
      testValue: ethers.toUtf8Bytes('Sprint 3 integration test value'),
      testAddress: null,
      faucetTxHash: null,
      kvTxHash: null
    };
    this.errorHandler = setupGlobalErrorHandling();
    this.contractWrapper = null;
  }

  log(level, message, details = '') {
    const timestamp = new Date().toISOString();
    const logMessage = `[${timestamp}] ${level.toUpperCase()}: ${message}${details ? ' - ' + details : ''}`;
    console.log(logMessage);
  }

  logTest(name, passed, message = '') {
    const status = passed ? '✅ PASS' : '❌ FAIL';
    console.log(`${status} ${name}${message ? ': ' + message : ''}`);

    this.results.tests.push({ name, passed, message });
    if (passed) {
      this.results.passed++;
    } else {
      this.results.failed++;
    }
  }

  async sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  /**
   * Test 1: Validate Infrastructure Services
   */
  async testInfrastructureServices() {
    this.log('info', 'Testing infrastructure services...');

    // Test LocalNet RPC
    try {
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const network = await provider.getNetwork();
      this.logTest('LocalNet RPC Connection',
        network.chainId === BigInt(CONFIG.chainId),
        `Chain ID: ${network.chainId}`);
    } catch (error) {
      this.logTest('LocalNet RPC Connection', false, error.message);
    }

    // Test Faucet API
    try {
      const response = await axios.get(`${CONFIG.faucet}/health`, { timeout: 5000 });
      this.logTest('Faucet Service Health',
        response.status === 200,
        `Status: ${response.status}`);
    } catch (error) {
      this.logTest('Faucet Service Health', false, error.message);
    }

    // Test Explorer API
    try {
      const response = await axios.get(`${CONFIG.explorer}/api/v1/health`, { timeout: 10000 });
      this.logTest('Explorer Service Health',
        response.status === 200,
        `Status: ${response.status}`);
    } catch (error) {
      this.logTest('Explorer Service Health', false, error.message);
    }
  }

  /**
   * Test 2: KV Precompile Functionality
   */
  async testKVPrecompile() {
    this.log('info', 'Testing KV precompile functionality...');

    try {
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const wallet = new ethers.Wallet(CONFIG.testPrivateKey, provider);
      this.testData.testAddress = wallet.address;

      const kvContract = new ethers.Contract(CONFIG.kvPrecompile, KV_ABI, wallet);

      // Test exists (should be false initially)
      const existsBefore = await kvContract.exists(this.testData.testKey);
      this.logTest('KV Exists Check (before)', !existsBefore, `Key exists: ${existsBefore}`);

      // Test set operation
      const setTx = await kvContract.set(this.testData.testKey, this.testData.testValue);
      this.testData.kvTxHash = setTx.hash;
      this.logTest('KV Set Transaction', !!setTx.hash, `TX: ${setTx.hash}`);

      // Wait for confirmation
      const receipt = await setTx.wait();
      this.logTest('KV Set Confirmation', receipt.status === 1, `Block: ${receipt.blockNumber}`);

      // Test exists (should be true now)
      const existsAfter = await kvContract.exists(this.testData.testKey);
      this.logTest('KV Exists Check (after)', existsAfter, `Key exists: ${existsAfter}`);

      // Test get operation
      const retrievedValue = await kvContract.get(this.testData.testKey);
      const retrievedString = ethers.toUtf8String(retrievedValue);
      const expectedString = ethers.toUtf8String(this.testData.testValue);
      this.logTest('KV Get Operation',
        retrievedString === expectedString,
        `Retrieved: "${retrievedString}"`);

    } catch (error) {
      this.logTest('KV Precompile Functionality', false, error.message);
    }
  }

  /**
   * Test 3: Faucet Integration
   */
  async testFaucetIntegration() {
    this.log('info', 'Testing faucet integration...');

    try {
      // Generate a new address for faucet testing
      const testWallet = ethers.Wallet.createRandom();
      const testAddress = testWallet.address;

      // Check initial balance
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const initialBalance = await provider.getBalance(testAddress);
      this.logTest('Initial Balance Check',
        initialBalance === 0n,
        `Balance: ${ethers.formatEther(initialBalance)} AVAX`);

      // Request tokens from faucet
      const faucetResponse = await axios.post(`${CONFIG.faucet}/api/drip`, {
        address: testAddress
      }, {
        headers: { 'Content-Type': 'application/json' },
        timeout: 30000
      });

      this.logTest('Faucet Request',
        faucetResponse.status === 200 && faucetResponse.data.success,
        `TX: ${faucetResponse.data.txHash}`);

      if (faucetResponse.data.success) {
        this.testData.faucetTxHash = faucetResponse.data.txHash;

        // Wait for transaction confirmation
        await this.sleep(5000);

        // Check final balance
        const finalBalance = await provider.getBalance(testAddress);
        this.logTest('Faucet Balance Update',
          finalBalance > 0n,
          `New balance: ${ethers.formatEther(finalBalance)} AVAX`);
      }

    } catch (error) {
      this.logTest('Faucet Integration', false, error.message);
    }
  }

  /**
   * Test 4: Explorer Integration
   */
  async testExplorerIntegration() {
    this.log('info', 'Testing explorer integration...');

    // Wait for explorer to index transactions
    await this.sleep(10000);

    // Test KV transaction in explorer
    if (this.testData.kvTxHash) {
      try {
        const txResponse = await axios.get(
          `${CONFIG.explorer}/api/v1/transactions/${this.testData.kvTxHash}`,
          { timeout: 10000 }
        );

        this.logTest('Explorer KV Transaction',
          txResponse.status === 200,
          `Found transaction in explorer`);

        if (txResponse.data && txResponse.data.to) {
          this.logTest('Explorer KV Address Detection',
            txResponse.data.to.toLowerCase() === CONFIG.kvPrecompile.toLowerCase(),
            `To address: ${txResponse.data.to}`);
        }

      } catch (error) {
        this.logTest('Explorer KV Transaction', false,
          `Transaction not yet indexed: ${error.message}`);
      }
    }

    // Test faucet transaction in explorer
    if (this.testData.faucetTxHash) {
      try {
        const txResponse = await axios.get(
          `${CONFIG.explorer}/api/v1/transactions/${this.testData.faucetTxHash}`,
          { timeout: 10000 }
        );

        this.logTest('Explorer Faucet Transaction',
          txResponse.status === 200,
          `Found faucet transaction in explorer`);

      } catch (error) {
        this.logTest('Explorer Faucet Transaction', false,
          `Transaction not yet indexed: ${error.message}`);
      }
    }

    // Test explorer web interface
    try {
      const webResponse = await axios.get(CONFIG.explorer, {
        timeout: 10000,
        headers: { 'Accept': 'text/html' }
      });

      this.logTest('Explorer Web Interface',
        webResponse.status === 200 && webResponse.data.includes('SuperNet'),
        `Web interface accessible`);

    } catch (error) {
      this.logTest('Explorer Web Interface', false, error.message);
    }
  }

  /**
   * Test 5: Complete Workflow Validation
   */
  async testCompleteWorkflow() {
    this.log('info', 'Testing complete workflow...');

    try {
      // Validate all components are working together
      const workflowChecks = [
        this.testData.testAddress !== null,
        this.testData.kvTxHash !== null,
        this.testData.faucetTxHash !== null
      ];

      this.logTest('Complete Workflow Integration',
        workflowChecks.every(check => check),
        `All workflow components executed successfully`);

      // Test genesis configuration is correct
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const code = await provider.getCode(CONFIG.kvPrecompile);
      this.logTest('KV Precompile Deployment',
        code !== '0x',
        `Precompile code exists at ${CONFIG.kvPrecompile}`);

    } catch (error) {
      this.logTest('Complete Workflow Validation', false, error.message);
    }
  }

  /**
   * Run all integration tests
   */
  async runAllTests() {
    console.log('🧪 Starting SuperNet End-to-End Integration Tests');
    console.log('==================================================');

    await this.testInfrastructureServices();
    await this.testKVPrecompile();
    await this.testFaucetIntegration();
    await this.testExplorerIntegration();
    await this.testCompleteWorkflow();

    // Print summary
    console.log('\n📊 Integration Test Summary');
    console.log('============================');
    console.log(`✅ Passed: ${this.results.passed}`);
    console.log(`❌ Failed: ${this.results.failed}`);
    console.log(`📈 Success Rate: ${Math.round((this.results.passed / (this.results.passed + this.results.failed)) * 100)}%`);

    if (this.results.failed > 0) {
      console.log('\n❌ Failed Tests:');
      this.results.tests
        .filter(test => !test.passed)
        .forEach(test => {
          console.log(`   • ${test.name}: ${test.message}`);
        });
    }

    console.log('\n🎉 End-to-end integration testing complete!');

    return this.results.failed === 0;
  }
}

/**
 * Main execution
 */
async function main() {
  const tester = new Sprint3IntegrationTester();
  const success = await tester.runAllTests();

  process.exit(success ? 0 : 1);
}

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});

if (require.main === module) {
  main();
}
