/**
 * @fileoverview Test setup and utilities for SuperNet Faucet tests
 *
 * This module provides common test utilities, mocks, and setup functions
 * used across all test files.
 */

import { vi } from 'vitest';
import nock from 'nock';
import { FaucetConfig } from '../types/index.js';

/**
 * Default test configuration
 */
export const testConfig: FaucetConfig = {
  port: 3001,
  rpcUrl: 'http://localhost:9650/ext/bc/C/rpc',
  chainId: 99999,
  privateKey: '56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027',
  dripAmount: '1000000000000000000', // 1 AVAX
  gasLimit: 21000,
  maxPriorityFeePerGas: '25000000000', // 25 nAVAX
  rateLimit: {
    max: 1,
    windowMs: 3600000, // 1 hour
    skipSuccessfulRequests: false,
  },
  redis: {
    host: 'localhost',
    port: 6379,
    db: 1, // Use different DB for tests
  },
  cors: {
    origin: '*',
    methods: ['GET', 'POST', 'OPTIONS'],
    credentials: false,
  },
};

/**
 * Mock Redis client for testing
 */
export class MockRedisClient {
  private store: Map<string, { value: string; ttl?: number; expireAt?: number }> = new Map();

  async incr(key: string): Promise<number> {
    const current = this.store.get(key);
    const newValue = current ? parseInt(current.value) + 1 : 1;
    this.store.set(key, { value: newValue.toString(), ttl: current?.ttl, expireAt: current?.expireAt });
    return newValue;
  }

  async decr(key: string): Promise<number> {
    const current = this.store.get(key);
    const newValue = current ? Math.max(0, parseInt(current.value) - 1) : 0;
    this.store.set(key, { value: newValue.toString(), ttl: current?.ttl, expireAt: current?.expireAt });
    return newValue;
  }

  async get(key: string): Promise<string | null> {
    const item = this.store.get(key);
    if (!item) return null;

    // Check if expired
    if (item.expireAt && Date.now() > item.expireAt) {
      this.store.delete(key);
      return null;
    }

    return item.value;
  }

  async del(key: string): Promise<number> {
    const existed = this.store.has(key);
    this.store.delete(key);
    return existed ? 1 : 0;
  }

  async expire(key: string, seconds: number): Promise<boolean> {
    const item = this.store.get(key);
    if (!item) return false;

    item.ttl = seconds;
    item.expireAt = Date.now() + (seconds * 1000);
    return true;
  }

  async ttl(key: string): Promise<number> {
    const item = this.store.get(key);
    if (!item || !item.expireAt) return -1;

    const remaining = Math.ceil((item.expireAt - Date.now()) / 1000);
    return remaining > 0 ? remaining : -2;
  }

  async ping(): Promise<string> {
    return 'PONG';
  }

  async connect(): Promise<void> {
    // Mock connection
  }

  async disconnect(): Promise<void> {
    // Mock disconnection
  }

  // Test utility methods
  clear(): void {
    this.store.clear();
  }

  size(): number {
    return this.store.size;
  }
}

/**
 * Mock RPC responses for testing
 */
export const mockRpcResponses = {
  chainId: {
    jsonrpc: '2.0',
    id: 1,
    result: '0x1869f', // 99999 in hex
  },

  balance: (balance: string = '0x56bc75e2d630eb20000') => ({
    jsonrpc: '2.0',
    id: 1,
    result: balance, // 100 AVAX in wei
  }),

  gasPrice: {
    jsonrpc: '2.0',
    id: 1,
    result: '0x5d21dba00', // 25 nAVAX
  },

  feeData: {
    jsonrpc: '2.0',
    id: 1,
    result: {
      maxFeePerGas: '0xba43b7400', // 50 nAVAX
      maxPriorityFeePerGas: '0x5d21dba00', // 25 nAVAX
      gasPrice: '0x5d21dba00', // 25 nAVAX
    },
  },

  blockNumber: {
    jsonrpc: '2.0',
    id: 1,
    result: '0x1234', // Block 4660
  },

  estimateGas: {
    jsonrpc: '2.0',
    id: 1,
    result: '0x5208', // 21000
  },

  sendTransaction: (txHash: string = '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef') => ({
    jsonrpc: '2.0',
    id: 1,
    result: txHash,
  }),

  transactionReceipt: (txHash: string = '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef') => ({
    jsonrpc: '2.0',
    id: 1,
    result: {
      transactionHash: txHash,
      blockNumber: '0x1234',
      blockHash: '0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890',
      gasUsed: '0x5208', // 21000
      status: '0x1', // Success
      from: '0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC',
      to: '0x742d35Cc6634C0532925a3b8D4C9db96C4b5Da5e',
      logs: [],
    },
  }),

  error: (code: number = -32000, message: string = 'Test error') => ({
    jsonrpc: '2.0',
    id: 1,
    error: {
      code,
      message,
    },
  }),
};

