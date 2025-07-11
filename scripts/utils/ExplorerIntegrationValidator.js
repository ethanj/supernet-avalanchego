#!/usr/bin/env node

/**
 * Explorer Integration Validator
 * 
 * Addresses Sprint 3 Critical Issue #1: Explorer API Integration
 * Provides robust explorer readiness checking and fallback mechanisms
 * for demo scenarios when explorer may not be fully ready
 */

const axios = require('axios');
const { networkResilience } = require('./NetworkResilience');
const { ErrorHandler, SuperNetError } = require('./ErrorHandler');

// Explorer API endpoints to validate
const EXPLORER_ENDPOINTS = {
  health: '/api/v1/health',
  status: '/api/v1/status',
  blocks: '/api/v1/blocks',
  transactions: '/api/v1/transactions',
  addresses: '/api/v1/addresses'
};

// Explorer readiness levels
const READINESS_LEVELS = {
  UNAVAILABLE: 'UNAVAILABLE',
  BASIC: 'BASIC',           // Health endpoint only
  PARTIAL: 'PARTIAL',       // Some API endpoints working
  FULL: 'FULL'              // All API endpoints working
};

class ExplorerIntegrationValidator {
  constructor(explorerUrl = 'http://localhost:4000') {
    this.explorerUrl = explorerUrl;
    this.errorHandler = new ErrorHandler();
    this.endpointStatus = new Map();
    this.readinessLevel = READINESS_LEVELS.UNAVAILABLE;
    this.lastValidation = null;
  }

  /**
   * Comprehensive explorer validation with fallback strategies
   * @returns {Object} Validation results with readiness level and available endpoints
   */
  async validateExplorerIntegration() {
    console.log('🔍 Validating explorer integration...');
    
    try {
      const validationResults = {
        readinessLevel: READINESS_LEVELS.UNAVAILABLE,
        availableEndpoints: [],
        unavailableEndpoints: [],
        fallbackStrategies: [],
        timestamp: new Date().toISOString()
      };

      // Test each endpoint
      for (const [name, endpoint] of Object.entries(EXPLORER_ENDPOINTS)) {
        const isAvailable = await this.testEndpoint(endpoint);
        this.endpointStatus.set(name, isAvailable);
        
        if (isAvailable) {
          validationResults.availableEndpoints.push(name);
        } else {
          validationResults.unavailableEndpoints.push(name);
        }
      }

      // Determine readiness level
      validationResults.readinessLevel = this.calculateReadinessLevel();
      this.readinessLevel = validationResults.readinessLevel;

      // Generate fallback strategies
      validationResults.fallbackStrategies = this.generateFallbackStrategies(validationResults);

      this.lastValidation = validationResults;
      this.logValidationResults(validationResults);

      return validationResults;
    } catch (error) {
      this.errorHandler.handleError(error, { context: 'explorer_validation' });
      return {
        readinessLevel: READINESS_LEVELS.UNAVAILABLE,
        error: error.message,
        timestamp: new Date().toISOString()
      };
    }
  }

  /**
   * Test individual explorer endpoint
   * @param {string} endpoint Endpoint path to test
   * @returns {boolean} True if endpoint is available
   */
  async testEndpoint(endpoint) {
    try {
      const response = await networkResilience.executeHttpRequest({
        method: 'GET',
        url: `${this.explorerUrl}${endpoint}`,
        timeout: 5000
      }, {
        retry: { maxRetries: 1 },
        serviceName: 'explorer'
      });

      return response.status >= 200 && response.status < 300;
    } catch (error) {
      return false;
    }
  }

  /**
   * Calculate explorer readiness level based on available endpoints
   * @returns {string} Readiness level
   */
  calculateReadinessLevel() {
    const availableCount = Array.from(this.endpointStatus.values()).filter(Boolean).length;
    const totalCount = this.endpointStatus.size;

    if (availableCount === 0) {
      return READINESS_LEVELS.UNAVAILABLE;
    } else if (availableCount === 1 && this.endpointStatus.get('health')) {
      return READINESS_LEVELS.BASIC;
    } else if (availableCount < totalCount) {
      return READINESS_LEVELS.PARTIAL;
    } else {
      return READINESS_LEVELS.FULL;
    }
  }

