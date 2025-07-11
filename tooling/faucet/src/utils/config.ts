/**
 * @fileoverview Configuration management for SuperNet Faucet
 * 
 * This module handles loading and validating configuration from environment variables
 * with sensible defaults for development and production environments.
 */

import { FaucetConfig } from '../types/index.js';

/**
 * Load and validate configuration from environment variables
 * @returns Validated faucet configuration
 * @throws Error if required environment variables are missing or invalid
 */
export function loadConfig(): FaucetConfig {
  // Required environment variables
  const requiredEnvVars = ['PRIVATE_KEY', 'RPC_URL'];
  const missing = requiredEnvVars.filter(key => !process.env[key]);
  
  if (missing.length > 0) {
    throw new Error(`Missing required environment variables: ${missing.join(', ')}`);
  }

  // Validate private key format
  const privateKey = process.env.PRIVATE_KEY!;
  if (!/^[0-9a-fA-F]{64}$/.test(privateKey.replace(/^0x/, ''))) {
    throw new Error('PRIVATE_KEY must be a valid 64-character hex string');
  }

  // Parse numeric values with validation
  const port = parseInt(process.env.PORT || '3000', 10);
  if (isNaN(port) || port < 1 || port > 65535) {
    throw new Error('PORT must be a valid port number (1-65535)');
  }

  const chainId = parseInt(process.env.CHAIN_ID || '99999', 10);
  if (isNaN(chainId) || chainId < 1) {
    throw new Error('CHAIN_ID must be a positive integer');
  }

  const gasLimit = parseInt(process.env.GAS_LIMIT || '21000', 10);
  if (isNaN(gasLimit) || gasLimit < 21000) {
    throw new Error('GAS_LIMIT must be at least 21000');
  }

  const redisPort = parseInt(process.env.REDIS_PORT || '6379', 10);
  if (isNaN(redisPort) || redisPort < 1 || redisPort > 65535) {
    throw new Error('REDIS_PORT must be a valid port number (1-65535)');
  }

  const redisDb = parseInt(process.env.REDIS_DB || '0', 10);
  if (isNaN(redisDb) || redisDb < 0 || redisDb > 15) {
    throw new Error('REDIS_DB must be between 0 and 15');
  }

  // Parse rate limiting values
  const rateLimitMax = parseInt(process.env.RATE_LIMIT_MAX || '1', 10);
  if (isNaN(rateLimitMax) || rateLimitMax < 1) {
    throw new Error('RATE_LIMIT_MAX must be a positive integer');
  }

  const rateLimitWindowMs = parseInt(process.env.RATE_LIMIT_WINDOW_MS || '3600000', 10); // 1 hour default
  if (isNaN(rateLimitWindowMs) || rateLimitWindowMs < 1000) {
    throw new Error('RATE_LIMIT_WINDOW_MS must be at least 1000 (1 second)');
  }

  // Validate and parse drip amount (in wei)
  const dripAmount = process.env.DRIP_AMOUNT || '1000000000000000000'; // 1 AVAX default
  if (!/^\d+$/.test(dripAmount)) {
    throw new Error('DRIP_AMOUNT must be a positive integer (wei)');
  }

  // Validate and parse max priority fee per gas (in wei)
  const maxPriorityFeePerGas = process.env.MAX_PRIORITY_FEE_PER_GAS || '25000000000'; // 25 nAVAX default
  if (!/^\d+$/.test(maxPriorityFeePerGas)) {
    throw new Error('MAX_PRIORITY_FEE_PER_GAS must be a positive integer (wei)');
  }

  // Parse CORS origins
  let corsOrigin: string | string[] | boolean = process.env.CORS_ORIGIN || '*';
  if (corsOrigin === 'true') {
    corsOrigin = true;
  } else if (corsOrigin === 'false') {
    corsOrigin = false;
  } else if (corsOrigin.includes(',')) {
    corsOrigin = corsOrigin.split(',').map(origin => origin.trim());
  }

  const config: FaucetConfig = {
    port,
    rpcUrl: process.env.RPC_URL!,
    chainId,
    privateKey: privateKey.replace(/^0x/, ''), // Remove 0x prefix if present
    dripAmount,
    gasLimit,
    maxPriorityFeePerGas,
    rateLimit: {
      max: rateLimitMax,
      windowMs: rateLimitWindowMs,
      skipSuccessfulRequests: process.env.RATE_LIMIT_SKIP_SUCCESSFUL === 'true',
    },
    redis: {
      host: process.env.REDIS_HOST || 'localhost',
      port: redisPort,
      password: process.env.REDIS_PASSWORD,
      db: redisDb,
    },
    cors: {
      origin: corsOrigin,
      methods: (process.env.CORS_METHODS || 'GET,POST,OPTIONS').split(','),
      credentials: process.env.CORS_CREDENTIALS === 'true',
    },
  };

  return config;
}

