#!/usr/bin/env node

/**
 * SuperNet Explorer Integration Test
 * 
 * This script tests the Blockscout explorer functionality including:
 * - Basic connectivity and health checks
 * - Block and transaction display
 * - KV precompile transaction detection
 * - Custom styling and branding verification
 */

const axios = require('axios');
const { ethers } = require('ethers');

// Configuration
const EXPLORER_URL = 'http://localhost:4000';
const RPC_URL = 'http://localhost:9650/ext/bc/C/rpc';
const KV_PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000001';

// Test data
const TEST_PRIVATE_KEY = '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027';

class ExplorerTester {
  constructor() {
    this.results = {
      passed: 0,
      failed: 0,
      tests: []
    };
  }

  /**
   * Log test result
   */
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

  /**
   * Test explorer health and connectivity
   */
  async testExplorerHealth() {
    console.log('\n🏥 Testing Explorer Health...');
    
    try {
      const response = await axios.get(`${EXPLORER_URL}/api/v1/health`, {
        timeout: 10000
      });
      
      this.logTest('Explorer Health Check', response.status === 200, 
        `Status: ${response.status}`);
      
      if (response.data) {
        this.logTest('Health Response Data', !!response.data.healthy, 
          `Healthy: ${response.data.healthy}`);
      }
      
    } catch (error) {
      this.logTest('Explorer Health Check', false, error.message);
    }
  }

  /**
   * Test explorer API endpoints
   */
  async testExplorerAPI() {
    console.log('\n🔌 Testing Explorer API...');
    
    // Test stats endpoint
    try {
      const statsResponse = await axios.get(`${EXPLORER_URL}/api/v1/stats`, {
        timeout: 10000
      });
      
      this.logTest('Stats API', statsResponse.status === 200, 
        `Status: ${statsResponse.status}`);
      
      if (statsResponse.data) {
        this.logTest('Stats Data Structure', 
          !!(statsResponse.data.total_blocks || statsResponse.data.totalBlocks),
          'Contains block count data');
      }
      
    } catch (error) {
      this.logTest('Stats API', false, error.message);
    }

    // Test blocks endpoint
    try {
      const blocksResponse = await axios.get(`${EXPLORER_URL}/api/v1/blocks`, {
        timeout: 10000
      });
      
      this.logTest('Blocks API', blocksResponse.status === 200, 
        `Status: ${blocksResponse.status}`);
      
    } catch (error) {
      this.logTest('Blocks API', false, error.message);
    }
  }

  /**
   * Test web interface accessibility
   */
  async testWebInterface() {
    console.log('\n🌐 Testing Web Interface...');
    
    try {
      const response = await axios.get(EXPLORER_URL, {
        timeout: 10000,
        headers: {
          'Accept': 'text/html'
        }
      });
      
      this.logTest('Homepage Load', response.status === 200, 
        `Status: ${response.status}`);
      
      const html = response.data;
      
      // Check for SuperNet branding
      this.logTest('SuperNet Branding', 
        html.includes('SuperNet') || html.includes('supernet'),
        'SuperNet branding found in HTML');
      
      // Check for custom CSS
      this.logTest('Custom Styling', 
        html.includes('custom.css') || html.includes('supernet'),
        'Custom styling references found');
      
      // Check for KV precompile references
      this.logTest('KV Precompile References', 
        html.includes('0x0300000000000000000000000000000000000001') || 
        html.includes('kv-precompile'),
        'KV precompile references found');
      
    } catch (error) {
      this.logTest('Homepage Load', false, error.message);
    }
  }

