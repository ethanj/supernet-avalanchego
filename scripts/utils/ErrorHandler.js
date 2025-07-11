#!/usr/bin/env node

/**
 * Comprehensive Error Handling Framework
 * 
 * Centralized error handling with proper logging, recovery, and user feedback
 * Following clean code principles with focused error management
 */

const fs = require('fs');
const path = require('path');

// Error severity levels
const ERROR_LEVELS = {
  CRITICAL: 'CRITICAL',
  ERROR: 'ERROR', 
  WARNING: 'WARNING',
  INFO: 'INFO'
};

// Error categories for better classification
const ERROR_CATEGORIES = {
  NETWORK: 'NETWORK',
  CONTRACT: 'CONTRACT',
  VALIDATION: 'VALIDATION',
  CONFIGURATION: 'CONFIGURATION',
  SYSTEM: 'SYSTEM',
  USER_INPUT: 'USER_INPUT'
};

class SuperNetError extends Error {
  constructor(message, category, level = ERROR_LEVELS.ERROR, details = {}) {
    super(message);
    this.name = 'SuperNetError';
    this.category = category;
    this.level = level;
    this.details = details;
    this.timestamp = new Date().toISOString();
    this.stack = Error.captureStackTrace ? Error.captureStackTrace(this, SuperNetError) : this.stack;
  }

  /**
   * Convert error to JSON for logging
   * @returns {Object} Serializable error object
   */
  toJSON() {
    return {
      name: this.name,
      message: this.message,
      category: this.category,
      level: this.level,
      details: this.details,
      timestamp: this.timestamp,
      stack: this.stack
    };
  }
}

class ErrorHandler {
  constructor(logDirectory = path.join(__dirname, '../../logs')) {
    this.logDirectory = logDirectory;
    this.ensureLogDirectory();
  }

  /**
   * Ensure log directory exists
   */
  ensureLogDirectory() {
    if (!fs.existsSync(this.logDirectory)) {
      fs.mkdirSync(this.logDirectory, { recursive: true });
    }
  }

  /**
   * Handle error with appropriate logging and user feedback
   * @param {Error|SuperNetError} error Error to handle
   * @param {Object} context Additional context information
   * @returns {Object} Error handling result
   */
  handleError(error, context = {}) {
    const errorInfo = this.normalizeError(error);
    const handlingResult = {
      handled: true,
      shouldExit: false,
      userMessage: '',
      loggedToFile: false
    };

    try {
      // Log error to file
      this.logErrorToFile(errorInfo, context);
      handlingResult.loggedToFile = true;

      // Determine user message and exit behavior
      const userResponse = this.generateUserResponse(errorInfo);
      handlingResult.userMessage = userResponse.message;
      handlingResult.shouldExit = userResponse.shouldExit;

      // Console output based on error level
      this.outputToConsole(errorInfo, userResponse.message);

      return handlingResult;
    } catch (handlingError) {
      console.error('❌ Error handler failed:', handlingError.message);
      console.error('❌ Original error:', error.message);
      return { ...handlingResult, handled: false };
    }
  }

  /**
   * Normalize error to consistent format
   * @param {Error|SuperNetError} error Error to normalize
   * @returns {Object} Normalized error information
   */
  normalizeError(error) {
    if (error instanceof SuperNetError) {
      return error.toJSON();
    }

    // Classify common error types
    const category = this.classifyError(error);
    const level = this.determineSeverity(error, category);

    return {
      name: error.name || 'Error',
      message: error.message || 'Unknown error occurred',
      category,
      level,
      details: {
        code: error.code,
        errno: error.errno,
        syscall: error.syscall,
        path: error.path
      },
      timestamp: new Date().toISOString(),
      stack: error.stack
    };
  }

  /**
   * Classify error by type and content
   * @param {Error} error Error to classify
   * @returns {string} Error category
   */
  classifyError(error) {
    const message = error.message.toLowerCase();
    
    if (message.includes('network') || message.includes('connection') || 
        message.includes('timeout') || error.code === 'ECONNREFUSED') {
      return ERROR_CATEGORIES.NETWORK;
    }
    
    if (message.includes('contract') || message.includes('revert') || 
        message.includes('gas') || message.includes('transaction')) {
      return ERROR_CATEGORIES.CONTRACT;
    }
    
    if (message.includes('invalid') || message.includes('validation') || 
        message.includes('required')) {
      return ERROR_CATEGORIES.VALIDATION;
    }
    
    if (message.includes('config') || message.includes('environment') || 
        error.code === 'ENOENT') {
      return ERROR_CATEGORIES.CONFIGURATION;
    }
    
    return ERROR_CATEGORIES.SYSTEM;
  }

  /**
   * Determine error severity level
   * @param {Error} error Error to evaluate
   * @param {string} category Error category
   * @returns {string} Severity level
   */
  determineSeverity(error, category) {
    // Critical errors that should stop execution
    if (category === ERROR_CATEGORIES.CONFIGURATION && 
        (error.code === 'ENOENT' || error.message.includes('genesis'))) {
      return ERROR_LEVELS.CRITICAL;
    }
    
    if (category === ERROR_CATEGORIES.CONTRACT && 
        error.message.includes('deployment')) {
      return ERROR_LEVELS.CRITICAL;
    }
    
    // Network errors are usually recoverable
    if (category === ERROR_CATEGORIES.NETWORK) {
      return ERROR_LEVELS.WARNING;
    }
    
    // Validation errors are user-fixable
    if (category === ERROR_CATEGORIES.VALIDATION) {
      return ERROR_LEVELS.WARNING;
    }
    
    return ERROR_LEVELS.ERROR;
  }

