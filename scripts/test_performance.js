#!/usr/bin/env node

/**
 * SuperNet Performance Testing Suite - Sprint 3
 *
 * Comprehensive performance testing for:
 * 1. Smart contract operations (KeyValueManager)
 * 2. Direct KV precompile performance comparison
 * 3. Faucet concurrent request testing
 * 4. Explorer load time measurement
 * 5. End-to-end workflow performance
 */

const axios = require('axios');
const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');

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
  'function version() external view returns (string)'
];

// Direct KV Precompile ABI (for comparison)
const KV_ABI = [
  'function set(bytes32 key, bytes value) external returns (bool)',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function delete(bytes32 key) external returns (bool)',
  'function keys() external view returns (bytes32[])'
];

class Sprint3PerformanceTester {
  constructor() {
    this.results = {
      smartContract: {},
      directPrecompile: {},
      faucet: {},
      explorer: {},
      comparison: {},
      summary: {}
    };
    this.contractAddress = null;
  }

  log(message) {
    console.log(`[${new Date().toISOString()}] ${message}`);
  }

  /**
   * Load deployed contract address
   */
  async loadContractAddress() {
    try {
      const deploymentFile = path.join(CONFIG.contractsPath, 'deployments', 'supernet_local-99999.json');
      if (fs.existsSync(deploymentFile)) {
        const deployment = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
        this.contractAddress = deployment.contracts?.KeyValueManager?.address;
        this.log(`📋 Using contract at: ${this.contractAddress}`);
        return true;
      }
    } catch (error) {
      this.log(`❌ Failed to load contract address: ${error.message}`);
    }
    return false;
  }

  /**
   * Test Smart Contract Performance
   */
  async testSmartContractPerformance() {
    this.log('🔧 Testing Smart Contract Performance...');

    if (!this.contractAddress) {
      this.log('❌ No contract deployed - skipping smart contract tests');
      return;
    }

    try {
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const wallet = new ethers.Wallet(CONFIG.testPrivateKey, provider);
      const contract = new ethers.Contract(this.contractAddress, KEY_VALUE_MANAGER_ABI, wallet);

      // Test single operations
      const singleOpResults = await this.testContractSingleOperations(contract);
      this.results.smartContract.singleOperation = singleOpResults;

      // Test gas consumption
      const gasResults = await this.testContractGasConsumption(contract);
      this.results.smartContract.gasConsumption = gasResults;

    } catch (error) {
      this.log(`❌ Smart contract performance testing failed: ${error.message}`);
      this.results.smartContract.error = error.message;
    }
  }

  async testContractSingleOperations(contract) {
    this.log('   Testing single contract operations...');

    const operations = ['set', 'get', 'exists'];
    const results = {};
    const testKey = ethers.keccak256(ethers.toUtf8Bytes('perf-contract-key'));
    const testValue = ethers.toUtf8Bytes('Performance test value for contract');

    for (const op of operations) {
      const times = [];

      for (let i = 0; i < 3; i++) {
        const startTime = Date.now();

        try {
          if (op === 'set') {
            const tx = await contract.set(testKey, testValue);
            await tx.wait();
          } else if (op === 'get') {
            await contract.get(testKey);
          } else if (op === 'exists') {
            await contract.exists(testKey);
          }

          times.push(Date.now() - startTime);
        } catch (error) {
          this.log(`     Warning: Contract ${op} operation ${i} failed: ${error.message}`);
        }
      }

      if (times.length > 0) {
        results[op] = {
          average: times.reduce((a, b) => a + b, 0) / times.length,
          min: Math.min(...times),
          max: Math.max(...times),
          samples: times.length
        };
        this.log(`     Contract ${op}: avg ${results[op].average.toFixed(2)}ms, min ${results[op].min}ms, max ${results[op].max}ms`);
      }
    }

    return results;
  }