  /**
   * Test KV precompile transaction creation and detection
   */
  async testKVPrecompileIntegration() {
    console.log('\n🔑 Testing KV Precompile Integration...');
    
    try {
      // Connect to the blockchain
      const provider = new ethers.JsonRpcProvider(RPC_URL);
      const wallet = new ethers.Wallet(TEST_PRIVATE_KEY, provider);
      
      // Check if we can connect to the network
      const network = await provider.getNetwork();
      this.logTest('Blockchain Connection', !!network.chainId, 
        `Chain ID: ${network.chainId}`);
      
      // Check wallet balance
      const balance = await wallet.getBalance();
      this.logTest('Wallet Balance Check', balance > 0, 
        `Balance: ${ethers.formatEther(balance)} AVAX`);
      
      if (balance > ethers.parseEther('0.1')) {
        // Create a KV precompile transaction
        const kvContract = new ethers.Contract(
          KV_PRECOMPILE_ADDRESS,
          [
            'function set(bytes32 key, bytes value) external returns (bool)',
            'function get(bytes32 key) external view returns (bytes)',
            'function exists(bytes32 key) external view returns (bool)'
          ],
          wallet
        );
        
        const testKey = ethers.keccak256(ethers.toUtf8Bytes('explorer-test-key'));
        const testValue = ethers.toUtf8Bytes('Explorer integration test value');
        
        console.log(`   📝 Creating KV transaction with key: ${testKey}`);
        
        const tx = await kvContract.set(testKey, testValue);
        this.logTest('KV Transaction Creation', !!tx.hash, 
          `TX Hash: ${tx.hash}`);
        
        console.log(`   ⏳ Waiting for transaction confirmation...`);
        const receipt = await tx.wait();
        this.logTest('KV Transaction Confirmation', receipt.status === 1, 
          `Block: ${receipt.blockNumber}`);
        
        // Wait a bit for the explorer to index the transaction
        console.log(`   ⏳ Waiting for explorer indexing...`);
        await new Promise(resolve => setTimeout(resolve, 10000));
        
        // Check if the transaction appears in the explorer
        try {
          const txResponse = await axios.get(
            `${EXPLORER_URL}/api/v1/transactions/${tx.hash}`,
            { timeout: 10000 }
          );
          
          this.logTest('Transaction in Explorer', txResponse.status === 200, 
            'Transaction found in explorer API');
          
          if (txResponse.data) {
            const txData = txResponse.data;
            this.logTest('KV Precompile Detection', 
              txData.to && txData.to.toLowerCase() === KV_PRECOMPILE_ADDRESS.toLowerCase(),
              'Transaction correctly identified as KV precompile');
          }
          
        } catch (error) {
          this.logTest('Transaction in Explorer', false, 
            'Transaction not yet indexed or API error');
        }
        
        // Test the get function
        try {
          const retrievedValue = await kvContract.get(testKey);
          const retrievedString = ethers.toUtf8String(retrievedValue);
          this.logTest('KV Get Function', 
            retrievedString === 'Explorer integration test value',
            `Retrieved: ${retrievedString}`);
        } catch (error) {
          this.logTest('KV Get Function', false, error.message);
        }
        
      } else {
        this.logTest('KV Transaction Test', false, 
          'Insufficient balance for transaction testing');
      }
      
    } catch (error) {
      this.logTest('KV Precompile Integration', false, error.message);
    }
  }

  /**
   * Test explorer performance and responsiveness
   */
  async testPerformance() {
    console.log('\n⚡ Testing Explorer Performance...');
    
    const endpoints = [
      '/',
      '/blocks',
      '/transactions',
      '/api/v1/stats'
    ];
    
    for (const endpoint of endpoints) {
      try {
        const startTime = Date.now();
        const response = await axios.get(`${EXPLORER_URL}${endpoint}`, {
          timeout: 15000
        });
        const responseTime = Date.now() - startTime;
        
        this.logTest(`${endpoint} Response Time`, responseTime < 5000, 
          `${responseTime}ms`);
        
      } catch (error) {
        this.logTest(`${endpoint} Response Time`, false, error.message);
      }
    }
  }

  /**
   * Run all tests
   */
  async runAllTests() {
    console.log('🧪 Starting SuperNet Explorer Integration Tests');
    console.log('==============================================');
    
    await this.testExplorerHealth();
    await this.testExplorerAPI();
    await this.testWebInterface();
    await this.testKVPrecompileIntegration();
    await this.testPerformance();
    
    // Print summary
    console.log('\n📊 Test Summary');
    console.log('================');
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
    
    console.log('\n🎉 Explorer integration testing complete!');
    
    return this.results.failed === 0;
  }
}

/**
 * Main execution
 */
async function main() {
  const tester = new ExplorerTester();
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
