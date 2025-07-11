#!/usr/bin/env node

/**
 * Deployment Validation Script
 *
 * Comprehensive validation of SuperNet deployment with robust error handling
 * and security checks
 */

const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');
const { RobustContractWrapper } = require('./utils/RobustContractWrapper');
const { networkResilience } = require('./utils/NetworkResilience');
const { securityValidator } = require('./utils/SecurityValidator');
const { setupGlobalErrorHandling } = require('./utils/ErrorHandler');
const { serviceDependencyManager } = require('./utils/ServiceDependencyManager');
const { explorerIntegrationValidator } = require('./utils/ExplorerIntegrationValidator');

// Validation configuration
const VALIDATION_CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  faucet: 'http://localhost:3000',
  explorer: 'http://localhost:4000',
  kvPrecompile: '0x0300000000000000000000000000000000000001',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  contractsPath: path.join(__dirname, '../smart-contracts'),
  timeouts: {
    service: 10000,
    transaction: 30000,
    block: 15000
  }
};

// Smart contract ABI for validation
const KEY_VALUE_MANAGER_ABI = [
  'function version() external view returns (string)',
  'function set(bytes32 key, bytes value) external',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function getAllKeys() external view returns (bytes32[])'
];

class DeploymentValidator {
  constructor() {
    this.results = {
      passed: 0,
      failed: 0,
      warnings: 0,
      validations: []
    };
    this.errorHandler = setupGlobalErrorHandling();
    this.contractAddress = null;
  }

  /**
   * Log validation result
   * @param {string} component Component being validated
   * @param {string} check Check description
   * @param {string} status Status (PASS/FAIL/WARN)
   * @param {string} details Additional details
   */
  logValidation(component, check, status, details = '') {
    const icons = { PASS: '✅', FAIL: '❌', WARN: '⚠️' };
    const icon = icons[status] || '❓';

    console.log(`${icon} ${component}: ${check}${details ? ' - ' + details : ''}`);

    this.results.validations.push({ component, check, status, details });

    if (status === 'PASS') this.results.passed++;
    else if (status === 'FAIL') this.results.failed++;
    else if (status === 'WARN') this.results.warnings++;
  }

  /**
   * Validate LocalNet RPC connectivity
   */
  async validateLocalNetRPC() {
    console.log('\n🌐 Validating LocalNet RPC...');

    try {
      // Validate RPC URL format
      securityValidator.validateUrl(VALIDATION_CONFIG.rpc, ['localhost']);
      this.logValidation('LocalNet', 'RPC URL format', 'PASS');

      // Test RPC connectivity
      const provider = new ethers.JsonRpcProvider(VALIDATION_CONFIG.rpc);

      // Check network connection
      const network = await networkResilience.retryOperation(
        () => provider.getNetwork(),
        { maxRetries: 3 }
      );

      this.logValidation('LocalNet', 'Network connectivity', 'PASS',
        `Chain ID: ${network.chainId}`);

      // Check latest block
      const blockNumber = await provider.getBlockNumber();
      this.logValidation('LocalNet', 'Block production',
        blockNumber > 0 ? 'PASS' : 'FAIL',
        `Latest block: ${blockNumber}`);

      // Check if network is responsive
      const startTime = Date.now();
      await provider.getBalance(ethers.ZeroAddress);
      const responseTime = Date.now() - startTime;

      this.logValidation('LocalNet', 'Response time',
        responseTime < 5000 ? 'PASS' : 'WARN',
        `${responseTime}ms`);

      return provider;
    } catch (error) {
      this.logValidation('LocalNet', 'RPC connectivity', 'FAIL', error.message);
      throw error;
    }
  }