  /**
   * Generate fallback strategies based on explorer readiness
   * @param {Object} validationResults Validation results
   * @returns {Array} Array of fallback strategies
   */
  generateFallbackStrategies(validationResults) {
    const strategies = [];

    switch (validationResults.readinessLevel) {
      case READINESS_LEVELS.UNAVAILABLE:
        strategies.push({
          strategy: 'MOCK_EXPLORER',
          description: 'Use mock explorer data for demonstrations',
          implementation: 'Show pre-generated transaction screenshots'
        });
        strategies.push({
          strategy: 'DIRECT_RPC',
          description: 'Query blockchain directly via RPC',
          implementation: 'Use ethers.js to query transaction data directly'
        });
        break;

      case READINESS_LEVELS.BASIC:
        strategies.push({
          strategy: 'HEALTH_ONLY',
          description: 'Show explorer is running but APIs not ready',
          implementation: 'Display explorer status with "APIs starting up" message'
        });
        strategies.push({
          strategy: 'WAIT_AND_RETRY',
          description: 'Wait for APIs to become available',
          implementation: 'Implement polling with timeout for API readiness'
        });
        break;

      case READINESS_LEVELS.PARTIAL:
        strategies.push({
          strategy: 'GRACEFUL_DEGRADATION',
          description: 'Use available endpoints, skip unavailable ones',
          implementation: 'Show available data, indicate which features are loading'
        });
        strategies.push({
          strategy: 'HYBRID_APPROACH',
          description: 'Combine explorer data with direct RPC queries',
          implementation: 'Use explorer where available, RPC for missing data'
        });
        break;

      case READINESS_LEVELS.FULL:
        strategies.push({
          strategy: 'FULL_INTEGRATION',
          description: 'Use all explorer features normally',
          implementation: 'Standard demo flow with all explorer features'
        });
        break;
    }

    return strategies;
  }

  /**
   * Get transaction data with fallback mechanisms
   * @param {string} txHash Transaction hash
   * @returns {Object} Transaction data or fallback information
   */
  async getTransactionWithFallback(txHash) {
    // Try explorer API first
    if (this.readinessLevel === READINESS_LEVELS.FULL || 
        this.readinessLevel === READINESS_LEVELS.PARTIAL) {
      try {
        const response = await axios.get(`${this.explorerUrl}/api/v1/transactions/${txHash}`);
        return {
          source: 'explorer',
          data: response.data,
          success: true
        };
      } catch (error) {
        console.warn(`Explorer API failed for transaction ${txHash}, falling back to RPC`);
      }
    }

    // Fallback to direct RPC query
    try {
      const { ethers } = require('ethers');
      const provider = new ethers.JsonRpcProvider('http://localhost:9650/ext/bc/C/rpc');
      
      const tx = await provider.getTransaction(txHash);
      const receipt = await provider.getTransactionReceipt(txHash);
      
      return {
        source: 'rpc',
        data: {
          hash: tx.hash,
          blockNumber: tx.blockNumber,
          from: tx.from,
          to: tx.to,
          value: tx.value.toString(),
          gasUsed: receipt?.gasUsed?.toString(),
          status: receipt?.status
        },
        success: true
      };
    } catch (error) {
      return {
        source: 'none',
        error: error.message,
        success: false
      };
    }
  }

