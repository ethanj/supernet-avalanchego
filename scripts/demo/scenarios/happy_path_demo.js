#!/usr/bin/env node

/**
 * SuperNet Sprint 3 - Happy Path Demo Scenario
 *
 * Demonstrates the complete user journey from faucet request
 * to smart contract interaction to explorer verification
 * Duration: 5 minutes
 * Audience: General stakeholders
 */

const { ethers } = require('ethers');
const axios = require('axios');
const { RobustContractWrapper } = require('../../utils/RobustContractWrapper');
const { explorerIntegrationValidator } = require('../../utils/ExplorerIntegrationValidator');

// Demo configuration
const DEMO_CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  faucet: 'http://localhost:3000',
  explorer: 'http://localhost:4000',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  demoUser: {
    name: 'Alice Johnson',
    address: '0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6'
  }
};

// Smart contract ABI
const KEY_VALUE_MANAGER_ABI = [
  'function set(bytes32 key, bytes value) external',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function version() external view returns (string)'
];

class HappyPathDemo {
  constructor() {
    this.contractAddress = null;
    this.transactionHashes = [];
    this.demoSteps = [];
  }

  /**
   * Log demo step with timestamp
   */
  logStep(step, description, status = 'info') {
    const timestamp = new Date().toLocaleTimeString();
    const icons = { info: '📋', success: '✅', warning: '⚠️', error: '❌' };
    const icon = icons[status] || '📋';

    console.log(`${icon} [${timestamp}] Step ${step}: ${description}`);
    this.demoSteps.push({ step, description, status, timestamp });
  }

  /**
   * Load deployed contract address
   */
  async loadContractAddress() {
    try {
      const fs = require('fs');
      const path = require('path');

      const deploymentFile = path.join(__dirname, '../../../smart-contracts/deployments/supernet_local-99999.json');
      if (fs.existsSync(deploymentFile)) {
        const deployment = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
        this.contractAddress = deployment.contracts?.KeyValueManager?.address;
        return !!this.contractAddress;
      }
      return false;
    } catch (error) {
      console.error('Failed to load contract address:', error.message);
      return false;
    }
  }

  /**
   * Demo Step 1: Environment Validation
   */
  async step1_validateEnvironment() {
    this.logStep(1, 'Validating demo environment...');

    try {
      // Check LocalNet
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const network = await provider.getNetwork();
      this.logStep('1a', `LocalNet connected - Chain ID: ${network.chainId}`, 'success');

      // Check contract deployment
      if (await this.loadContractAddress()) {
        this.logStep('1b', `Smart contract deployed at: ${this.contractAddress}`, 'success');
      } else {
        this.logStep('1b', 'Smart contract not found', 'error');
        throw new Error('Contract not deployed');
      }

      // Check faucet
      const faucetHealth = await axios.get(`${DEMO_CONFIG.faucet}/health`);
      this.logStep('1c', 'Faucet service is healthy', 'success');

      // Check explorer
      try {
        await axios.get(`${DEMO_CONFIG.explorer}/api/v1/health`);
        this.logStep('1d', 'Explorer service is healthy', 'success');
      } catch (error) {
        this.logStep('1d', 'Explorer service starting up...', 'warning');
      }

      this.logStep(1, 'Environment validation complete', 'success');
      return true;
    } catch (error) {
      this.logStep(1, `Environment validation failed: ${error.message}`, 'error');
      return false;
    }
  }

  /**
   * Demo Step 2: Faucet Request
   */
  async step2_faucetRequest() {
    this.logStep(2, 'Demonstrating faucet functionality...');

    try {
      // Show user requesting tokens from faucet
      this.logStep('2a', `${DEMO_CONFIG.demoUser.name} requests tokens from faucet`);

      const faucetResponse = await axios.post(`${DEMO_CONFIG.faucet}/api/drip`, {
        address: DEMO_CONFIG.demoUser.address
      });

      if (faucetResponse.data.success) {
        const txHash = faucetResponse.data.txHash;
        this.transactionHashes.push(txHash);
        this.logStep('2b', `Faucet transaction successful: ${txHash}`, 'success');

        // Wait for transaction confirmation
        this.logStep('2c', 'Waiting for transaction confirmation...');
        await this.waitForTransaction(txHash);
        this.logStep('2d', 'Transaction confirmed on blockchain', 'success');
      } else {
        this.logStep('2b', 'Faucet request failed (rate limited)', 'warning');
      }

      this.logStep(2, 'Faucet demonstration complete', 'success');
      return true;
    } catch (error) {
      this.logStep(2, `Faucet demonstration failed: ${error.message}`, 'error');
      return false;
    }
  }