  /**
   * Validate KV precompile functionality
   */
  async validateKVPrecompile(provider) {
    console.log('\n🔑 Validating KV Precompile...');

    try {
      // Validate precompile address
      securityValidator.validateEthereumAddress(VALIDATION_CONFIG.kvPrecompile);
      this.logValidation('KV Precompile', 'Address format', 'PASS');

      // Check if precompile is deployed
      const code = await provider.getCode(VALIDATION_CONFIG.kvPrecompile);
      this.logValidation('KV Precompile', 'Deployment',
        code !== '0x' ? 'PASS' : 'FAIL',
        code !== '0x' ? 'Precompile available' : 'Precompile not found');

      if (code === '0x') {
        return false;
      }

      // Test basic precompile functionality
      const wallet = new ethers.Wallet(VALIDATION_CONFIG.testPrivateKey, provider);
      const kvWrapper = new RobustContractWrapper(
        VALIDATION_CONFIG.kvPrecompile,
        [
          'function set(bytes32 key, bytes value) external returns (bool)',
          'function get(bytes32 key) external view returns (bytes)',
          'function exists(bytes32 key) external view returns (bool)'
        ],
        provider,
        wallet
      );

      // Test set operation
      const testKey = ethers.keccak256(ethers.toUtf8Bytes('validation-test'));
      const testValue = ethers.toUtf8Bytes('Validation test value');

      await kvWrapper.write('set', [testKey, testValue]);
      this.logValidation('KV Precompile', 'Set operation', 'PASS');

      // Test get operation
      const retrievedValue = await kvWrapper.read('get', [testKey]);
      const isCorrect = ethers.hexlify(retrievedValue) === ethers.hexlify(testValue);
      this.logValidation('KV Precompile', 'Get operation',
        isCorrect ? 'PASS' : 'FAIL',
        isCorrect ? 'Value retrieved correctly' : 'Value mismatch');

      // Test exists operation
      const exists = await kvWrapper.read('exists', [testKey]);
      this.logValidation('KV Precompile', 'Exists operation',
        exists ? 'PASS' : 'FAIL');

      return true;
    } catch (error) {
      this.logValidation('KV Precompile', 'Functionality test', 'FAIL', error.message);
      return false;
    }
  }

  /**
   * Validate smart contract deployment
   */
  async validateSmartContract(provider) {
    console.log('\n📋 Validating Smart Contract...');

    try {
      // Load contract address from deployment file
      const deploymentFile = path.join(VALIDATION_CONFIG.contractsPath, 'deployments', 'supernet_local-99999.json');

      if (!fs.existsSync(deploymentFile)) {
        this.logValidation('Smart Contract', 'Deployment file', 'FAIL', 'Deployment file not found');
        return false;
      }

      const deployment = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
      this.contractAddress = deployment.contracts?.KeyValueManager?.address;

      if (!this.contractAddress) {
        this.logValidation('Smart Contract', 'Address extraction', 'FAIL', 'Contract address not found in deployment');
        return false;
      }

      // Validate contract address
      securityValidator.validateEthereumAddress(this.contractAddress);
      this.logValidation('Smart Contract', 'Address format', 'PASS', this.contractAddress);

      // Validate contract is deployed
      await securityValidator.validateDeployedContract(this.contractAddress, provider);
      this.logValidation('Smart Contract', 'Deployment verification', 'PASS');

      // Test contract functionality
      const wallet = new ethers.Wallet(VALIDATION_CONFIG.testPrivateKey, provider);
      const contractWrapper = new RobustContractWrapper(
        this.contractAddress,
        KEY_VALUE_MANAGER_ABI,
        provider,
        wallet
      );

      // Test version method
      const version = await contractWrapper.read('version', []);
      this.logValidation('Smart Contract', 'Version method', 'PASS', `Version: ${version}`);

      // Test set operation
      const testKey = ethers.keccak256(ethers.toUtf8Bytes('contract-validation-test'));
      const testValue = ethers.toUtf8Bytes('Contract validation test value');

      await contractWrapper.write('set', [testKey, testValue]);
      this.logValidation('Smart Contract', 'Set operation', 'PASS');

      // Test get operation
      const retrievedValue = await contractWrapper.read('get', [testKey]);
      const isCorrect = ethers.hexlify(retrievedValue) === ethers.hexlify(testValue);
      this.logValidation('Smart Contract', 'Get operation',
        isCorrect ? 'PASS' : 'FAIL',
        isCorrect ? 'Value retrieved correctly' : 'Value mismatch');

      // Test exists operation
      const exists = await contractWrapper.read('exists', [testKey]);
      this.logValidation('Smart Contract', 'Exists operation',
        exists ? 'PASS' : 'FAIL');

      return true;
    } catch (error) {
      this.logValidation('Smart Contract', 'Functionality test', 'FAIL', error.message);
      return false;
    }
  }

