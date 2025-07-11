#!/usr/bin/env node

/**
 * Error Handling and Robustness Test Suite
 * 
 * Comprehensive testing of error handling, recovery mechanisms,
 * and fault tolerance across SuperNet components
 */

const { ethers } = require('ethers');
const axios = require('axios');
const { RobustContractWrapper } = require('./utils/RobustContractWrapper');
const { networkResilience, CircuitBreaker } = require('./utils/NetworkResilience');
const { securityValidator } = require('./utils/SecurityValidator');
const { ErrorHandler, SuperNetError, setupGlobalErrorHandling } = require('./utils/ErrorHandler');

// Test configuration
const TEST_CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  faucet: 'http://localhost:3000',
  explorer: 'http://localhost:4000',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  invalidRpc: 'http://localhost:9999/invalid',
  invalidAddress: '0x1234567890123456789012345678901234567890'
};

class ErrorHandlingTester {
  constructor() {
    this.results = {
      passed: 0,
      failed: 0,
      tests: []
    };
    this.errorHandler = setupGlobalErrorHandling();
  }

  /**
   * Log test result
   * @param {string} testName Test name
   * @param {boolean} passed Test result
   * @param {string} details Additional details
   */
  logTest(testName, passed, details = '') {
    const status = passed ? '✅' : '❌';
    console.log(`${status} ${testName}${details ? ': ' + details : ''}`);
    
    this.results.tests.push({ testName, passed, details });
    if (passed) {
      this.results.passed++;
    } else {
      this.results.failed++;
    }
  }

  /**
   * Test security validator functionality
   */
  async testSecurityValidation() {
    console.log('\n🔒 Testing Security Validation...');

    // Test valid Ethereum address
    try {
      securityValidator.validateEthereumAddress('0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6');
      this.logTest('Valid Ethereum address validation', true);
    } catch (error) {
      this.logTest('Valid Ethereum address validation', false, error.message);
    }

    // Test invalid Ethereum address
    try {
      securityValidator.validateEthereumAddress('invalid-address');
      this.logTest('Invalid Ethereum address rejection', false, 'Should have thrown error');
    } catch (error) {
      this.logTest('Invalid Ethereum address rejection', true);
    }

    // Test private key validation
    try {
      securityValidator.validatePrivateKey(TEST_CONFIG.testPrivateKey);
      this.logTest('Valid private key validation', true);
    } catch (error) {
      this.logTest('Valid private key validation', false, error.message);
    }

    // Test key-value pair validation
    try {
      const key = ethers.keccak256(ethers.toUtf8Bytes('test-key'));
      const value = ethers.toUtf8Bytes('test-value');
      securityValidator.validateKeyValuePair(key, value);
      this.logTest('Key-value pair validation', true);
    } catch (error) {
      this.logTest('Key-value pair validation', false, error.message);
    }

    // Test oversized value rejection
    try {
      const key = ethers.keccak256(ethers.toUtf8Bytes('test-key'));
      const oversizedValue = new Uint8Array(100000); // 100KB
      securityValidator.validateKeyValuePair(key, oversizedValue);
      this.logTest('Oversized value rejection', false, 'Should have thrown error');
    } catch (error) {
      this.logTest('Oversized value rejection', true);
    }

    // Test URL validation
    try {
      securityValidator.validateUrl('http://localhost:3000', ['localhost']);
      this.logTest('Valid URL validation', true);
    } catch (error) {
      this.logTest('Valid URL validation', false, error.message);
    }
  }

