#!/usr/bin/env node

/**
 * Robust Smart Contract Wrapper
 * 
 * Enhanced smart contract interaction with comprehensive error handling,
 * retry logic, and security validation
 */

const { ethers } = require('ethers');
const { networkResilience } = require('./NetworkResilience');
const { securityValidator } = require('./SecurityValidator');
const { SuperNetError, ERROR_CATEGORIES } = require('./ErrorHandler');

// Contract operation types
const OPERATION_TYPES = {
  READ: 'READ',
  WRITE: 'WRITE',
  ESTIMATE: 'ESTIMATE'
};

// Default gas configuration
const DEFAULT_GAS_CONFIG = {
  gasLimit: 500000,
  gasPrice: null, // Will use network default
  maxFeePerGas: null,
  maxPriorityFeePerGas: null
};

class RobustContractWrapper {
  constructor(contractAddress, abi, provider, signer = null) {
    this.contractAddress = contractAddress;
    this.abi = abi;
    this.provider = provider;
    this.signer = signer;
    
    // Validate inputs
    securityValidator.validateEthereumAddress(contractAddress);
    
    // Create contract instances
    this.readOnlyContract = new ethers.Contract(contractAddress, abi, provider);
    this.writeContract = signer ? new ethers.Contract(contractAddress, abi, signer) : null;
    
    // Operation tracking
    this.operationHistory = [];
    this.gasEstimateCache = new Map();
  }

  /**
   * Execute read operation with error handling
   * @param {string} methodName Contract method name
   * @param {Array} params Method parameters
   * @param {Object} options Operation options
   * @returns {Promise} Method result
   */
  async read(methodName, params = [], options = {}) {
    this.validateMethodExists(methodName);
    this.validateParameters(methodName, params);

    const operation = {
      type: OPERATION_TYPES.READ,
      method: methodName,
      params,
      timestamp: Date.now()
    };

    try {
      const result = await networkResilience.retryOperation(
        () => this.readOnlyContract[methodName](...params),
        {
          maxRetries: options.maxRetries || 2,
          shouldRetry: this.shouldRetryRead,
          ...options.retry
        }
      );

      operation.success = true;
      operation.result = result;
      this.recordOperation(operation);

      return result;
    } catch (error) {
      operation.success = false;
      operation.error = error.message;
      this.recordOperation(operation);

      throw this.enhanceContractError(error, methodName, params);
    }
  }

  /**
   * Execute write operation with comprehensive error handling
   * @param {string} methodName Contract method name
   * @param {Array} params Method parameters
   * @param {Object} options Operation options
   * @returns {Promise} Transaction receipt
   */
  async write(methodName, params = [], options = {}) {
    if (!this.writeContract) {
      throw SuperNetError.createContractError('No signer provided for write operations');
    }

    this.validateMethodExists(methodName);
    this.validateParameters(methodName, params);

    const operation = {
      type: OPERATION_TYPES.WRITE,
      method: methodName,
      params,
      timestamp: Date.now()
    };

    try {
      // Estimate gas if not provided
      const gasConfig = await this.prepareGasConfig(methodName, params, options.gas);
      
      // Execute transaction with retry logic
      const receipt = await networkResilience.executeTransaction(
        () => this.writeContract[methodName](...params, gasConfig),
        {
          serviceName: 'blockchain-write',
          retry: {
            maxRetries: options.maxRetries || 1,
            shouldRetry: this.shouldRetryWrite,
            ...options.retry
          }
        }
      );

      operation.success = true;
      operation.transactionHash = receipt.transactionHash;
      operation.gasUsed = receipt.gasUsed.toString();
      this.recordOperation(operation);

      return receipt;
    } catch (error) {
      operation.success = false;
      operation.error = error.message;
      this.recordOperation(operation);

      throw this.enhanceContractError(error, methodName, params);
    }
  }

  /**
   * Estimate gas for operation
   * @param {string} methodName Contract method name
   * @param {Array} params Method parameters
   * @param {Object} options Estimation options
   * @returns {Promise<BigInt>} Gas estimate
   */
  async estimateGas(methodName, params = [], options = {}) {
    if (!this.writeContract) {
      throw SuperNetError.createContractError('No signer provided for gas estimation');
    }

    this.validateMethodExists(methodName);
    this.validateParameters(methodName, params);

    const cacheKey = this.createCacheKey(methodName, params);
    
    // Check cache if enabled
    if (options.useCache && this.gasEstimateCache.has(cacheKey)) {
      const cached = this.gasEstimateCache.get(cacheKey);
      if (Date.now() - cached.timestamp < (options.cacheTimeout || 60000)) {
        return cached.estimate;
      }
    }

    try {
      const estimate = await networkResilience.retryOperation(
        () => this.writeContract[methodName].estimateGas(...params),
        {
          maxRetries: options.maxRetries || 2,
          shouldRetry: this.shouldRetryEstimate
        }
      );

      // Cache result if enabled
      if (options.useCache) {
        this.gasEstimateCache.set(cacheKey, {
          estimate,
          timestamp: Date.now()
        });
      }

      return estimate;
    } catch (error) {
      throw this.enhanceContractError(error, methodName, params, 'gas estimation');
    }
  }

  /**
   * Batch read operations
   * @param {Array} operations Array of {method, params} objects
   * @param {Object} options Batch options
   * @returns {Promise<Array>} Array of results
   */
  async batchRead(operations, options = {}) {
    securityValidator.validateBatchSize(operations);

    const promises = operations.map(op => 
      this.read(op.method, op.params, options).catch(error => ({ error }))
    );

    const results = await Promise.all(promises);
    
    // Check for failures
    const failures = results.filter(r => r.error);
    if (failures.length > 0 && options.failOnAnyError) {
      throw SuperNetError.createContractError(
        `Batch read failed: ${failures.length} of ${operations.length} operations failed`
      );
    }

    return results;
  }