  async testContractGasConsumption(contract) {
    this.log('   Testing contract gas consumption...');

    const testKey = ethers.keccak256(ethers.toUtf8Bytes('gas-contract-test'));
    const testValue = ethers.toUtf8Bytes('Gas test value for contract');

    try {
      const setTx = await contract.set(testKey, testValue);
      const setReceipt = await setTx.wait();

      const getGasEstimate = await contract.get.estimateGas(testKey);
      const existsGasEstimate = await contract.exists.estimateGas(testKey);

      const results = {
        set: {
          gasUsed: setReceipt.gasUsed.toString(),
          gasPrice: setReceipt.gasPrice?.toString() || 'N/A'
        },
        get: {
          gasEstimate: getGasEstimate.toString()
        },
        exists: {
          gasEstimate: existsGasEstimate.toString()
        }
      };

      this.log(`     Contract Set gas: ${results.set.gasUsed}`);
      this.log(`     Contract Get gas estimate: ${results.get.gasEstimate}`);
      this.log(`     Contract Exists gas estimate: ${results.exists.gasEstimate}`);

      return results;
    } catch (error) {
      this.log(`     Contract gas testing failed: ${error.message}`);
      return { error: error.message };
    }
  }

  /**
   * Test Direct Precompile Performance (renamed from testKVPrecompilePerformance)
   */
  async testKVPrecompilePerformance() {
    this.log('🔑 Testing KV Precompile Performance...');

    try {
      const provider = new ethers.JsonRpcProvider(CONFIG.rpc);
      const wallet = new ethers.Wallet(CONFIG.testPrivateKey, provider);
      const kvContract = new ethers.Contract(CONFIG.kvPrecompile, KV_ABI, wallet);

      // Test 1: Single operation latency
      const singleOpResults = await this.testSingleOperationLatency(kvContract);
      this.results.kvPrecompile.singleOperation = singleOpResults;

      // Test 2: Batch operations throughput
      const batchResults = await this.testBatchOperations(kvContract);
      this.results.kvPrecompile.batchOperations = batchResults;

      // Test 3: Gas consumption analysis
      const gasResults = await this.testGasConsumption(kvContract);
      this.results.kvPrecompile.gasConsumption = gasResults;

      // Test 4: Value size impact
      const valueSizeResults = await this.testValueSizeImpact(kvContract);
      this.results.kvPrecompile.valueSizeImpact = valueSizeResults;

    } catch (error) {
      this.log(`❌ KV Precompile performance testing failed: ${error.message}`);
      this.results.kvPrecompile.error = error.message;
    }
  }

  async testSingleOperationLatency(kvContract) {
    this.log('   Testing single operation latency...');

    const operations = ['set', 'get', 'exists'];
    const results = {};
    const testKey = ethers.keccak256(ethers.toUtf8Bytes('perf-test-key'));
    const testValue = ethers.toUtf8Bytes('Performance test value');

    for (const op of operations) {
      const times = [];

      for (let i = 0; i < 10; i++) {
        const startTime = Date.now();

        try {
          if (op === 'set') {
            const tx = await kvContract.set(testKey, testValue);
            await tx.wait();
          } else if (op === 'get') {
            await kvContract.get(testKey);
          } else if (op === 'exists') {
            await kvContract.exists(testKey);
          }

          times.push(Date.now() - startTime);
        } catch (error) {
          this.log(`     Warning: ${op} operation ${i} failed: ${error.message}`);
        }
      }

      if (times.length > 0) {
        results[op] = {
          average: times.reduce((a, b) => a + b, 0) / times.length,
          min: Math.min(...times),
          max: Math.max(...times),
          samples: times.length
        };
        this.log(`     ${op}: avg ${results[op].average.toFixed(2)}ms, min ${results[op].min}ms, max ${results[op].max}ms`);
      }
    }

    return results;
  }

