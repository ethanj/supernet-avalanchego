#!/usr/bin/env node

/**
 * Security Validation Utilities
 * 
 * Comprehensive security validation for inputs, configurations,
 * and operations across SuperNet components
 */

const { ethers } = require('ethers');
const { SuperNetError, ERROR_CATEGORIES } = require('./ErrorHandler');

// Security constants
const SECURITY_LIMITS = {
  MAX_STRING_LENGTH: 1000,
  MAX_ARRAY_LENGTH: 100,
  MAX_VALUE_SIZE: 32 * 1024, // 32KB
  MIN_KEY_LENGTH: 1,
  MAX_KEY_LENGTH: 64,
  MAX_GAS_LIMIT: 8000000,
  MIN_GAS_PRICE: 1000000000, // 1 gwei
  MAX_BATCH_SIZE: 100
};

// Regex patterns for validation
const VALIDATION_PATTERNS = {
  ETHEREUM_ADDRESS: /^0x[a-fA-F0-9]{40}$/,
  PRIVATE_KEY: /^0x[a-fA-F0-9]{64}$/,
  TRANSACTION_HASH: /^0x[a-fA-F0-9]{64}$/,
  HEX_STRING: /^0x[a-fA-F0-9]*$/,
  ALPHANUMERIC: /^[a-zA-Z0-9]+$/,
  SAFE_FILENAME: /^[a-zA-Z0-9._-]+$/
};

class SecurityValidator {
  constructor() {
    this.validationCache = new Map();
  }

  /**
   * Validate Ethereum address
   * @param {string} address Address to validate
   * @param {boolean} allowZero Allow zero address
   * @returns {boolean} True if valid
   */
  validateEthereumAddress(address, allowZero = false) {
    if (!address || typeof address !== 'string') {
      throw SuperNetError.createValidationError('Address must be a non-empty string');
    }

    if (!VALIDATION_PATTERNS.ETHEREUM_ADDRESS.test(address)) {
      throw SuperNetError.createValidationError('Invalid Ethereum address format');
    }

    if (!allowZero && address === ethers.ZeroAddress) {
      throw SuperNetError.createValidationError('Zero address not allowed');
    }

    // Validate checksum if mixed case
    if (this.hasMixedCase(address)) {
      try {
        const checksumAddress = ethers.getAddress(address);
        if (checksumAddress !== address) {
          throw SuperNetError.createValidationError('Invalid address checksum');
        }
      } catch (error) {
        throw SuperNetError.createValidationError('Invalid address checksum');
      }
    }

    return true;
  }

  /**
   * Validate private key
   * @param {string} privateKey Private key to validate
   * @returns {boolean} True if valid
   */
  validatePrivateKey(privateKey) {
    if (!privateKey || typeof privateKey !== 'string') {
      throw SuperNetError.createValidationError('Private key must be a non-empty string');
    }

    if (!VALIDATION_PATTERNS.PRIVATE_KEY.test(privateKey)) {
      throw SuperNetError.createValidationError('Invalid private key format');
    }

    // Check if private key is valid by trying to create wallet
    try {
      new ethers.Wallet(privateKey);
    } catch (error) {
      throw SuperNetError.createValidationError('Invalid private key value');
    }

    return true;
  }

  /**
   * Validate transaction hash
   * @param {string} txHash Transaction hash to validate
   * @returns {boolean} True if valid
   */
  validateTransactionHash(txHash) {
    if (!txHash || typeof txHash !== 'string') {
      throw SuperNetError.createValidationError('Transaction hash must be a non-empty string');
    }

    if (!VALIDATION_PATTERNS.TRANSACTION_HASH.test(txHash)) {
      throw SuperNetError.createValidationError('Invalid transaction hash format');
    }

    return true;
  }