/**
 * Setup nock mocks for RPC calls
 * @param rpcUrl RPC URL to mock
 * @returns nock scope
 */
export function setupRpcMocks(rpcUrl: string = testConfig.rpcUrl) {
  const url = new URL(rpcUrl);
  const scope = nock(`${url.protocol}//${url.host}`);

  return {
    scope,

    // Mock successful RPC calls
    mockSuccess: () => {
      scope
        .post(url.pathname)
        .reply(200, function(uri, requestBody: any) {
          const { method } = requestBody;

          switch (method) {
            case 'eth_chainId':
              return mockRpcResponses.chainId;
            case 'eth_getBalance':
              return mockRpcResponses.balance();
            case 'eth_gasPrice':
              return mockRpcResponses.gasPrice;
            case 'eth_feeHistory':
            case 'eth_maxPriorityFeePerGas':
              return mockRpcResponses.feeData;
            case 'eth_blockNumber':
              return mockRpcResponses.blockNumber;
            case 'eth_estimateGas':
              return mockRpcResponses.estimateGas;
            case 'eth_sendTransaction':
            case 'eth_sendRawTransaction':
              return mockRpcResponses.sendTransaction();
            case 'eth_getTransactionReceipt':
              return mockRpcResponses.transactionReceipt();
            default:
              return mockRpcResponses.error(-32601, `Method ${method} not found`);
          }
        })
        .persist();
    },

    // Mock RPC errors
    mockError: (code: number = -32000, message: string = 'Test error') => {
      scope
        .post(url.pathname)
        .reply(200, mockRpcResponses.error(code, message))
        .persist();
    },

    // Mock network errors
    mockNetworkError: () => {
      scope
        .post(url.pathname)
        .replyWithError('Network error')
        .persist();
    },

    // Mock insufficient funds
    mockInsufficientFunds: () => {
      scope
        .post(url.pathname)
        .reply(200, function(uri, requestBody: any) {
          const { method } = requestBody;

          if (method === 'eth_getBalance') {
            return mockRpcResponses.balance('0x0'); // 0 balance
          }

          if (method === 'eth_sendTransaction' || method === 'eth_sendRawTransaction') {
            return mockRpcResponses.error(-32000, 'insufficient funds for gas * price + value');
          }

          // Default responses for other methods
          return mockRpcResponses.chainId;
        })
        .persist();
    },
  };
}

/**
 * Clean up all nock mocks
 */
export function cleanupMocks(): void {
  nock.cleanAll();
  vi.clearAllMocks();
}

/**
 * Wait for a specified amount of time
 * @param ms Milliseconds to wait
 */
export function sleep(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}

/**
 * Generate a random Ethereum address for testing
 * @returns Random Ethereum address
 */
export function randomAddress(): string {
  const chars = '0123456789abcdef';
  let address = '0x';
  for (let i = 0; i < 40; i++) {
    address += chars[Math.floor(Math.random() * chars.length)];
  }
  return address;
}

/**
 * Generate a random transaction hash for testing
 * @returns Random transaction hash
 */
export function randomTxHash(): string {
  const chars = '0123456789abcdef';
  let hash = '0x';
  for (let i = 0; i < 64; i++) {
    hash += chars[Math.floor(Math.random() * chars.length)];
  }
  return hash;
}

/**
 * Create a test environment with mocked dependencies
 */
export function createTestEnvironment() {
  const mockRedis = new MockRedisClient();
  const rpcMocks = setupRpcMocks();

  return {
    mockRedis,
    rpcMocks,
    cleanup: () => {
      mockRedis.clear();
      cleanupMocks();
    },
  };
}
