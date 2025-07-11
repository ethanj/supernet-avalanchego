#!/usr/bin/env node

/**
 * Network Resilience Utilities
 * 
 * Provides robust network operations with retry logic, circuit breakers,
 * and graceful degradation for SuperNet components
 */

const axios = require('axios');
const { ethers } = require('ethers');
const { ErrorHandler, SuperNetError, ERROR_CATEGORIES } = require('./ErrorHandler');

// Retry configuration constants
const RETRY_CONFIG = {
  DEFAULT_MAX_RETRIES: 3,
  DEFAULT_RETRY_DELAY: 1000,
  EXPONENTIAL_BACKOFF_MULTIPLIER: 2,
  MAX_RETRY_DELAY: 30000,
  JITTER_FACTOR: 0.1
};

// Circuit breaker states
const CIRCUIT_STATES = {
  CLOSED: 'CLOSED',     // Normal operation
  OPEN: 'OPEN',         // Failing, reject requests
  HALF_OPEN: 'HALF_OPEN' // Testing if service recovered
};

class CircuitBreaker {
  constructor(name, options = {}) {
    this.name = name;
    this.failureThreshold = options.failureThreshold || 5;
    this.recoveryTimeout = options.recoveryTimeout || 60000; // 1 minute
    this.monitoringPeriod = options.monitoringPeriod || 10000; // 10 seconds
    
    this.state = CIRCUIT_STATES.CLOSED;
    this.failureCount = 0;
    this.lastFailureTime = null;
    this.successCount = 0;
  }

  /**
   * Execute operation with circuit breaker protection
   * @param {Function} operation Operation to execute
   * @returns {Promise} Operation result
   */
  async execute(operation) {
    if (this.state === CIRCUIT_STATES.OPEN) {
      if (this.shouldAttemptReset()) {
        this.state = CIRCUIT_STATES.HALF_OPEN;
      } else {
        throw SuperNetError.createNetworkError(
          `Circuit breaker ${this.name} is OPEN - service unavailable`,
          { circuitState: this.state, failureCount: this.failureCount }
        );
      }
    }

    try {
      const result = await operation();
      this.onSuccess();
      return result;
    } catch (error) {
      this.onFailure();
      throw error;
    }
  }

  /**
   * Handle successful operation
   */
  onSuccess() {
    this.failureCount = 0;
    this.successCount++;
    
    if (this.state === CIRCUIT_STATES.HALF_OPEN) {
      this.state = CIRCUIT_STATES.CLOSED;
    }
  }

  /**
   * Handle failed operation
   */
  onFailure() {
    this.failureCount++;
    this.lastFailureTime = Date.now();
    
    if (this.failureCount >= this.failureThreshold) {
      this.state = CIRCUIT_STATES.OPEN;
    }
  }

  /**
   * Check if circuit breaker should attempt reset
   * @returns {boolean} True if should attempt reset
   */
  shouldAttemptReset() {
    return this.lastFailureTime && 
           (Date.now() - this.lastFailureTime) > this.recoveryTimeout;
  }

  /**
   * Get circuit breaker status
   * @returns {Object} Status information
   */
  getStatus() {
    return {
      name: this.name,
      state: this.state,
      failureCount: this.failureCount,
      successCount: this.successCount,
      lastFailureTime: this.lastFailureTime
    };
  }
}

class NetworkResilience {
  constructor() {
    this.errorHandler = new ErrorHandler();
    this.circuitBreakers = new Map();
  }

  /**
   * Get or create circuit breaker for service
   * @param {string} serviceName Service name
   * @param {Object} options Circuit breaker options
   * @returns {CircuitBreaker} Circuit breaker instance
   */
  getCircuitBreaker(serviceName, options = {}) {
    if (!this.circuitBreakers.has(serviceName)) {
      this.circuitBreakers.set(serviceName, new CircuitBreaker(serviceName, options));
    }
    return this.circuitBreakers.get(serviceName);
  }

  /**
   * Execute HTTP request with retry logic and circuit breaker
   * @param {Object} requestConfig Axios request configuration
   * @param {Object} options Retry and circuit breaker options
   * @returns {Promise} Request response
   */
  async executeHttpRequest(requestConfig, options = {}) {
    const serviceName = options.serviceName || this.extractServiceName(requestConfig.url);
    const circuitBreaker = this.getCircuitBreaker(serviceName, options.circuitBreaker);
    
    return circuitBreaker.execute(async () => {
      return this.retryOperation(
        () => axios(requestConfig),
        options.retry || {}
      );
    });
  }

  /**
   * Execute blockchain transaction with retry logic
   * @param {Function} transactionFunction Function that returns transaction
   * @param {Object} options Retry options
   * @returns {Promise} Transaction receipt
   */
  async executeTransaction(transactionFunction, options = {}) {
    const serviceName = options.serviceName || 'blockchain';
    const circuitBreaker = this.getCircuitBreaker(serviceName, options.circuitBreaker);
    
    return circuitBreaker.execute(async () => {
      return this.retryOperation(async () => {
        const tx = await transactionFunction();
        return tx.wait();
      }, options.retry || {});
    });
  }