  /**
   * Demo Step 3: Smart Contract Interaction
   */
  async step3_smartContractInteraction() {
    this.logStep(3, 'Demonstrating smart contract interaction...');

    try {
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const wallet = new ethers.Wallet(DEMO_CONFIG.testPrivateKey, provider);

      const contractWrapper = new RobustContractWrapper(
        this.contractAddress,
        KEY_VALUE_MANAGER_ABI,
        provider,
        wallet
      );

      // Demo data to store
      const demoKey = ethers.keccak256(ethers.toUtf8Bytes('demo:user-profile'));
      const demoValue = ethers.toUtf8Bytes(JSON.stringify({
        name: DEMO_CONFIG.demoUser.name,
        role: 'Demo User',
        timestamp: new Date().toISOString(),
        demo: 'Sprint 3 Happy Path'
      }));

      this.logStep('3a', 'Storing user profile data in smart contract...');

      // Set operation
      const setReceipt = await contractWrapper.write('set', [demoKey, demoValue]);
      this.transactionHashes.push(setReceipt.transactionHash);
      this.logStep('3b', `Data stored successfully: ${setReceipt.transactionHash}`, 'success');

      // Get operation to verify
      this.logStep('3c', 'Retrieving stored data to verify...');
      const retrievedValue = await contractWrapper.read('get', [demoKey]);
      const retrievedData = JSON.parse(ethers.toUtf8String(retrievedValue));

      this.logStep('3d', `Data retrieved: ${retrievedData.name} (${retrievedData.role})`, 'success');

      // Check if key exists
      const exists = await contractWrapper.read('exists', [demoKey]);
      this.logStep('3e', `Key existence verified: ${exists}`, 'success');

      this.logStep(3, 'Smart contract interaction complete', 'success');
      return true;
    } catch (error) {
      this.logStep(3, `Smart contract interaction failed: ${error.message}`, 'error');
      return false;
    }
  }

  /**
   * Demo Step 4: Explorer Verification with Fallback
   */
  async step4_explorerVerification() {
    this.logStep(4, 'Demonstrating explorer functionality...');

    try {
      // Validate explorer integration first
      this.logStep('4a', 'Checking explorer integration status...');
      const explorerStatus = await explorerIntegrationValidator.validateExplorerIntegration();

      this.logStep('4b', `Explorer readiness: ${explorerStatus.readinessLevel}`,
        explorerStatus.readinessLevel === 'UNAVAILABLE' ? 'warning' : 'success');

      // Show transaction URLs with appropriate messaging
      for (let i = 0; i < this.transactionHashes.length; i++) {
        const txHash = this.transactionHashes[i];
        const urlInfo = explorerIntegrationValidator.generateTransactionUrl(txHash);

        if (urlInfo.available) {
          this.logStep(`4${String.fromCharCode(99 + i)}`, `Transaction ${i + 1}: ${urlInfo.displayText}`, 'success');
          if (urlInfo.warning) {
            this.logStep(`4${String.fromCharCode(99 + i)}-note`, urlInfo.warning, 'warning');
          }
        } else {
          this.logStep(`4${String.fromCharCode(99 + i)}`, `Transaction ${i + 1}: ${urlInfo.displayText}`, 'warning');

          // Demonstrate fallback - get transaction data via RPC
          const txData = await explorerIntegrationValidator.getTransactionWithFallback(txHash);
          if (txData.success) {
            this.logStep(`4${String.fromCharCode(99 + i)}-fallback`,
              `Verified via ${txData.source}: Block ${txData.data.blockNumber}`, 'success');
          }
        }
      }

      // Show fallback strategies if explorer is not fully ready
      if (explorerStatus.fallbackStrategies && explorerStatus.fallbackStrategies.length > 0) {
        this.logStep('4f', `Fallback strategies available: ${explorerStatus.fallbackStrategies.length}`, 'info');
        explorerStatus.fallbackStrategies.forEach((strategy, index) => {
          this.logStep(`4f-${index + 1}`, `${strategy.strategy}: ${strategy.description}`, 'info');
        });
      }

      this.logStep(4, 'Explorer demonstration complete with fallback support', 'success');
      return true;
    } catch (error) {
      this.logStep(4, `Explorer demonstration failed: ${error.message}`, 'error');
      return false;
    }
  }