  /**
   * Validate key-value pair for KV store
   * @param {string|bytes32} key Key to validate
   * @param {string|bytes} value Value to validate
   * @returns {boolean} True if valid
   */
  validateKeyValuePair(key, value) {
    // Validate key
    if (!key) {
      throw SuperNetError.createValidationError('Key cannot be empty');
    }

    let keyBytes;
    if (typeof key === 'string') {
      if (key.startsWith('0x')) {
        // Hex string key
        if (!VALIDATION_PATTERNS.HEX_STRING.test(key)) {
          throw SuperNetError.createValidationError('Invalid hex key format');
        }
        keyBytes = ethers.getBytes(key);
      } else {
        // String key - convert to bytes32
        keyBytes = ethers.toUtf8Bytes(key);
      }
    } else {
      keyBytes = key;
    }

    if (keyBytes.length === 0 || keyBytes.length > SECURITY_LIMITS.MAX_KEY_LENGTH) {
      throw SuperNetError.createValidationError(
        `Key length must be between ${SECURITY_LIMITS.MIN_KEY_LENGTH} and ${SECURITY_LIMITS.MAX_KEY_LENGTH} bytes`
      );
    }

    // Validate value
    let valueBytes;
    if (typeof value === 'string') {
      if (value.startsWith('0x')) {
        valueBytes = ethers.getBytes(value);
      } else {
        valueBytes = ethers.toUtf8Bytes(value);
      }
    } else {
      valueBytes = value;
    }

    if (valueBytes.length > SECURITY_LIMITS.MAX_VALUE_SIZE) {
      throw SuperNetError.createValidationError(
        `Value size cannot exceed ${SECURITY_LIMITS.MAX_VALUE_SIZE} bytes`
      );
    }

    return true;
  }

  /**
   * Validate batch operation size
   * @param {Array} batch Batch array to validate
   * @returns {boolean} True if valid
   */
  validateBatchSize(batch) {
    if (!Array.isArray(batch)) {
      throw SuperNetError.createValidationError('Batch must be an array');
    }

    if (batch.length === 0) {
      throw SuperNetError.createValidationError('Batch cannot be empty');
    }

    if (batch.length > SECURITY_LIMITS.MAX_BATCH_SIZE) {
      throw SuperNetError.createValidationError(
        `Batch size cannot exceed ${SECURITY_LIMITS.MAX_BATCH_SIZE} items`
      );
    }

    return true;
  }

  /**
   * Validate gas parameters
   * @param {Object} gasParams Gas parameters object
   * @returns {boolean} True if valid
   */
  validateGasParameters(gasParams) {
    if (gasParams.gasLimit) {
      const gasLimit = Number(gasParams.gasLimit);
      if (isNaN(gasLimit) || gasLimit <= 0 || gasLimit > SECURITY_LIMITS.MAX_GAS_LIMIT) {
        throw SuperNetError.createValidationError(
          `Gas limit must be between 1 and ${SECURITY_LIMITS.MAX_GAS_LIMIT}`
        );
      }
    }

    if (gasParams.gasPrice) {
      const gasPrice = Number(gasParams.gasPrice);
      if (isNaN(gasPrice) || gasPrice < SECURITY_LIMITS.MIN_GAS_PRICE) {
        throw SuperNetError.createValidationError(
          `Gas price must be at least ${SECURITY_LIMITS.MIN_GAS_PRICE} wei`
        );
      }
    }

    return true;
  }

  /**
   * Validate URL for security
   * @param {string} url URL to validate
   * @param {Array} allowedHosts Allowed hostnames
   * @returns {boolean} True if valid
   */
  validateUrl(url, allowedHosts = []) {
    if (!url || typeof url !== 'string') {
      throw SuperNetError.createValidationError('URL must be a non-empty string');
    }

    let urlObj;
    try {
      urlObj = new URL(url);
    } catch (error) {
      throw SuperNetError.createValidationError('Invalid URL format');
    }

    // Check protocol
    if (!['http:', 'https:'].includes(urlObj.protocol)) {
      throw SuperNetError.createValidationError('Only HTTP and HTTPS protocols are allowed');
    }

    // Check allowed hosts if specified
    if (allowedHosts.length > 0 && !allowedHosts.includes(urlObj.hostname)) {
      throw SuperNetError.createValidationError(
        `Host ${urlObj.hostname} is not in allowed hosts list`
      );
    }

    // Prevent localhost access in production (if not explicitly allowed)
    if (!allowedHosts.includes('localhost') && 
        (urlObj.hostname === 'localhost' || urlObj.hostname === '127.0.0.1')) {
      // Allow localhost for development
      if (process.env.NODE_ENV === 'production') {
        throw SuperNetError.createValidationError('Localhost access not allowed in production');
      }
    }

    return true;
  }