/**
 * Get environment-specific defaults
 * @returns Environment name and whether it's production
 */
export function getEnvironment(): { env: string; isProduction: boolean } {
  const env = process.env.NODE_ENV || 'development';
  const isProduction = env === 'production';
  
  return { env, isProduction };
}

/**
 * Validate configuration at startup
 * @param config Configuration to validate
 * @throws Error if configuration is invalid
 */
export function validateConfig(config: FaucetConfig): void {
  // Validate RPC URL format
  try {
    new URL(config.rpcUrl);
  } catch {
    throw new Error('RPC_URL must be a valid URL');
  }

  // Validate drip amount is reasonable (not too small or too large)
  const dripAmountBigInt = BigInt(config.dripAmount);
  const minDrip = BigInt('1000000000000000'); // 0.001 AVAX
  const maxDrip = BigInt('100000000000000000000'); // 100 AVAX
  
  if (dripAmountBigInt < minDrip) {
    throw new Error('DRIP_AMOUNT is too small (minimum 0.001 AVAX)');
  }
  
  if (dripAmountBigInt > maxDrip) {
    throw new Error('DRIP_AMOUNT is too large (maximum 100 AVAX)');
  }

  // Validate max priority fee is reasonable
  const maxPriorityFeeBigInt = BigInt(config.maxPriorityFeePerGas);
  const minFee = BigInt('1000000000'); // 1 nAVAX
  const maxFee = BigInt('1000000000000'); // 1000 nAVAX
  
  if (maxPriorityFeeBigInt < minFee) {
    throw new Error('MAX_PRIORITY_FEE_PER_GAS is too small (minimum 1 nAVAX)');
  }
  
  if (maxPriorityFeeBigInt > maxFee) {
    throw new Error('MAX_PRIORITY_FEE_PER_GAS is too large (maximum 1000 nAVAX)');
  }

  // Validate rate limiting makes sense
  if (config.rateLimit.windowMs < 60000) { // Less than 1 minute
    console.warn('Rate limit window is very short, consider increasing for production');
  }
  
  if (config.rateLimit.max > 10) {
    console.warn('Rate limit max is high, consider reducing for production');
  }
}

/**
 * Log configuration (without sensitive data) for debugging
 * @param config Configuration to log
 */
export function logConfig(config: FaucetConfig): void {
  const { env, isProduction } = getEnvironment();
  
  console.log('🔧 Faucet Configuration:');
  console.log(`   Environment: ${env}`);
  console.log(`   Port: ${config.port}`);
  console.log(`   RPC URL: ${config.rpcUrl}`);
  console.log(`   Chain ID: ${config.chainId}`);
  console.log(`   Drip Amount: ${config.dripAmount} wei`);
  console.log(`   Gas Limit: ${config.gasLimit}`);
  console.log(`   Max Priority Fee: ${config.maxPriorityFeePerGas} wei`);
  console.log(`   Rate Limit: ${config.rateLimit.max} requests per ${config.rateLimit.windowMs}ms`);
  console.log(`   Redis: ${config.redis.host}:${config.redis.port}/${config.redis.db}`);
  console.log(`   CORS Origin: ${JSON.stringify(config.cors.origin)}`);
  
  if (!isProduction) {
    console.log(`   Private Key: ${config.privateKey.substring(0, 8)}...`);
  }
}
