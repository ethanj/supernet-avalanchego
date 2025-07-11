#!/usr/bin/env node

/**
 * Faucet Performance Testing Module
 * 
 * Focused testing for faucet service performance
 * Following clean code principles with functions under 40 lines
 */

const axios = require('axios');
const { ethers } = require('ethers');

// Configuration constants
const CONFIG = {
  faucet: 'http://localhost:3000',
  requestTimeout: 10000,
  dripTimeout: 30000
};

class FaucetPerformanceTester {
  constructor() {
    this.results = {};
  }

  /**
   * Test faucet health endpoint response time
   * @returns {Object} Response time metrics
   */
  async testHealthEndpointResponseTime() {
    const times = [];
    const iterations = 5;

    for (let i = 0; i < iterations; i++) {
      const startTime = Date.now();
      
      try {
        const response = await axios.get(`${CONFIG.faucet}/health`, { 
          timeout: CONFIG.requestTimeout 
        });
        
        if (response.status === 200) {
          times.push(Date.now() - startTime);
        }
      } catch (error) {
        console.warn(`Health check ${i} failed: ${error.message}`);
      }
    }

    return this.calculateMetrics(times);
  }

  /**
   * Test faucet rate limiting functionality
   * @returns {Object} Rate limiting test results
   */
  async testRateLimiting() {
    const testAddress = ethers.Wallet.createRandom().address;
    
    try {
      // First request should succeed or be rate limited
      const firstResponse = await this.makeFaucetRequest(testAddress);
      
      // Second request should be rate limited
      const secondResponse = await this.makeFaucetRequest(testAddress);

      return {
        firstRequest: firstResponse.status,
        secondRequest: secondResponse.status,
        rateLimitWorking: this.isRateLimited(secondResponse.status),
        firstSuccess: firstResponse.success,
        secondSuccess: secondResponse.success
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Make a faucet drip request
   * @param {string} address Target address
   * @returns {Object} Request result
   */
  async makeFaucetRequest(address) {
    try {
      const response = await axios.post(`${CONFIG.faucet}/api/drip`, {
        address: address
      }, { 
        timeout: CONFIG.dripTimeout,
        headers: { 'Content-Type': 'application/json' }
      });

      return {
        status: response.status,
        success: response.data?.success || false,
        txHash: response.data?.txHash || null
      };
    } catch (error) {
      return {
        status: error.response?.status || 0,
        success: false,
        error: error.message
      };
    }
  }

  /**
   * Check if response indicates rate limiting
   * @param {number} status HTTP status code
   * @returns {boolean} True if rate limited
   */
  isRateLimited(status) {
    return status === 429 || status === 400;
  }

  /**
   * Test concurrent faucet requests (limited to avoid abuse)
   * @returns {Object} Concurrency test results
   */
  async testConcurrentRequests() {
    const concurrentCount = 3; // Limited to avoid abuse
    const promises = [];
    
    // Create unique addresses for each request
    for (let i = 0; i < concurrentCount; i++) {
      const testAddress = ethers.Wallet.createRandom().address;
      promises.push(this.makeFaucetRequest(testAddress));
    }

    const startTime = Date.now();
    
    try {
      const responses = await Promise.all(promises);
      const duration = Date.now() - startTime;
      
      const successCount = responses.filter(r => r.success).length;
      const rateLimitedCount = responses.filter(r => this.isRateLimited(r.status)).length;
      
      return {
        duration,
        totalRequests: concurrentCount,
        successCount,
        rateLimitedCount,
        successRate: (successCount / concurrentCount) * 100,
        averageResponseTime: duration / concurrentCount
      };
    } catch (error) {
      return { error: error.message };
    }
  }

  /**
   * Test faucet service availability
   * @returns {Object} Availability test results
   */
  async testServiceAvailability() {
    const endpoints = ['/health', '/api/status'];
    const results = {};

    for (const endpoint of endpoints) {
      try {
        const startTime = Date.now();
        const response = await axios.get(`${CONFIG.faucet}${endpoint}`, { 
          timeout: CONFIG.requestTimeout 
        });
        
        results[endpoint] = {
          available: response.status === 200,
          responseTime: Date.now() - startTime,
          status: response.status
        };
      } catch (error) {
        results[endpoint] = {
          available: false,
          error: error.message,
          status: error.response?.status || 0
        };
      }
    }

    return results;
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
   * Test faucet balance monitoring capability
   * @returns {Object} Balance monitoring results
   */
  async testBalanceMonitoring() {
    try {
      const response = await axios.get(`${CONFIG.faucet}/api/balance`, { 
        timeout: CONFIG.requestTimeout 
      });

      if (response.status === 200) {
        return {
          available: true,
          balance: response.data?.balance || 'unknown',
          status: response.data?.status || 'unknown'
        };
      } else {
        return {
          available: false,
          status: response.status
        };
      }
    } catch (error) {
      return {
        available: false,
        error: error.message
      };
    }
  }

  /**
   * Run comprehensive faucet performance tests
   * @returns {Object} Complete test results
   */
  async runPerformanceTests() {
    try {
      // Test response time
      const responseTimeResults = await this.testHealthEndpointResponseTime();
      
      // Test rate limiting
      const rateLimitResults = await this.testRateLimiting();
      
      // Test concurrent requests
      const concurrencyResults = await this.testConcurrentRequests();
      
      // Test service availability
      const availabilityResults = await this.testServiceAvailability();
      
      // Test balance monitoring
      const balanceResults = await this.testBalanceMonitoring();

      return {
        responseTime: responseTimeResults,
        rateLimit: rateLimitResults,
        concurrency: concurrencyResults,
        availability: availabilityResults,
        balanceMonitoring: balanceResults,
        faucetUrl: CONFIG.faucet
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
    console.log('💧 Faucet Performance Results:');
    
    if (results.error) {
      console.log(`❌ Error: ${results.error}`);
      return;
    }

    console.log(`📋 Faucet: ${results.faucetUrl}`);
    
    // Log response time results
    if (results.responseTime.error) {
      console.log(`   Response Time: Error - ${results.responseTime.error}`);
    } else {
      console.log(`   Response Time: avg ${results.responseTime.average.toFixed(2)}ms (${results.responseTime.samples} samples)`);
    }

    // Log rate limiting results
    if (results.rateLimit.error) {
      console.log(`   Rate Limiting: Error - ${results.rateLimit.error}`);
    } else {
      console.log(`   Rate Limiting: ${results.rateLimit.rateLimitWorking ? 'Working' : 'Not working'}`);
    }

    // Log concurrency results
    if (results.concurrency.error) {
      console.log(`   Concurrency: Error - ${results.concurrency.error}`);
    } else {
      console.log(`   Concurrency: ${results.concurrency.successCount}/${results.concurrency.totalRequests} success, ${results.concurrency.averageResponseTime.toFixed(2)}ms avg`);
    }

    // Log availability results
    Object.entries(results.availability).forEach(([endpoint, metrics]) => {
      if (metrics.available) {
        console.log(`   ${endpoint}: Available (${metrics.responseTime}ms)`);
      } else {
        console.log(`   ${endpoint}: Unavailable - ${metrics.error || 'Unknown error'}`);
      }
    });

    // Log balance monitoring
    if (results.balanceMonitoring.available) {
      console.log(`   Balance Monitoring: Available`);
    } else {
      console.log(`   Balance Monitoring: Unavailable`);
    }
  }
}

module.exports = FaucetPerformanceTester;