  /**
   * Prepare gas configuration for transaction
   * @param {string} methodName Method name
   * @param {Array} params Method parameters
   * @param {Object} userGasConfig User-provided gas config
   * @returns {Promise<Object>} Gas configuration
   */
  async prepareGasConfig(methodName, params, userGasConfig = {}) {
    const gasConfig = { ...DEFAULT_GAS_CONFIG, ...userGasConfig };

    // Validate gas parameters
    securityValidator.validateGasParameters(gasConfig);

    // Estimate gas if not provided
    if (!gasConfig.gasLimit || gasConfig.gasLimit === DEFAULT_GAS_CONFIG.gasLimit) {
      try {
        const estimate = await this.estimateGas(methodName, params, { useCache: true });
        gasConfig.gasLimit = estimate + (estimate / 10n); // Add 10% buffer
      } catch (error) {
        // Use default if estimation fails
        console.warn(`Gas estimation failed for ${methodName}, using default`);
      }
    }

    return gasConfig;
  }

  /**
   * Validate method exists on contract
   * @param {string} methodName Method name to validate
   */
  validateMethodExists(methodName) {
    if (!this.readOnlyContract[methodName]) {
      throw SuperNetError.createValidationError(`Method '${methodName}' does not exist on contract`);
    }
  }

  /**
   * Validate method parameters
   * @param {string} methodName Method name
   * @param {Array} params Parameters to validate
   */
  validateParameters(methodName, params) {
    if (!Array.isArray(params)) {
      throw SuperNetError.createValidationError('Parameters must be an array');
    }

    // Additional parameter validation can be added here
    // based on specific method requirements
  }

  /**
   * Enhance contract error with additional context
   * @param {Error} error Original error
   * @param {string} methodName Method name
   * @param {Array} params Method parameters
   * @param {string} operation Operation type
   * @returns {SuperNetError} Enhanced error
   */
  enhanceContractError(error, methodName, params, operation = 'execution') {
    let message = `Contract ${operation} failed for method '${methodName}': ${error.message}`;
    
    // Classify specific contract errors
    if (error.message.includes('revert')) {
      message = `Contract reverted during ${methodName}: ${this.extractRevertReason(error)}`;
    } else if (error.message.includes('gas')) {
      message = `Gas-related error in ${methodName}: ${error.message}`;
    } else if (error.message.includes('nonce')) {
      message = `Nonce error in ${methodName}: ${error.message}`;
    }

    return SuperNetError.createContractError(message, {
      contractAddress: this.contractAddress,
      methodName,
      paramCount: params.length,
      originalError: error.message,
      operation
    });
  }

  /**
   * Extract revert reason from error
   * @param {Error} error Contract error
   * @returns {string} Revert reason
   */
  extractRevertReason(error) {
    // Try to extract custom revert reason
    if (error.reason) {
      return error.reason;
    }
    
    if (error.data) {
      try {
        // Attempt to decode revert reason from error data
        const decoded = ethers.AbiCoder.defaultAbiCoder().decode(['string'], error.data);
        return decoded[0];
      } catch {
        return 'Unknown revert reason';
      }
    }
    
    return 'Transaction reverted without reason';
  }

  /**
   * Create cache key for gas estimates
   * @param {string} methodName Method name
   * @param {Array} params Parameters
   * @returns {string} Cache key
   */
  createCacheKey(methodName, params) {
    return `${methodName}-${JSON.stringify(params)}`;
  }

  /**
   * Record operation for history tracking
   * @param {Object} operation Operation details
   */
  recordOperation(operation) {
    this.operationHistory.push(operation);
    
    // Keep only last 100 operations
    if (this.operationHistory.length > 100) {
      this.operationHistory.shift();
    }
  }

  /**
   * Determine if read operation should be retried
   * @param {Error} error Error that occurred
   * @param {number} attempt Current attempt number
   * @returns {boolean} True if should retry
   */
  shouldRetryRead(error, attempt) {
    // Retry network errors but not contract logic errors
    return !error.message.includes('revert') && 
           !error.message.includes('invalid') &&
           attempt < 3;
  }

  /**
   * Determine if write operation should be retried
   * @param {Error} error Error that occurred
   * @param {number} attempt Current attempt number
   * @returns {boolean} True if should retry
   */
  shouldRetryWrite(error, attempt) {
    // Only retry specific network errors for writes
    return (error.message.includes('timeout') || 
            error.message.includes('network')) &&
           !error.message.includes('nonce') &&
           attempt < 1; // Very limited retries for writes
  }

  /**
   * Determine if gas estimation should be retried
   * @param {Error} error Error that occurred
   * @param {number} attempt Current attempt number
   * @returns {boolean} True if should retry
   */
  shouldRetryEstimate(error, attempt) {
    return !error.message.includes('revert') && attempt < 2;
  }

  /**
   * Get operation history
   * @returns {Array} Operation history
   */
  getOperationHistory() {
    return [...this.operationHistory];
  }

  /**
   * Get contract information
   * @returns {Object} Contract information
   */
  getContractInfo() {
    return {
      address: this.contractAddress,
      hasWriteAccess: !!this.writeContract,
      operationCount: this.operationHistory.length,
      cacheSize: this.gasEstimateCache.size
    };
  }
}

module.exports = {
  RobustContractWrapper,
  OPERATION_TYPES,
  DEFAULT_GAS_CONFIG
};