  /**
   * Generate explorer URL for transaction with fallback message
   * @param {string} txHash Transaction hash
   * @returns {Object} URL and display information
   */
  generateTransactionUrl(txHash) {
    const explorerUrl = `${this.explorerUrl}/tx/${txHash}`;
    
    switch (this.readinessLevel) {
      case READINESS_LEVELS.FULL:
        return {
          url: explorerUrl,
          displayText: `View in Explorer: ${explorerUrl}`,
          available: true
        };
        
      case READINESS_LEVELS.PARTIAL:
        return {
          url: explorerUrl,
          displayText: `Explorer (limited): ${explorerUrl}`,
          available: true,
          warning: 'Some explorer features may not be available'
        };
        
      case READINESS_LEVELS.BASIC:
        return {
          url: explorerUrl,
          displayText: `Explorer starting: ${explorerUrl}`,
          available: false,
          warning: 'Explorer APIs are still starting up'
        };
        
      default:
        return {
          url: null,
          displayText: 'Explorer unavailable - transaction can be verified via RPC',
          available: false,
          warning: 'Explorer service is not running'
        };
    }
  }

  /**
   * Wait for explorer to reach minimum readiness level
   * @param {string} minimumLevel Minimum required readiness level
   * @param {number} timeout Timeout in milliseconds
   * @returns {boolean} True if minimum level reached
   */
  async waitForReadinessLevel(minimumLevel = READINESS_LEVELS.BASIC, timeout = 60000) {
    const startTime = Date.now();
    
    while (Date.now() - startTime < timeout) {
      await this.validateExplorerIntegration();
      
      if (this.isReadinessLevelSufficient(this.readinessLevel, minimumLevel)) {
        return true;
      }
      
      console.log(`⏳ Waiting for explorer readiness (current: ${this.readinessLevel}, required: ${minimumLevel})`);
      await this.sleep(5000);
    }
    
    console.warn(`⚠️  Explorer did not reach ${minimumLevel} readiness within ${timeout}ms`);
    return false;
  }

  /**
   * Check if current readiness level meets minimum requirement
   * @param {string} current Current readiness level
   * @param {string} minimum Minimum required level
   * @returns {boolean} True if sufficient
   */
  isReadinessLevelSufficient(current, minimum) {
    const levels = [
      READINESS_LEVELS.UNAVAILABLE,
      READINESS_LEVELS.BASIC,
      READINESS_LEVELS.PARTIAL,
      READINESS_LEVELS.FULL
    ];
    
    return levels.indexOf(current) >= levels.indexOf(minimum);
  }

  /**
   * Log validation results
   * @param {Object} results Validation results
   */
  logValidationResults(results) {
    const icons = {
      [READINESS_LEVELS.UNAVAILABLE]: '❌',
      [READINESS_LEVELS.BASIC]: '🟡',
      [READINESS_LEVELS.PARTIAL]: '🟠',
      [READINESS_LEVELS.FULL]: '✅'
    };

    const icon = icons[results.readinessLevel] || '❓';
    console.log(`${icon} Explorer readiness: ${results.readinessLevel}`);
    
    if (results.availableEndpoints.length > 0) {
      console.log(`   ✅ Available: ${results.availableEndpoints.join(', ')}`);
    }
    
    if (results.unavailableEndpoints.length > 0) {
      console.log(`   ❌ Unavailable: ${results.unavailableEndpoints.join(', ')}`);
    }
    
    if (results.fallbackStrategies.length > 0) {
      console.log(`   🔄 Fallback strategies: ${results.fallbackStrategies.length} available`);
    }
  }

  /**
   * Get current explorer status
   * @returns {Object} Current status information
   */
  getStatus() {
    return {
      readinessLevel: this.readinessLevel,
      endpointStatus: Object.fromEntries(this.endpointStatus),
      lastValidation: this.lastValidation,
      explorerUrl: this.explorerUrl
    };
  }

  /**
   * Sleep for specified duration
   * @param {number} ms Milliseconds to sleep
   */
  async sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

// Singleton instance
const explorerIntegrationValidator = new ExplorerIntegrationValidator();

module.exports = {
  ExplorerIntegrationValidator,
  EXPLORER_ENDPOINTS,
  READINESS_LEVELS,
  explorerIntegrationValidator
};