  /**
   * Validate filename for security
   * @param {string} filename Filename to validate
   * @returns {boolean} True if valid
   */
  validateFilename(filename) {
    if (!filename || typeof filename !== 'string') {
      throw SuperNetError.createValidationError('Filename must be a non-empty string');
    }

    if (!VALIDATION_PATTERNS.SAFE_FILENAME.test(filename)) {
      throw SuperNetError.createValidationError('Filename contains invalid characters');
    }

    // Prevent directory traversal
    if (filename.includes('..') || filename.includes('/') || filename.includes('\\')) {
      throw SuperNetError.createValidationError('Filename cannot contain path separators');
    }

    return true;
  }

  /**
   * Sanitize string input
   * @param {string} input Input string to sanitize
   * @param {number} maxLength Maximum allowed length
   * @returns {string} Sanitized string
   */
  sanitizeString(input, maxLength = SECURITY_LIMITS.MAX_STRING_LENGTH) {
    if (!input || typeof input !== 'string') {
      return '';
    }

    // Trim and limit length
    let sanitized = input.trim().substring(0, maxLength);

    // Remove potentially dangerous characters
    sanitized = sanitized.replace(/[<>'"&]/g, '');

    return sanitized;
  }

  /**
   * Validate contract address and ensure it's deployed
   * @param {string} address Contract address
   * @param {ethers.Provider} provider Ethereum provider
   * @returns {Promise<boolean>} True if valid deployed contract
   */
  async validateDeployedContract(address, provider) {
    this.validateEthereumAddress(address);

    try {
      const code = await provider.getCode(address);
      if (code === '0x') {
        throw SuperNetError.createValidationError('Address is not a deployed contract');
      }
      return true;
    } catch (error) {
      if (error instanceof SuperNetError) {
        throw error;
      }
      throw SuperNetError.createValidationError(`Failed to verify contract deployment: ${error.message}`);
    }
  }

  /**
   * Validate rate limiting parameters
   * @param {Object} rateLimitConfig Rate limit configuration
   * @returns {boolean} True if valid
   */
  validateRateLimitConfig(rateLimitConfig) {
    const { windowMs, maxRequests, skipSuccessfulRequests } = rateLimitConfig;

    if (windowMs && (typeof windowMs !== 'number' || windowMs <= 0)) {
      throw SuperNetError.createValidationError('Window time must be a positive number');
    }

    if (maxRequests && (typeof maxRequests !== 'number' || maxRequests <= 0)) {
      throw SuperNetError.createValidationError('Max requests must be a positive number');
    }

    if (skipSuccessfulRequests !== undefined && typeof skipSuccessfulRequests !== 'boolean') {
      throw SuperNetError.createValidationError('Skip successful requests must be a boolean');
    }

    return true;
  }

  /**
   * Check if string has mixed case (for checksum validation)
   * @param {string} str String to check
   * @returns {boolean} True if has mixed case
   */
  hasMixedCase(str) {
    return str !== str.toLowerCase() && str !== str.toUpperCase();
  }

  /**
   * Validate environment configuration
   * @param {Object} config Environment configuration
   * @returns {boolean} True if valid
   */
  validateEnvironmentConfig(config) {
    const requiredFields = ['rpc', 'chainId'];
    const optionalFields = ['privateKey', 'faucetUrl', 'explorerUrl'];

    // Check required fields
    for (const field of requiredFields) {
      if (!config[field]) {
        throw SuperNetError.createValidationError(`Required field '${field}' is missing`);
      }
    }

    // Validate RPC URL
    this.validateUrl(config.rpc, ['localhost', '127.0.0.1']);

    // Validate chain ID
    if (typeof config.chainId !== 'number' || config.chainId <= 0) {
      throw SuperNetError.createValidationError('Chain ID must be a positive number');
    }

    // Validate optional URLs
    for (const urlField of ['faucetUrl', 'explorerUrl']) {
      if (config[urlField]) {
        this.validateUrl(config[urlField], ['localhost', '127.0.0.1']);
      }
    }

    // Validate private key if provided
    if (config.privateKey) {
      this.validatePrivateKey(config.privateKey);
    }

    return true;
  }
}

// Singleton instance for global use
const securityValidator = new SecurityValidator();

module.exports = {
  SecurityValidator,
  SECURITY_LIMITS,
  VALIDATION_PATTERNS,
  securityValidator
};
