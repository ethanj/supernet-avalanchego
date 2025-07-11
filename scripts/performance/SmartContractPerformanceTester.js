#!/usr/bin/env node

/**
 * Smart Contract Performance Testing Module
 *
 * Focused testing for KeyValueManager smart contract performance
 * Following clean code principles with functions under 40 lines
 */

const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');
const { RobustContractWrapper } = require('../utils/RobustContractWrapper');
const { setupGlobalErrorHandling } = require('../utils/ErrorHandler');

// Configuration constants
const CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  contractsPath: path.join(__dirname, '../../smart-contracts')
};

// Smart Contract ABI - focused on performance testing methods
const KEY_VALUE_MANAGER_ABI = [
  'function set(bytes32 key, bytes value) external',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function deleteKey(bytes32 key) external',
  'function batchSet((bytes32,bytes)[] pairs) external returns ((bool,bytes32,string)[])',
  'function version() external view returns (string)'
];

class SmartContractPerformanceTester {
  constructor() {
    this.contractAddress = null;
    this.results = {};
    this.errorHandler = setupGlobalErrorHandling();
    this.contractWrapper = null;
  }

  /**
   * Load deployed contract address from deployment file
   * @returns {boolean} Success status
   */
  async loadContractAddress() {
    try {
      const deploymentFilePath = this.getDeploymentFilePath();
      if (!fs.existsSync(deploymentFilePath)) {
        return false;
      }

      const deployment = JSON.parse(fs.readFileSync(deploymentFilePath, 'utf8'));
      this.contractAddress = deployment.contracts?.KeyValueManager?.address;
      return !!this.contractAddress;
    } catch (error) {
      console.error(`Failed to load contract address: ${error.message}`);
      return false;
    }
  }

  /**
   * Get deployment file path
   * @returns {string} File path
   */
  getDeploymentFilePath() {
    return path.join(CONFIG.contractsPath, 'deployments', 'supernet_local-99999.json');
  }

  /**
   * Create robust contract wrapper for testing
   * @returns {RobustContractWrapper} Contract wrapper instance
   */
  async createContractInstance() {
    const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
    const wallet = new ethers.Wallet(CONFIG.testPrivateKey, provider);

    this.contractWrapper = new RobustContractWrapper(
      this.contractAddress,
      KEY_VALUE_MANAGER_ABI,
      provider,
      wallet
    );

    return this.contractWrapper;
  }

  /**
   * Test single contract operation performance
   * @param {ethers.Contract} contract Contract instance
   * @param {string} operation Operation name
   * @param {bytes32} testKey Test key
   * @param {bytes} testValue Test value
   * @returns {Object} Performance metrics
   */
  async testSingleOperation(contract, operation, testKey, testValue) {
    const times = [];
    const iterations = 3; // Keep small for focused testing

    for (let i = 0; i < iterations; i++) {
      const startTime = Date.now();

      try {
        await this.executeOperation(contract, operation, testKey, testValue);
        times.push(Date.now() - startTime);
      } catch (error) {
        console.warn(`Operation ${operation} iteration ${i} failed: ${error.message}`);
      }
    }

    return this.calculateMetrics(times);
  }

  /**
   * Execute specific contract operation using robust wrapper
   * @param {RobustContractWrapper} contractWrapper Contract wrapper instance
   * @param {string} operation Operation name
   * @param {bytes32} testKey Test key
   * @param {bytes} testValue Test value
   */
  async executeOperation(contractWrapper, operation, testKey, testValue) {
    switch (operation) {
      case 'set':
        await contractWrapper.write('set', [testKey, testValue]);
        break;
      case 'get':
        await contractWrapper.read('get', [testKey]);
        break;
      case 'exists':
        await contractWrapper.read('exists', [testKey]);
        break;
      default:
        throw new Error(`Unknown operation: ${operation}`);
    }
  }

  /**
   * Calculate performance metrics from timing data
   * @param {number[]} times Array of execution times
   * @returns {Object} Calculated metrics
   */
  calculateMetrics(times) {
    if (times.length === 0) {
      return { error: 'No successful operations' };
    }

    return {
      average: times.reduce((a, b) => a + b, 0) / times.length,
      min: Math.min(...times),
      max: Math.max(...times),
      samples: times.length
    };
  }

