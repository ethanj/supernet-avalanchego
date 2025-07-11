#!/usr/bin/env node

/**
 * Direct Precompile Performance Testing Module
 * 
 * Focused testing for direct KV precompile performance
 * Following clean code principles with functions under 40 lines
 */

const { ethers } = require('ethers');

// Configuration constants
const CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  kvPrecompile: '0x0300000000000000000000000000000000000001',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027'
};

// Direct KV Precompile ABI
const KV_PRECOMPILE_ABI = [
  'function set(bytes32 key, bytes value) external returns (bool)',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function delete(bytes32 key) external returns (bool)',
  'function keys() external view returns (bytes32[])'
];

class PrecompilePerformanceTester {
  constructor() {
    this.results = {};
  }

  /**
   * Create precompile contract instance
   * @returns {ethers.Contract} Contract instance
   */
  async createPrecompileInstance() {
    const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
    const wallet = new ethers.Wallet(CONFIG.testPrivateKey, provider);
    return new ethers.Contract(CONFIG.kvPrecompile, KV_PRECOMPILE_ABI, wallet);
  }

  /**
   * Test single precompile operation performance
   * @param {ethers.Contract} precompile Precompile instance
   * @param {string} operation Operation name
   * @param {bytes32} testKey Test key
   * @param {bytes} testValue Test value
   * @returns {Object} Performance metrics
   */
  async testSingleOperation(precompile, operation, testKey, testValue) {
    const times = [];
    const iterations = 5; // More iterations for precompile baseline

    for (let i = 0; i < iterations; i++) {
      const startTime = Date.now();
      
      try {
        await this.executePrecompileOperation(precompile, operation, testKey, testValue);
        times.push(Date.now() - startTime);
      } catch (error) {
        console.warn(`Precompile ${operation} iteration ${i} failed: ${error.message}`);
      }
    }

    return this.calculateMetrics(times);
  }

