/**
 * SuperNet T-1 Core Chain Interfaces
 * 
 * This file contains TypeScript interfaces for interacting with the SuperNet core chain,
 * including the KV precompile and LocalNet configuration.
 */

// KV Precompile Configuration
export const KV_PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000001';

// LocalNet RPC Configuration (from T-1 documentation)
export const LOCALNET_CONFIG = {
  RPC_URL: 'http://localhost:9650/ext/bc/C/rpc',
  WS_URL: 'ws://localhost:9650/ext/bc/C/ws',
  CHAIN_ID: 99999,
  NETWORK_NAME: 'SuperNet LocalNet',
  CURRENCY_SYMBOL: 'SUPER',
  CURRENCY_DECIMALS: 18,
  BLOCK_EXPLORER_URL: 'http://localhost:4000',
} as const;

// KV Precompile Interface
export interface KVPrecompileInterface {
  /**
   * Stores a value associated with a key
   * @param key - 32-byte key
   * @param value - Value bytes (max 32KB)
   * @returns Promise resolving to true on success
   */
  set(key: string, value: string): Promise<boolean>;

  /**
   * Retrieves a value by key
   * @param key - 32-byte key
   * @returns Promise resolving to value bytes or empty if key doesn't exist
   */
  get(key: string): Promise<string>;

  /**
   * Checks if a key exists in storage
   * @param key - 32-byte key
   * @returns Promise resolving to true if key exists
   */
  exists(key: string): Promise<boolean>;

  /**
   * Removes a key-value pair from storage
   * @param key - 32-byte key
   * @returns Promise resolving to true if key was deleted
   */
  delete(key: string): Promise<boolean>;

  /**
   * Returns all keys in storage (paginated)
   * @returns Promise resolving to array of keys (max 100 per call)
   */
  keys(): Promise<string[]>;
}

// Event interfaces for KV Precompile
export interface KeySetEvent {
  key: string;
  valueHash: string;
  sender: string;
}

export interface KeyDeletedEvent {
  key: string;
  sender: string;
}

// Gas cost constants (from specification)
export const KV_GAS_COSTS = {
  BASE: 2100,
  PER_BYTE: 68,
  SET_BASE: 20000,
  GET_BASE: 800,
  EXISTS: 400,
  DELETE: 5000,
  KEYS_BASE: 2000,
  KEYS_PER_KEY: 400,
} as const;

// Storage limits (from specification)
export const KV_LIMITS = {
  MAX_VALUE_SIZE: 32 * 1024, // 32KB
  MAX_ACCOUNT_STORAGE: 1024 * 1024, // 1MB
  MAX_KEYS_PER_CALL: 100,
} as const;

// Faucet configuration
export interface FaucetConfig {
  rpcUrl: string;
  chainId: number;
  privateKey: string;
  dripAmount: string; // in wei
  rateLimitRequests: number;
  rateLimitWindow: number; // in milliseconds
  redisUrl?: string;
}

// Explorer configuration
export interface ExplorerConfig {
  rpcUrl: string;
  wsUrl: string;
  chainId: number;
  networkName: string;
  currencySymbol: string;
  blockExplorerUrl: string;
  databaseUrl: string;
  redisUrl: string;
}

// Network health check interface
export interface NetworkHealth {
  rpcConnected: boolean;
  latestBlock: number;
  chainId: number;
  peerCount: number;
  syncing: boolean;
}

// Transaction receipt interface
export interface TransactionReceipt {
  transactionHash: string;
  blockNumber: number;
  blockHash: string;
  gasUsed: string;
  status: number;
  from: string;
  to: string;
  logs: Array<{
    address: string;
    topics: string[];
    data: string;
  }>;
}

// Error types
export class KVPrecompileError extends Error {
  constructor(message: string, public readonly code?: string) {
    super(message);
    this.name = 'KVPrecompileError';
  }
}

export class NetworkError extends Error {
  constructor(message: string, public readonly code?: string) {
    super(message);
    this.name = 'NetworkError';
  }
}