  async testBatchOperations(kvContract) {
    this.log('   Testing batch operations throughput...');

    const batchSizes = [5, 10, 20];
    const results = {};

    for (const batchSize of batchSizes) {
      const startTime = Date.now();
      const promises = [];

      for (let i = 0; i < batchSize; i++) {
        const key = ethers.keccak256(ethers.toUtf8Bytes(`batch-key-${i}`));
        const value = ethers.toUtf8Bytes(`Batch value ${i}`);
        promises.push(kvContract.set(key, value));
      }

      try {
        const transactions = await Promise.all(promises);
        const receipts = await Promise.all(transactions.map(tx => tx.wait()));

        const duration = Date.now() - startTime;
        const successCount = receipts.filter(r => r.status === 1).length;

        results[`batch_${batchSize}`] = {
          duration,
          successCount,
          throughput: (successCount / duration) * 1000, // ops per second
          successRate: (successCount / batchSize) * 100
        };

        this.log(`     Batch ${batchSize}: ${duration}ms, ${successCount}/${batchSize} success, ${results[`batch_${batchSize}`].throughput.toFixed(2)} ops/sec`);
      } catch (error) {
        this.log(`     Batch ${batchSize} failed: ${error.message}`);
      }
    }

    return results;
  }

  async testGasConsumption(kvContract) {
    this.log('   Testing gas consumption...');

    const testKey = ethers.keccak256(ethers.toUtf8Bytes('gas-test-key'));
    const testValue = ethers.toUtf8Bytes('Gas test value');

    try {
      // Test set operation gas
      const setTx = await kvContract.set(testKey, testValue);
      const setReceipt = await setTx.wait();

      // Test get operation (estimate gas)
      const getGasEstimate = await kvContract.get.estimateGas(testKey);

      // Test exists operation (estimate gas)
      const existsGasEstimate = await kvContract.exists.estimateGas(testKey);

      const results = {
        set: {
          gasUsed: setReceipt.gasUsed.toString(),
          gasPrice: setReceipt.gasPrice?.toString() || 'N/A',
          cost: setReceipt.gasUsed * (setReceipt.gasPrice || 0n)
        },
        get: {
          gasEstimate: getGasEstimate.toString()
        },
        exists: {
          gasEstimate: existsGasEstimate.toString()
        }
      };

      this.log(`     Set gas used: ${results.set.gasUsed}`);
      this.log(`     Get gas estimate: ${results.get.gasEstimate}`);
      this.log(`     Exists gas estimate: ${results.exists.gasEstimate}`);

      return results;
    } catch (error) {
      this.log(`     Gas testing failed: ${error.message}`);
      return { error: error.message };
    }
  }

  async testValueSizeImpact(kvContract) {
    this.log('   Testing value size impact...');

    const valueSizes = [100, 1000, 10000]; // bytes
    const results = {};

    for (const size of valueSizes) {
      const testKey = ethers.keccak256(ethers.toUtf8Bytes(`size-test-${size}`));
      const testValue = new Uint8Array(size).fill(65); // Fill with 'A'

      try {
        const startTime = Date.now();
        const tx = await kvContract.set(testKey, testValue);
        const receipt = await tx.wait();
        const duration = Date.now() - startTime;

        results[`size_${size}`] = {
          duration,
          gasUsed: receipt.gasUsed.toString(),
          gasPerByte: Number(receipt.gasUsed) / size
        };

        this.log(`     ${size} bytes: ${duration}ms, ${receipt.gasUsed} gas, ${results[`size_${size}`].gasPerByte.toFixed(2)} gas/byte`);
      } catch (error) {
        this.log(`     Size ${size} test failed: ${error.message}`);
      }
    }

    return results;
  }

  /**
   * Test Faucet Performance
   */
  async testFaucetPerformance() {
    this.log('💧 Testing Faucet Performance...');

    try {
      // Test 1: Response time
      const responseTimeResults = await this.testFaucetResponseTime();
      this.results.faucet.responseTime = responseTimeResults;

      // Test 2: Rate limiting behavior
      const rateLimitResults = await this.testFaucetRateLimit();
      this.results.faucet.rateLimit = rateLimitResults;

      // Test 3: Concurrent requests (limited to avoid abuse)
      const concurrentResults = await this.testFaucetConcurrency();
      this.results.faucet.concurrency = concurrentResults;

    } catch (error) {
      this.log(`❌ Faucet performance testing failed: ${error.message}`);
      this.results.faucet.error = error.message;
    }
  }