  /**
   * Test batch operation performance using robust wrapper
   * @param {RobustContractWrapper} contractWrapper Contract wrapper instance
   * @param {number} batchSize Number of operations in batch
   * @returns {Object} Performance metrics
   */
  async testBatchOperation(contractWrapper, batchSize) {
    const pairs = this.createTestPairs(batchSize);
    const startTime = Date.now();

    try {
      const receipt = await contractWrapper.write('batchSet', [pairs]);
      const duration = Date.now() - startTime;

      return {
        duration,
        gasUsed: receipt.gasUsed.toString(),
        throughput: (batchSize / duration) * 1000,
        gasPerOperation: Number(receipt.gasUsed) / batchSize
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Create test key-value pairs for batch operations
   * @param {number} count Number of pairs to create
   * @returns {Array} Array of key-value pairs
   */
  createTestPairs(count) {
    const pairs = [];
    for (let i = 0; i < count; i++) {
      pairs.push([
        ethers.keccak256(ethers.toUtf8Bytes(`batch-key-${i}-${Date.now()}`)),
        ethers.toUtf8Bytes(`Batch value ${i}`)
      ]);
    }
    return pairs;
  }

  /**
   * Test gas consumption for contract operations using robust wrapper
   * @param {RobustContractWrapper} contractWrapper Contract wrapper instance
   * @returns {Object} Gas consumption metrics
   */
  async testGasConsumption(contractWrapper) {
    const testKey = ethers.keccak256(ethers.toUtf8Bytes(`gas-test-${Date.now()}`));
    const testValue = ethers.toUtf8Bytes('Gas test value');

    try {
      // Test set operation gas
      const setReceipt = await contractWrapper.write('set', [testKey, testValue]);

      // Test read operations gas estimates
      const getGasEstimate = await contractWrapper.estimateGas('get', [testKey]);
      const existsGasEstimate = await contractWrapper.estimateGas('exists', [testKey]);

      return {
        set: {
          gasUsed: setReceipt.gasUsed.toString(),
          gasPrice: setReceipt.gasPrice?.toString() || 'N/A'
        },
        get: { gasEstimate: getGasEstimate.toString() },
        exists: { gasEstimate: existsGasEstimate.toString() }
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Run comprehensive smart contract performance tests
   * @returns {Object} Complete test results
   */
  async runPerformanceTests() {
    if (!this.contractAddress) {
      return { error: 'No contract address available' };
    }

    try {
      const contractWrapper = await this.createContractInstance();
      const testKey = ethers.keccak256(ethers.toUtf8Bytes(`perf-test-${Date.now()}`));
      const testValue = ethers.toUtf8Bytes('Performance test value');

      // Test individual operations
      const operations = ['set', 'get', 'exists'];
      const singleOpResults = {};

      for (const operation of operations) {
        singleOpResults[operation] = await this.testSingleOperation(
          contractWrapper, operation, testKey, testValue
        );
      }

      // Test batch operations
      const batchSizes = [3, 5, 10];
      const batchResults = {};

      for (const size of batchSizes) {
        batchResults[`batch_${size}`] = await this.testBatchOperation(contractWrapper, size);
      }

      // Test gas consumption
      const gasResults = await this.testGasConsumption(contractWrapper);

      return {
        singleOperations: singleOpResults,
        batchOperations: batchResults,
        gasConsumption: gasResults,
        contractAddress: this.contractAddress
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Log performance results in a readable format
   * @param {Object} results Test results
   */
  logResults(results) {
    console.log('🔧 Smart Contract Performance Results:');

    if (results.error) {
      console.log(`❌ Error: ${results.error}`);
      return;
    }

    console.log(`📋 Contract: ${results.contractAddress}`);

    // Log single operation results
    Object.entries(results.singleOperations).forEach(([op, metrics]) => {
      if (metrics.error) {
        console.log(`   ${op}: Error - ${metrics.error}`);
      } else {
        console.log(`   ${op}: avg ${metrics.average.toFixed(2)}ms (${metrics.samples} samples)`);
      }
    });

    // Log batch operation results
    Object.entries(results.batchOperations).forEach(([batch, metrics]) => {
      if (metrics.error) {
        console.log(`   ${batch}: Error - ${metrics.error}`);
      } else {
        console.log(`   ${batch}: ${metrics.duration}ms, ${metrics.throughput.toFixed(2)} ops/sec`);
      }
    });

    // Log gas consumption
    if (results.gasConsumption.error) {
      console.log(`   Gas: Error - ${results.gasConsumption.error}`);
    } else {
      console.log(`   Gas - Set: ${results.gasConsumption.set.gasUsed}, Get: ${results.gasConsumption.get.gasEstimate}`);
    }
  }
}

module.exports = SmartContractPerformanceTester;