  /**
   * Generate appropriate user response
   * @param {Object} errorInfo Normalized error information
   * @returns {Object} User response with message and exit behavior
   */
  generateUserResponse(errorInfo) {
    const responses = {
      [ERROR_CATEGORIES.NETWORK]: {
        message: `🌐 Network issue: ${errorInfo.message}. Please check your connection and try again.`,
        shouldExit: false
      },
      [ERROR_CATEGORIES.CONTRACT]: {
        message: `📋 Smart contract issue: ${errorInfo.message}. Check contract deployment and configuration.`,
        shouldExit: errorInfo.level === ERROR_LEVELS.CRITICAL
      },
      [ERROR_CATEGORIES.VALIDATION]: {
        message: `⚠️  Validation error: ${errorInfo.message}. Please check your input and try again.`,
        shouldExit: false
      },
      [ERROR_CATEGORIES.CONFIGURATION]: {
        message: `⚙️  Configuration issue: ${errorInfo.message}. Please check your setup.`,
        shouldExit: errorInfo.level === ERROR_LEVELS.CRITICAL
      },
      [ERROR_CATEGORIES.USER_INPUT]: {
        message: `👤 Input error: ${errorInfo.message}. Please provide valid input.`,
        shouldExit: false
      }
    };

    return responses[errorInfo.category] || {
      message: `❌ Unexpected error: ${errorInfo.message}. Please check the logs for details.`,
      shouldExit: errorInfo.level === ERROR_LEVELS.CRITICAL
    };
  }

  /**
   * Output error information to console
   * @param {Object} errorInfo Normalized error information
   * @param {string} userMessage User-friendly message
   */
  outputToConsole(errorInfo, userMessage) {
    const levelColors = {
      [ERROR_LEVELS.CRITICAL]: '\x1b[41m', // Red background
      [ERROR_LEVELS.ERROR]: '\x1b[31m',    // Red text
      [ERROR_LEVELS.WARNING]: '\x1b[33m',  // Yellow text
      [ERROR_LEVELS.INFO]: '\x1b[36m'      // Cyan text
    };

    const color = levelColors[errorInfo.level] || '\x1b[31m';
    const reset = '\x1b[0m';

    console.error(`${color}${userMessage}${reset}`);
    
    if (errorInfo.level === ERROR_LEVELS.CRITICAL) {
      console.error(`${color}This is a critical error that requires immediate attention.${reset}`);
    }
  }

  /**
   * Log error to file with rotation
   * @param {Object} errorInfo Normalized error information
   * @param {Object} context Additional context
   */
  logErrorToFile(errorInfo, context) {
    const logEntry = {
      ...errorInfo,
      context,
      pid: process.pid,
      nodeVersion: process.version,
      platform: process.platform
    };

    const logFileName = `supernet-errors-${new Date().toISOString().split('T')[0]}.log`;
    const logFilePath = path.join(this.logDirectory, logFileName);
    
    const logLine = JSON.stringify(logEntry) + '\n';
    
    fs.appendFileSync(logFilePath, logLine);
  }

  /**
   * Create specific error types for common scenarios
   */
  static createNetworkError(message, details = {}) {
    return new SuperNetError(message, ERROR_CATEGORIES.NETWORK, ERROR_LEVELS.WARNING, details);
  }

  static createContractError(message, details = {}) {
    return new SuperNetError(message, ERROR_CATEGORIES.CONTRACT, ERROR_LEVELS.ERROR, details);
  }

  static createValidationError(message, details = {}) {
    return new SuperNetError(message, ERROR_CATEGORIES.VALIDATION, ERROR_LEVELS.WARNING, details);
  }

  static createConfigurationError(message, details = {}) {
    return new SuperNetError(message, ERROR_CATEGORIES.CONFIGURATION, ERROR_LEVELS.CRITICAL, details);
  }

  static createCriticalError(message, details = {}) {
    return new SuperNetError(message, ERROR_CATEGORIES.SYSTEM, ERROR_LEVELS.CRITICAL, details);
  }
}

// Global error handler setup
function setupGlobalErrorHandling() {
  const errorHandler = new ErrorHandler();

  process.on('uncaughtException', (error) => {
    const result = errorHandler.handleError(error, { type: 'uncaughtException' });
    console.error('🚨 Uncaught Exception - Application will exit');
    process.exit(1);
  });

  process.on('unhandledRejection', (reason, promise) => {
    const error = reason instanceof Error ? reason : new Error(String(reason));
    const result = errorHandler.handleError(error, { 
      type: 'unhandledRejection',
      promise: promise.toString()
    });
    
    if (result.shouldExit) {
      console.error('🚨 Unhandled Promise Rejection - Application will exit');
      process.exit(1);
    }
  });

  return errorHandler;
}

module.exports = {
  ErrorHandler,
  SuperNetError,
  ERROR_LEVELS,
  ERROR_CATEGORIES,
  setupGlobalErrorHandling
};