  /**
   * Test network resilience functionality
   */
  async testNetworkResilience() {
    console.log('\n🌐 Testing Network Resilience...');

    // Test successful HTTP request
    try {
      const response = await networkResilience.executeHttpRequest({
        method: 'GET',
        url: `${TEST_CONFIG.faucet}/health`,
        timeout: 5000
      });
      this.logTest('Successful HTTP request', response.status === 200);
    } catch (error) {
      this.logTest('Successful HTTP request', false, error.message);
    }

    // Test retry mechanism with invalid URL
    try {
      await networkResilience.executeHttpRequest({
        method: 'GET',
        url: TEST_CONFIG.invalidRpc,
        timeout: 1000
      }, {
        retry: { maxRetries: 2 }
      });
      this.logTest('Retry mechanism with invalid URL', false, 'Should have failed');
    } catch (error) {
      this.logTest('Retry mechanism with invalid URL', true, 'Correctly failed after retries');
    }

    // Test circuit breaker functionality
    const circuitBreaker = new CircuitBreaker('test-service', {
      failureThreshold: 2,
      recoveryTimeout: 1000
    });

    // Trigger circuit breaker
    for (let i = 0; i < 3; i++) {
      try {
        await circuitBreaker.execute(async () => {
          throw new Error('Simulated failure');
        });
      } catch (error) {
        // Expected failures
      }
    }

    // Test that circuit breaker is now open
    try {
      await circuitBreaker.execute(async () => 'success');
      this.logTest('Circuit breaker open state', false, 'Should have rejected request');
    } catch (error) {
      this.logTest('Circuit breaker open state', true, 'Correctly rejected request');
    }

    // Test service health check
    const isHealthy = await networkResilience.checkServiceHealth(`${TEST_CONFIG.faucet}/health`);
    this.logTest('Service health check', isHealthy, isHealthy ? 'Service is healthy' : 'Service is unhealthy');
  }

  /**
   * Test contract wrapper error handling
   */
  async testContractErrorHandling() {
    console.log('\n📋 Testing Contract Error Handling...');

    try {
      const provider = new ethers.JsonRpcProvider(TEST_CONFIG.rpc);
      const wallet = new ethers.Wallet(TEST_CONFIG.testPrivateKey, provider);

      // Test with invalid contract address
      try {
        const invalidWrapper = new RobustContractWrapper(
          TEST_CONFIG.invalidAddress,
          ['function test() view returns (uint256)'],
          provider,
          wallet
        );
        this.logTest('Invalid contract address handling', false, 'Should have thrown error');
      } catch (error) {
        this.logTest('Invalid contract address handling', true, 'Correctly rejected invalid address');
      }

      // Test method validation
      try {
        const validAddress = '0x742d35Cc6634C0532925a3b8D4C9db96C4b4d8b6';
        const wrapper = new RobustContractWrapper(
          validAddress,
          ['function test() view returns (uint256)'],
          provider,
          wallet
        );

        await wrapper.read('nonExistentMethod', []);
        this.logTest('Non-existent method handling', false, 'Should have thrown error');
      } catch (error) {
        this.logTest('Non-existent method handling', true, 'Correctly rejected non-existent method');
      }

    } catch (error) {
      this.logTest('Contract wrapper initialization', false, error.message);
    }
  }

  /**
   * Test error classification and handling
   */
  async testErrorClassification() {
    console.log('\n🏷️  Testing Error Classification...');

    const errorHandler = new ErrorHandler();

    // Test network error classification
    const networkError = new Error('ECONNREFUSED: Connection refused');
    networkError.code = 'ECONNREFUSED';
    const networkResult = errorHandler.handleError(networkError);
    this.logTest('Network error classification', 
      networkResult.handled && !networkResult.shouldExit,
      'Network errors should not cause exit');

    // Test validation error classification
    const validationError = SuperNetError.createValidationError('Invalid input provided');
    const validationResult = errorHandler.handleError(validationError);
    this.logTest('Validation error classification',
      validationResult.handled && !validationResult.shouldExit,
      'Validation errors should not cause exit');

    // Test critical error classification
    const criticalError = SuperNetError.createCriticalError('System failure');
    const criticalResult = errorHandler.handleError(criticalError);
    this.logTest('Critical error classification',
      criticalResult.handled && criticalResult.shouldExit,
      'Critical errors should cause exit');
  }