  /**
   * Execute operation with retry logic
   * @param {Function} operation Operation to execute
   * @param {Object} retryOptions Retry configuration
   * @returns {Promise} Operation result
   */
  async retryOperation(operation, retryOptions = {}) {
    const maxRetries = retryOptions.maxRetries || RETRY_CONFIG.DEFAULT_MAX_RETRIES;
    const baseDelay = retryOptions.baseDelay || RETRY_CONFIG.DEFAULT_RETRY_DELAY;
    const shouldRetry = retryOptions.shouldRetry || this.defaultShouldRetry;
    
    let lastError;
    
    for (let attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await operation();
      } catch (error) {
        lastError = error;
        
        if (attempt === maxRetries || !shouldRetry(error, attempt)) {
          break;
        }
        
        const delay = this.calculateRetryDelay(baseDelay, attempt);
        await this.sleep(delay);
      }
    }
    
    throw this.enhanceErrorWithRetryInfo(lastError, maxRetries);
  }

  /**
   * Default retry condition checker
   * @param {Error} error Error that occurred
   * @param {number} attempt Current attempt number
   * @returns {boolean} True if should retry
   */
  defaultShouldRetry(error, attempt) {
    // Don't retry validation errors or user input errors
    if (error.category === ERROR_CATEGORIES.VALIDATION || 
        error.category === ERROR_CATEGORIES.USER_INPUT) {
      return false;
    }
    
    // Retry network errors
    if (error.code === 'ECONNREFUSED' || 
        error.code === 'ETIMEDOUT' || 
        error.code === 'ENOTFOUND') {
      return true;
    }
    
    // Retry HTTP 5xx errors
    if (error.response && error.response.status >= 500) {
      return true;
    }
    
    // Retry blockchain gas estimation errors
    if (error.message && error.message.includes('gas')) {
      return true;
    }
    
    return false;
  }

  /**
   * Calculate retry delay with exponential backoff and jitter
   * @param {number} baseDelay Base delay in milliseconds
   * @param {number} attempt Current attempt number
   * @returns {number} Delay in milliseconds
   */
  calculateRetryDelay(baseDelay, attempt) {
    const exponentialDelay = baseDelay * Math.pow(RETRY_CONFIG.EXPONENTIAL_BACKOFF_MULTIPLIER, attempt);
    const jitter = exponentialDelay * RETRY_CONFIG.JITTER_FACTOR * Math.random();
    const totalDelay = exponentialDelay + jitter;
    
    return Math.min(totalDelay, RETRY_CONFIG.MAX_RETRY_DELAY);
  }

  /**
   * Enhance error with retry information
   * @param {Error} error Original error
   * @param {number} maxRetries Maximum retries attempted
   * @returns {SuperNetError} Enhanced error
   */
  enhanceErrorWithRetryInfo(error, maxRetries) {
    const message = `Operation failed after ${maxRetries + 1} attempts: ${error.message}`;
    
    if (error instanceof SuperNetError) {
      error.message = message;
      error.details.retryAttempts = maxRetries + 1;
      return error;
    }
    
    return SuperNetError.createNetworkError(message, {
      originalError: error.message,
      retryAttempts: maxRetries + 1,
      errorCode: error.code
    });
  }

  /**
   * Extract service name from URL
   * @param {string} url Request URL
   * @returns {string} Service name
   */
  extractServiceName(url) {
    try {
      const urlObj = new URL(url);
      const port = urlObj.port;
      
      // Map common ports to service names
      const portToService = {
        '3000': 'faucet',
        '4000': 'explorer',
        '9650': 'avalanche-node'
      };
      
      return portToService[port] || urlObj.hostname;
    } catch {
      return 'unknown-service';
    }
  }

  /**
   * Check service health with timeout
   * @param {string} url Health check URL
   * @param {number} timeout Timeout in milliseconds
   * @returns {Promise<boolean>} True if service is healthy
   */
  async checkServiceHealth(url, timeout = 5000) {
    try {
      const response = await this.executeHttpRequest({
        method: 'GET',
        url,
        timeout
      }, {
        retry: { maxRetries: 1 },
        serviceName: this.extractServiceName(url)
      });
      
      return response.status === 200;
    } catch (error) {
      return false;
    }
  }

  /**
   * Wait for service to become available
   * @param {string} url Service URL
   * @param {Object} options Wait options
   * @returns {Promise<boolean>} True if service became available
   */
  async waitForService(url, options = {}) {
    const maxWaitTime = options.maxWaitTime || 60000; // 1 minute
    const checkInterval = options.checkInterval || 2000; // 2 seconds
    const startTime = Date.now();
    
    while (Date.now() - startTime < maxWaitTime) {
      if (await this.checkServiceHealth(url)) {
        return true;
      }
      
      await this.sleep(checkInterval);
    }
    
    return false;
  }

  /**
   * Get status of all circuit breakers
   * @returns {Array} Array of circuit breaker statuses
   */
  getCircuitBreakerStatuses() {
    return Array.from(this.circuitBreakers.values()).map(cb => cb.getStatus());
  }

  /**
   * Sleep for specified duration
   * @param {number} ms Milliseconds to sleep
   * @returns {Promise} Promise that resolves after delay
   */
  async sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

// Singleton instance for global use
const networkResilience = new NetworkResilience();

module.exports = {
  NetworkResilience,
  CircuitBreaker,
  CIRCUIT_STATES,
  RETRY_CONFIG,
  networkResilience
};