  /**
   * Execute specific precompile operation
   * @param {ethers.Contract} precompile Precompile instance
   * @param {string} operation Operation name
   * @param {bytes32} testKey Test key
   * @param {bytes} testValue Test value
   */
  async executePrecompileOperation(precompile, operation, testKey, testValue) {
    switch (operation) {
      case 'set':
        const tx = await precompile.set(testKey, testValue);
        await tx.wait();
        break;
      case 'get':
        await precompile.get(testKey);
        break;
      case 'exists':
        await precompile.exists(testKey);
        break;
      case 'delete':
        const deleteTx = await precompile.delete(testKey);
        await deleteTx.wait();
        break;
      default:
        throw new Error(`Unknown precompile operation: ${operation}`);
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
   * Test precompile gas consumption
   * @param {ethers.Contract} precompile Precompile instance
   * @returns {Object} Gas consumption metrics
   */
  async testGasConsumption(precompile) {
    const testKey = ethers.keccak256(ethers.toUtf8Bytes(`precompile-gas-test-${Date.now()}`));
    const testValue = ethers.toUtf8Bytes('Precompile gas test value');

    try {
      // Test set operation gas
      const setTx = await precompile.set(testKey, testValue);
      const setReceipt = await setTx.wait();

      // Test read operations gas estimates
      const getGasEstimate = await precompile.get.estimateGas(testKey);
      const existsGasEstimate = await precompile.exists.estimateGas(testKey);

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
   * Test value size impact on performance
   * @param {ethers.Contract} precompile Precompile instance
   * @returns {Object} Value size performance metrics
   */
  async testValueSizeImpact(precompile) {
    const valueSizes = [100, 1000, 10000]; // bytes
    const results = {};

    for (const size of valueSizes) {
      const testKey = ethers.keccak256(ethers.toUtf8Bytes(`size-test-${size}-${Date.now()}`));
      const testValue = new Uint8Array(size).fill(65); // Fill with 'A'
      
      try {
        const startTime = Date.now();
        const tx = await precompile.set(testKey, testValue);
        const receipt = await tx.wait();
        const duration = Date.now() - startTime;
        
        results[`size_${size}`] = {
          duration,
          gasUsed: receipt.gasUsed.toString(),
          gasPerByte: Number(receipt.gasUsed) / size
        };
      } catch (error) {
        results[`size_${size}`] = { error: error.message };
      }
    }

    return results;
  }

  /**
   * Test concurrent precompile operations
   * @param {ethers.Contract} precompile Precompile instance
   * @returns {Object} Concurrency performance metrics
   */
  async testConcurrentOperations(precompile) {
    const concurrentCount = 5;
    const promises = [];
    
    const startTime = Date.now();
    
    for (let i = 0; i < concurrentCount; i++) {
      const key = ethers.keccak256(ethers.toUtf8Bytes(`concurrent-${i}-${Date.now()}`));
      const value = ethers.toUtf8Bytes(`Concurrent value ${i}`);
      promises.push(precompile.set(key, value));
    }

    try {
      const transactions = await Promise.all(promises);
      const receipts = await Promise.all(transactions.map(tx => tx.wait()));
      const duration = Date.now() - startTime;
      
      const successCount = receipts.filter(r => r.status === 1).length;
      
      return {
        duration,
        successCount,
        totalOperations: concurrentCount,
        throughput: (successCount / duration) * 1000, // ops per second
        successRate: (successCount / concurrentCount) * 100
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Run comprehensive precompile performance tests
   * @returns {Object} Complete test results
   */
  async runPerformanceTests() {
    try {
      const precompile = await this.createPrecompileInstance();
      const testKey = ethers.keccak256(ethers.toUtf8Bytes(`precompile-perf-${Date.now()}`));
      const testValue = ethers.toUtf8Bytes('Precompile performance test value');

      // Test individual operations
      const operations = ['set', 'get', 'exists'];
      const singleOpResults = {};
      
      for (const operation of operations) {
        singleOpResults[operation] = await this.testSingleOperation(
          precompile, operation, testKey, testValue
        );
      }

      // Test gas consumption
      const gasResults = await this.testGasConsumption(precompile);

      // Test value size impact
      const valueSizeResults = await this.testValueSizeImpact(precompile);

      // Test concurrent operations
      const concurrencyResults = await this.testConcurrentOperations(precompile);

      return {
        singleOperations: singleOpResults,
        gasConsumption: gasResults,
        valueSizeImpact: valueSizeResults,
        concurrency: concurrencyResults,
        precompileAddress: CONFIG.kvPrecompile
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
    console.log('⚡ Direct Precompile Performance Results:');
    
    if (results.error) {
      console.log(`❌ Error: ${results.error}`);
      return;
    }

    console.log(`📋 Precompile: ${results.precompileAddress}`);
    
    // Log single operation results
    Object.entries(results.singleOperations).forEach(([op, metrics]) => {
      if (metrics.error) {
        console.log(`   ${op}: Error - ${metrics.error}`);
      } else {
        console.log(`   ${op}: avg ${metrics.average.toFixed(2)}ms (${metrics.samples} samples)`);
      }
    });

    // Log gas consumption
    if (results.gasConsumption.error) {
      console.log(`   Gas: Error - ${results.gasConsumption.error}`);
    } else {
      console.log(`   Gas - Set: ${results.gasConsumption.set.gasUsed}, Get: ${results.gasConsumption.get.gasEstimate}`);
    }

    // Log value size impact
    Object.entries(results.valueSizeImpact).forEach(([size, metrics]) => {
      if (metrics.error) {
        console.log(`   ${size}: Error - ${metrics.error}`);
      } else {
        console.log(`   ${size}: ${metrics.duration}ms, ${metrics.gasPerByte.toFixed(2)} gas/byte`);
      }
    });

    // Log concurrency results
    if (results.concurrency.error) {
      console.log(`   Concurrency: Error - ${results.concurrency.error}`);
    } else {
      console.log(`   Concurrency: ${results.concurrency.successCount}/${results.concurrency.totalOperations} success, ${results.concurrency.throughput.toFixed(2)} ops/sec`);
    }
  }
}

module.exports = PrecompilePerformanceTester;