  /**
   * Validate faucet service
   */
  async validateFaucetService() {
    console.log('\n💧 Validating Faucet Service...');

    try {
      // Validate faucet URL
      securityValidator.validateUrl(VALIDATION_CONFIG.faucet, ['localhost']);
      this.logValidation('Faucet', 'URL format', 'PASS');

      // Test health endpoint
      const healthResponse = await networkResilience.executeHttpRequest({
        method: 'GET',
        url: `${VALIDATION_CONFIG.faucet}/health`,
        timeout: VALIDATION_CONFIG.timeouts.service
      });

      this.logValidation('Faucet', 'Health endpoint',
        healthResponse.status === 200 ? 'PASS' : 'FAIL',
        `Status: ${healthResponse.status}`);

      // Test service availability
      const isAvailable = await networkResilience.checkServiceHealth(
        `${VALIDATION_CONFIG.faucet}/health`
      );
      this.logValidation('Faucet', 'Service availability',
        isAvailable ? 'PASS' : 'FAIL');

      return isAvailable;
    } catch (error) {
      this.logValidation('Faucet', 'Service validation', 'FAIL', error.message);
      return false;
    }
  }

  /**
   * Validate explorer service with enhanced integration checking
   */
  async validateExplorerService() {
    console.log('\n🔍 Validating Explorer Service...');

    try {
      // Validate explorer URL
      securityValidator.validateUrl(VALIDATION_CONFIG.explorer, ['localhost']);
      this.logValidation('Explorer', 'URL format', 'PASS');

      // Use enhanced explorer integration validator
      const validationResults = await explorerIntegrationValidator.validateExplorerIntegration();

      // Log readiness level
      const readinessStatus = validationResults.readinessLevel === 'FULL' ? 'PASS' :
                             validationResults.readinessLevel === 'PARTIAL' ? 'WARN' :
                             validationResults.readinessLevel === 'BASIC' ? 'WARN' : 'FAIL';

      this.logValidation('Explorer', 'Integration readiness', readinessStatus,
        `Level: ${validationResults.readinessLevel}`);

      // Log available endpoints
      if (validationResults.availableEndpoints && validationResults.availableEndpoints.length > 0) {
        this.logValidation('Explorer', 'Available endpoints', 'PASS',
          `${validationResults.availableEndpoints.length} endpoints ready`);
      }

      // Log fallback strategies if needed
      if (validationResults.fallbackStrategies && validationResults.fallbackStrategies.length > 0) {
        this.logValidation('Explorer', 'Fallback strategies', 'PASS',
          `${validationResults.fallbackStrategies.length} strategies available`);
      }

      // Test main page availability
      try {
        const pageResponse = await networkResilience.executeHttpRequest({
          method: 'GET',
          url: VALIDATION_CONFIG.explorer,
          timeout: VALIDATION_CONFIG.timeouts.service
        });

        this.logValidation('Explorer', 'Main page',
          pageResponse.status === 200 ? 'PASS' : 'WARN',
          `Status: ${pageResponse.status}`);
      } catch (error) {
        this.logValidation('Explorer', 'Main page', 'WARN', 'Page not accessible');
      }

      // Return true if at least basic readiness is achieved
      return validationResults.readinessLevel !== 'UNAVAILABLE';
    } catch (error) {
      this.logValidation('Explorer', 'Service validation', 'WARN',
        'Explorer integration validation failed');
      return false;
    }
  }

