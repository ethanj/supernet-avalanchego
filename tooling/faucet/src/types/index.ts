/**
 * @fileoverview Type definitions for SuperNet Faucet
 * 
 * This file contains all TypeScript type definitions used throughout the faucet application.
 * It defines request/response schemas, configuration types, and service interfaces.
 */

import { z } from 'zod';

/**
 * Schema for drip request validation
 * Validates that the address is a valid Ethereum address format
 */
export const DripRequestSchema = z.object({
  address: z.string()
    .regex(/^0x[a-fA-F0-9]{40}$/, 'Invalid Ethereum address format')
    .describe('Recipient Ethereum address for the faucet drip'),
});

/**
 * Type for validated drip request
 */
export type DripRequest = z.infer<typeof DripRequestSchema>;

/**
 * Response schema for successful drip operation
 */
export const DripResponseSchema = z.object({
  success: z.boolean().describe('Whether the drip was successful'),
  txHash: z.string().describe('Transaction hash of the drip transaction'),
  amount: z.string().describe('Amount sent in wei as string'),
  recipient: z.string().describe('Recipient address'),
  timestamp: z.number().describe('Unix timestamp of the transaction'),
});

/**
 * Type for drip response
 */
export type DripResponse = z.infer<typeof DripResponseSchema>;

/**
 * Error response schema
 */
export const ErrorResponseSchema = z.object({
  success: z.literal(false),
  error: z.string().describe('Error message'),
  code: z.string().optional().describe('Error code for programmatic handling'),
  retryAfter: z.number().optional().describe('Seconds until retry is allowed (for rate limiting)'),
});

/**
 * Type for error response
 */
export type ErrorResponse = z.infer<typeof ErrorResponseSchema>;

/**
 * Configuration interface for the faucet service
 */
export interface FaucetConfig {
  /** Port for the HTTP server */
  port: number;
  
  /** RPC URL for the LocalNet */
  rpcUrl: string;
  
  /** Chain ID for the network */
  chainId: number;
  
  /** Private key for the faucet wallet (hex string without 0x prefix) */
  privateKey: string;
  
  /** Amount to send per drip in wei */
  dripAmount: string;
  
  /** Gas limit for transactions */
  gasLimit: number;
  
  /** Max priority fee per gas in wei */
  maxPriorityFeePerGas: string;
  
  /** Rate limiting configuration */
  rateLimit: {
    /** Maximum requests per window */
    max: number;
    /** Window duration in milliseconds */
    windowMs: number;
    /** Skip successful requests in rate limit counting */
    skipSuccessfulRequests: boolean;
  };
  
  /** Redis configuration for rate limiting */
  redis: {
    /** Redis host */
    host: string;
    /** Redis port */
    port: number;
    /** Redis password (optional) */
    password?: string;
    /** Redis database number */
    db: number;
  };
  
  /** CORS configuration */
  cors: {
    /** Allowed origins */
    origin: string | string[] | boolean;
    /** Allowed methods */
    methods: string[];
    /** Allow credentials */
    credentials: boolean;
  };
}

/**
 * Interface for rate limiting store
 */
export interface RateLimitStore {
  /** Increment the hit count for a key */
  incr(key: string): Promise<number>;
  
  /** Decrement the hit count for a key */
  decr(key: string): Promise<number>;
  
  /** Reset the hit count for a key */
  resetKey(key: string): Promise<void>;
  
  /** Set expiration for a key */
  expire(key: string, seconds: number): Promise<void>;
  
  /** Get the current hit count for a key */
  get(key: string): Promise<number | null>;
}

/**
 * Interface for blockchain service
 */
export interface BlockchainService {
  /** Send a drip transaction to the specified address */
  sendDrip(address: string): Promise<DripResponse>;
  
  /** Get the current balance of the faucet wallet */
  getBalance(): Promise<string>;
  
  /** Get the current gas price */
  getGasPrice(): Promise<string>;
  
  /** Check if the service is healthy (can connect to RPC) */
  isHealthy(): Promise<boolean>;
}

/**
 * Health check response
 */
export interface HealthResponse {
  status: 'healthy' | 'unhealthy';
  timestamp: number;
  version: string;
  services: {
    rpc: boolean;
    redis: boolean;
  };
  faucet: {
    balance: string;
    address: string;
  };
}

/**
 * Metrics response for monitoring
 */
export interface MetricsResponse {
  totalDrips: number;
  totalAmount: string;
  successfulDrips: number;
  failedDrips: number;
  averageGasUsed: number;
  lastDripTimestamp: number;
  faucetBalance: string;
  uptime: number;
}

/**
 * Custom error types for better error handling
 */
export class FaucetError extends Error {
  constructor(
    message: string,
    public code: string,
    public statusCode: number = 500,
    public retryAfter?: number
  ) {
    super(message);
    this.name = 'FaucetError';
  }
}

export class RateLimitError extends FaucetError {
  constructor(retryAfter: number) {
    super(
      `Rate limit exceeded. Try again in ${retryAfter} seconds.`,
      'RATE_LIMIT_EXCEEDED',
      429,
      retryAfter
    );
    this.name = 'RateLimitError';
  }
}

export class InsufficientFundsError extends FaucetError {
  constructor(balance: string, required: string) {
    super(
      `Insufficient funds. Balance: ${balance}, Required: ${required}`,
      'INSUFFICIENT_FUNDS',
      503
    );
    this.name = 'InsufficientFundsError';
  }
}

export class NetworkError extends FaucetError {
  constructor(message: string) {
    super(message, 'NETWORK_ERROR', 503);
    this.name = 'NetworkError';
  }
}

export class ValidationError extends FaucetError {
  constructor(message: string) {
    super(message, 'VALIDATION_ERROR', 400);
    this.name = 'ValidationError';
  }
}