  async testFaucetResponseTime() {
    this.log('   Testing faucet response time...');

    const times = [];

    for (let i = 0; i < 5; i++) {
      const startTime = Date.now();

      try {
        const response = await axios.get(`${CONFIG.faucet}/health`, { timeout: 10000 });
        if (response.status === 200) {
          times.push(Date.now() - startTime);
        }
      } catch (error) {
        this.log(`     Health check ${i} failed: ${error.message}`);
      }
    }

    const results = {
      average: times.reduce((a, b) => a + b, 0) / times.length,
      min: Math.min(...times),
      max: Math.max(...times),
      samples: times.length
    };

    this.log(`     Health endpoint: avg ${results.average.toFixed(2)}ms, min ${results.min}ms, max ${results.max}ms`);
    return results;
  }

  async testFaucetRateLimit() {
    this.log('   Testing faucet rate limiting...');

    const testAddress = ethers.Wallet.createRandom().address;

    try {
      // First request should succeed
      const response1 = await axios.post(`${CONFIG.faucet}/api/drip`, {
        address: testAddress
      }, { timeout: 30000 });

      // Second request should be rate limited
      const response2 = await axios.post(`${CONFIG.faucet}/api/drip`, {
        address: testAddress
      }, { timeout: 10000 }).catch(err => err.response);

      const results = {
        firstRequest: response1.status,
        secondRequest: response2?.status || 'timeout',
        rateLimitWorking: response2?.status === 429 || response2?.status === 400
      };

      this.log(`     Rate limiting: ${results.rateLimitWorking ? 'Working' : 'Not working'}`);
      return results;
    } catch (error) {
      this.log(`     Rate limit testing failed: ${error.message}`);
      return { error: error.message };
    }
  }

  async testFaucetConcurrency() {
    this.log('   Testing faucet concurrency (limited)...');

    const concurrentRequests = 3; // Limited to avoid abuse
    const promises = [];

    for (let i = 0; i < concurrentRequests; i++) {
      const testAddress = ethers.Wallet.createRandom().address;
      promises.push(
        axios.post(`${CONFIG.faucet}/api/drip`, {
          address: testAddress
        }, { timeout: 30000 }).catch(err => ({ error: err.message }))
      );
    }

    const startTime = Date.now();
    const responses = await Promise.all(promises);
    const duration = Date.now() - startTime;

    const successCount = responses.filter(r => r.status === 200).length;
    const results = {
      duration,
      successCount,
      totalRequests: concurrentRequests,
      successRate: (successCount / concurrentRequests) * 100
    };

    this.log(`     Concurrent requests: ${successCount}/${concurrentRequests} success in ${duration}ms`);
    return results;
  }

  /**
   * Test Explorer Performance
   */
  async testExplorerPerformance() {
    this.log('🔍 Testing Explorer Performance...');

    try {
      // Test 1: Page load times
      const pageLoadResults = await this.testExplorerPageLoad();
      this.results.explorer.pageLoad = pageLoadResults;

      // Test 2: API response times
      const apiResults = await this.testExplorerAPI();
      this.results.explorer.api = apiResults;

    } catch (error) {
      this.log(`❌ Explorer performance testing failed: ${error.message}`);
      this.results.explorer.error = error.message;
    }
  }

  async testExplorerPageLoad() {
    this.log('   Testing explorer page load times...');

    const pages = ['/', '/blocks', '/transactions'];
    const results = {};

    for (const page of pages) {
      const times = [];

      for (let i = 0; i < 3; i++) {
        const startTime = Date.now();

        try {
          const response = await axios.get(`${CONFIG.explorer}${page}`, {
            timeout: 15000,
            headers: { 'Accept': 'text/html' }
          });

          if (response.status === 200) {
            times.push(Date.now() - startTime);
          }
        } catch (error) {
          this.log(`     Page ${page} load ${i} failed: ${error.message}`);
        }
      }

      if (times.length > 0) {
        results[page] = {
          average: times.reduce((a, b) => a + b, 0) / times.length,
          min: Math.min(...times),
          max: Math.max(...times),
          samples: times.length
        };
        this.log(`     ${page}: avg ${results[page].average.toFixed(2)}ms`);
      }
    }

    return results;
  }