  /**
   * Validate overall system integration
   */
  async validateSystemIntegration(provider) {
    console.log('\n🔗 Validating System Integration...');

    try {
      // Test end-to-end workflow if contract is available
      if (this.contractAddress) {
        const wallet = new ethers.Wallet(VALIDATION_CONFIG.testPrivateKey, provider);
        const contractWrapper = new RobustContractWrapper(
          this.contractAddress,
          KEY_VALUE_MANAGER_ABI,
          provider,
          wallet
        );

        // Test workflow: set -> get -> verify
        const workflowKey = ethers.keccak256(ethers.toUtf8Bytes('integration-workflow'));
        const workflowValue = ethers.toUtf8Bytes('End-to-end integration test');

        await contractWrapper.write('set', [workflowKey, workflowValue]);
        const retrieved = await contractWrapper.read('get', [workflowKey]);
        const exists = await contractWrapper.read('exists', [workflowKey]);

        const workflowSuccess = exists &&
          ethers.hexlify(retrieved) === ethers.hexlify(workflowValue);

        this.logValidation('Integration', 'End-to-end workflow',
          workflowSuccess ? 'PASS' : 'FAIL',
          'Contract set/get/exists workflow');
      }

      // Test service connectivity matrix
      const services = [
        { name: 'LocalNet', url: VALIDATION_CONFIG.rpc },
        { name: 'Faucet', url: `${VALIDATION_CONFIG.faucet}/health` },
        { name: 'Explorer', url: `${VALIDATION_CONFIG.explorer}/api/v1/health` }
      ];

      let connectivityScore = 0;
      for (const service of services) {
        const isReachable = await networkResilience.checkServiceHealth(service.url);
        if (isReachable) connectivityScore++;
      }

      this.logValidation('Integration', 'Service connectivity',
        connectivityScore === services.length ? 'PASS' : 'WARN',
        `${connectivityScore}/${services.length} services reachable`);

      return connectivityScore >= 2; // At least LocalNet + one other service
    } catch (error) {
      this.logValidation('Integration', 'System integration', 'FAIL', error.message);
      return false;
    }
  }

  /**
   * Generate validation summary
   */
  generateSummary() {
    console.log('\n📊 Deployment Validation Summary');
    console.log('================================');

    const total = this.results.passed + this.results.failed + this.results.warnings;
    const successRate = total > 0 ? (this.results.passed / total * 100).toFixed(1) : 0;

    console.log(`✅ Passed: ${this.results.passed}`);
    console.log(`❌ Failed: ${this.results.failed}`);
    console.log(`⚠️  Warnings: ${this.results.warnings}`);
    console.log(`📈 Success Rate: ${successRate}%`);

    if (this.results.failed > 0) {
      console.log('\n❌ Critical Issues:');
      this.results.validations
        .filter(v => v.status === 'FAIL')
        .forEach(v => console.log(`   - ${v.component}: ${v.check} - ${v.details}`));
    }

    if (this.results.warnings > 0) {
      console.log('\n⚠️  Warnings:');
      this.results.validations
        .filter(v => v.status === 'WARN')
        .forEach(v => console.log(`   - ${v.component}: ${v.check} - ${v.details}`));
    }

    const isHealthy = this.results.failed === 0;
    console.log(`\n🎯 Deployment Status: ${isHealthy ? 'HEALTHY' : 'ISSUES DETECTED'}`);

    return isHealthy;
  }

  /**
   * Run complete deployment validation
   */
  async runValidation() {
    console.log('🔍 Starting SuperNet Deployment Validation');
    console.log('==========================================');

    try {
      // Core infrastructure validation
      const provider = await this.validateLocalNetRPC();
      await this.validateKVPrecompile(provider);
      await this.validateSmartContract(provider);

      // Service validation
      await this.validateFaucetService();
      await this.validateExplorerService();

      // Integration validation
      await this.validateSystemIntegration(provider);

      // Generate summary
      const isHealthy = this.generateSummary();

      console.log('\n🎉 Deployment validation complete!');
      return isHealthy;
    } catch (error) {
      console.error(`\n❌ Validation failed: ${error.message}`);
      this.generateSummary();
      return false;
    }
  }
}

/**
 * Main execution
 */
async function main() {
  const validator = new DeploymentValidator();
  const success = await validator.runValidation();

  process.exit(success ? 0 : 1);
}

if (require.main === module) {
  main();
}