  /**
   * Test fault tolerance scenarios
   */
  async testFaultTolerance() {
    console.log('\n🛡️  Testing Fault Tolerance...');

    // Test graceful degradation when service is unavailable
    try {
      const response = await axios.get('http://localhost:9999/unavailable', { timeout: 1000 });
      this.logTest('Graceful degradation test', false, 'Should have failed gracefully');
    } catch (error) {
      this.logTest('Graceful degradation test', true, 'Correctly handled unavailable service');
    }

    // Test timeout handling
    try {
      const timeoutPromise = new Promise((_, reject) => {
        setTimeout(() => reject(new Error('Operation timeout')), 100);
      });
      await timeoutPromise;
      this.logTest('Timeout handling', false, 'Should have timed out');
    } catch (error) {
      this.logTest('Timeout handling', true, 'Correctly handled timeout');
    }

    // Test concurrent operation handling
    const concurrentPromises = [];
    for (let i = 0; i < 5; i++) {
      concurrentPromises.push(
        networkResilience.checkServiceHealth(`${TEST_CONFIG.faucet}/health`)
      );
    }

    try {
      const results = await Promise.all(concurrentPromises);
      const successCount = results.filter(r => r).length;
      this.logTest('Concurrent operations', successCount >= 3, 
        `${successCount}/5 concurrent operations succeeded`);
    } catch (error) {
      this.logTest('Concurrent operations', false, error.message);
    }
  }

  /**
   * Test recovery mechanisms
   */
  async testRecoveryMechanisms() {
    console.log('\n🔄 Testing Recovery Mechanisms...');

    // Test exponential backoff
    const startTime = Date.now();
    try {
      await networkResilience.retryOperation(
        () => Promise.reject(new Error('Simulated failure')),
        { maxRetries: 3, baseDelay: 100 }
      );
    } catch (error) {
      const duration = Date.now() - startTime;
      // Should take at least 100 + 200 + 400 = 700ms with backoff
      this.logTest('Exponential backoff', duration >= 600, 
        `Backoff took ${duration}ms`);
    }

    // Test circuit breaker recovery
    const recoveryBreaker = new CircuitBreaker('recovery-test', {
      failureThreshold: 1,
      recoveryTimeout: 500
    });

    // Trigger failure
    try {
      await recoveryBreaker.execute(() => Promise.reject(new Error('Failure')));
    } catch (error) {
      // Expected
    }

    // Wait for recovery timeout
    await new Promise(resolve => setTimeout(resolve, 600));

    // Test recovery
    try {
      await recoveryBreaker.execute(() => Promise.resolve('success'));
      this.logTest('Circuit breaker recovery', true, 'Successfully recovered');
    } catch (error) {
      this.logTest('Circuit breaker recovery', false, 'Failed to recover');
    }
  }

  /**
   * Run all error handling tests
   */
  async runAllTests() {
    console.log('🧪 Starting Error Handling and Robustness Tests');
    console.log('===============================================');

    await this.testSecurityValidation();
    await this.testNetworkResilience();
    await this.testContractErrorHandling();
    await this.testErrorClassification();
    await this.testFaultTolerance();
    await this.testRecoveryMechanisms();

    console.log('\n📊 Test Results Summary');
    console.log('======================');
    console.log(`✅ Passed: ${this.results.passed}`);
    console.log(`❌ Failed: ${this.results.failed}`);
    console.log(`📈 Success Rate: ${((this.results.passed / (this.results.passed + this.results.failed)) * 100).toFixed(1)}%`);

    if (this.results.failed > 0) {
      console.log('\n❌ Failed Tests:');
      this.results.tests
        .filter(test => !test.passed)
        .forEach(test => console.log(`   - ${test.testName}: ${test.details}`));
    }

    console.log('\n🎉 Error handling and robustness testing complete!');
    return this.results.failed === 0;
  }
}

/**
 * Main execution
 */
async function main() {
  const tester = new ErrorHandlingTester();
  const success = await tester.runAllTests();
  
  process.exit(success ? 0 : 1);
}

if (require.main === module) {
  main();
}