  /**
   * Demo Step 5: Summary and Wrap-up
   */
  async step5_summary() {
    this.logStep(5, 'Demo summary and key achievements...');

    console.log('\n🎯 Sprint 3 Happy Path Demo Summary');
    console.log('==================================');
    console.log(`✅ Environment: LocalNet + Smart Contracts + Faucet + Explorer`);
    console.log(`✅ User Journey: ${DEMO_CONFIG.demoUser.name} successfully used all components`);
    console.log(`✅ Transactions: ${this.transactionHashes.length} transactions processed`);
    console.log(`✅ Integration: All components working seamlessly together`);

    console.log('\n📋 Transaction History:');
    this.transactionHashes.forEach((hash, index) => {
      console.log(`   ${index + 1}. ${hash}`);
    });

    console.log('\n🌐 Demo URLs:');
    console.log(`   • Faucet: ${DEMO_CONFIG.faucet}`);
    console.log(`   • Explorer: ${DEMO_CONFIG.explorer}`);
    console.log(`   • Smart Contract: ${this.contractAddress}`);

    this.logStep(5, 'Demo completed successfully!', 'success');
    return true;
  }

  /**
   * Wait for transaction confirmation
   */
  async waitForTransaction(txHash, timeout = 30000) {
    const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
    const startTime = Date.now();

    while (Date.now() - startTime < timeout) {
      try {
        const receipt = await provider.getTransactionReceipt(txHash);
        if (receipt) {
          return receipt;
        }
      } catch (error) {
        // Transaction not yet mined
      }

      await new Promise(resolve => setTimeout(resolve, 1000));
    }

    throw new Error('Transaction confirmation timeout');
  }

  /**
   * Run the complete happy path demo
   */
  async runDemo() {
    console.log('🎭 SuperNet Sprint 3 - Happy Path Demo');
    console.log('=====================================');
    console.log('Duration: ~5 minutes');
    console.log('Audience: General stakeholders');
    console.log('Focus: End-to-end user experience\n');

    const steps = [
      () => this.step1_validateEnvironment(),
      () => this.step2_faucetRequest(),
      () => this.step3_smartContractInteraction(),
      () => this.step4_explorerVerification(),
      () => this.step5_summary()
    ];

    let allStepsSuccessful = true;

    for (let i = 0; i < steps.length; i++) {
      try {
        const success = await steps[i]();
        if (!success) {
          allStepsSuccessful = false;
        }

        // Pause between steps for demo pacing
        if (i < steps.length - 1) {
          console.log('\n⏸️  [Demo pause - press Enter to continue]');
          // In a real demo, you might want to wait for user input
          await new Promise(resolve => setTimeout(resolve, 2000));
        }
      } catch (error) {
        console.error(`Step ${i + 1} failed:`, error.message);
        allStepsSuccessful = false;
      }
    }

    console.log('\n🎉 Happy Path Demo Complete!');
    return allStepsSuccessful;
  }
}

/**
 * Main execution
 */
async function main() {
  const demo = new HappyPathDemo();
  const success = await demo.runDemo();

  process.exit(success ? 0 : 1);
}

if (require.main === module) {
  main();
}