  async testExplorerAPI() {
    this.log('   Testing explorer API response times...');

    const endpoints = ['/api/v1/health', '/api/v1/stats'];
    const results = {};

    for (const endpoint of endpoints) {
      const times = [];

      for (let i = 0; i < 5; i++) {
        const startTime = Date.now();

        try {
          const response = await axios.get(`${CONFIG.explorer}${endpoint}`, { timeout: 10000 });
          if (response.status === 200) {
            times.push(Date.now() - startTime);
          }
        } catch (error) {
          this.log(`     API ${endpoint} call ${i} failed: ${error.message}`);
        }
      }

      if (times.length > 0) {
        results[endpoint] = {
          average: times.reduce((a, b) => a + b, 0) / times.length,
          min: Math.min(...times),
          max: Math.max(...times),
          samples: times.length
        };
        this.log(`     ${endpoint}: avg ${results[endpoint].average.toFixed(2)}ms`);
      }
    }

    return results;
  }

  /**
   * Generate performance summary
   */
  generateSummary() {
    this.log('📊 Generating Performance Summary...');

    const summary = {
      timestamp: new Date().toISOString(),
      kvPrecompile: {
        status: this.results.kvPrecompile.error ? 'FAILED' : 'PASSED',
        avgSetLatency: this.results.kvPrecompile.singleOperation?.set?.average || 'N/A',
        avgGetLatency: this.results.kvPrecompile.singleOperation?.get?.average || 'N/A'
      },
      faucet: {
        status: this.results.faucet.error ? 'FAILED' : 'PASSED',
        avgResponseTime: this.results.faucet.responseTime?.average || 'N/A',
        rateLimitWorking: this.results.faucet.rateLimit?.rateLimitWorking || false
      },
      explorer: {
        status: this.results.explorer.error ? 'FAILED' : 'PASSED',
        avgPageLoad: this.results.explorer.pageLoad?.['/']?.average || 'N/A',
        avgApiResponse: this.results.explorer.api?.['/api/v1/health']?.average || 'N/A'
      }
    };

    this.results.summary = summary;

    console.log('\n📈 Performance Test Summary');
    console.log('============================');
    console.log(`KV Precompile: ${summary.kvPrecompile.status}`);
    console.log(`  - Set latency: ${summary.kvPrecompile.avgSetLatency}ms`);
    console.log(`  - Get latency: ${summary.kvPrecompile.avgGetLatency}ms`);
    console.log(`Faucet: ${summary.faucet.status}`);
    console.log(`  - Response time: ${summary.faucet.avgResponseTime}ms`);
    console.log(`  - Rate limiting: ${summary.faucet.rateLimitWorking ? 'Working' : 'Not working'}`);
    console.log(`Explorer: ${summary.explorer.status}`);
    console.log(`  - Page load: ${summary.explorer.avgPageLoad}ms`);
    console.log(`  - API response: ${summary.explorer.avgApiResponse}ms`);
  }

  /**
   * Run all Sprint 3 performance tests
   */
  async runAllTests() {
    console.log('⚡ Starting Sprint 3 Performance Tests');
    console.log('=====================================');

    await this.loadContractAddress();
    await this.testSmartContractPerformance();
    await this.testDirectPrecompilePerformance();
    await this.testFaucetPerformance();
    await this.testExplorerPerformance();

    this.generateSummary();

    console.log('\n🎉 Sprint 3 performance testing complete!');

    // Return true if no critical failures
    return !this.results.smartContract.error &&
           !this.results.directPrecompile.error &&
           !this.results.faucet.error &&
           !this.results.explorer.error;
  }
}

/**
 * Main execution
 */
async function main() {
  const tester = new Sprint3PerformanceTester();
  const success = await tester.runAllTests();

  process.exit(success ? 0 : 1);
}

if (require.main === module) {
  main();
}
