/**
 * KV Precompile Utility Functions
 * 
 * This module provides utilities for interacting with the SuperNet KV precompile.
 */

import { ethers } from 'ethers';
import kvAbi from '../../../build/kvstore.abi.json';
import {
  KV_PRECOMPILE_ADDRESS,
  KVPrecompileInterface,
  KVPrecompileError,
  KV_GAS_COSTS,
  KV_LIMITS,
} from '../types/interfaces';

export class KVPrecompile implements KVPrecompileInterface {
  private contract: ethers.Contract;
  private provider: ethers.Provider;
  private signer?: ethers.Signer;

  constructor(provider: ethers.Provider, signer?: ethers.Signer) {
    this.provider = provider;
    this.signer = signer;
    this.contract = new ethers.Contract(
      KV_PRECOMPILE_ADDRESS,
      kvAbi,
      signer || provider
    );
  }

  /**
   * Validates a key format (must be 32 bytes)
   */
  private validateKey(key: string): string {
    if (!key.startsWith('0x')) {
      key = '0x' + key;
    }
    
    if (key.length !== 66) { // 0x + 64 hex chars = 32 bytes
      throw new KVPrecompileError(`Key must be 32 bytes, got ${(key.length - 2) / 2} bytes`);
    }
    
    return key;
  }

  /**
   * Validates value size
   */
  private validateValue(value: string): void {
    const valueBytes = ethers.getBytes(value);
    if (valueBytes.length > KV_LIMITS.MAX_VALUE_SIZE) {
      throw new KVPrecompileError(
        `Value exceeds maximum size of ${KV_LIMITS.MAX_VALUE_SIZE} bytes`
      );
    }
  }

  /**
   * Estimates gas for a transaction
   */
  private async estimateGas(method: string, args: unknown[]): Promise<bigint> {
    try {
      return await this.contract[method].estimateGas(...args);
    } catch (error) {
      throw new KVPrecompileError(`Gas estimation failed: ${error}`);
    }
  }

  async set(key: string, value: string): Promise<boolean> {
    if (!this.signer) {
      throw new KVPrecompileError('Signer required for write operations');
    }

    const validatedKey = this.validateKey(key);
    this.validateValue(value);

    try {
      const gasEstimate = await this.estimateGas('set', [validatedKey, value]);
      const tx = await this.contract.set(validatedKey, value, {
        gasLimit: gasEstimate + BigInt(10000), // Add buffer
      });
      
      const receipt = await tx.wait();
      return receipt.status === 1;
    } catch (error) {
      throw new KVPrecompileError(`Set operation failed: ${error}`);
    }
  }

  async get(key: string): Promise<string> {
    const validatedKey = this.validateKey(key);

    try {
      const result = await this.contract.get(validatedKey);
      return result;
    } catch (error) {
      throw new KVPrecompileError(`Get operation failed: ${error}`);
    }
  }

  async exists(key: string): Promise<boolean> {
    const validatedKey = this.validateKey(key);

    try {
      const result = await this.contract.exists(validatedKey);
      return result;
    } catch (error) {
      throw new KVPrecompileError(`Exists operation failed: ${error}`);
    }
  }

  async delete(key: string): Promise<boolean> {
    if (!this.signer) {
      throw new KVPrecompileError('Signer required for write operations');
    }

    const validatedKey = this.validateKey(key);

    try {
      const gasEstimate = await this.estimateGas('delete', [validatedKey]);
      const tx = await this.contract.delete(validatedKey, {
        gasLimit: gasEstimate + BigInt(5000), // Add buffer
      });
      
      const receipt = await tx.wait();
      return receipt.status === 1;
    } catch (error) {
      throw new KVPrecompileError(`Delete operation failed: ${error}`);
    }
  }

  async keys(): Promise<string[]> {
    try {
      const result = await this.contract.keys();
      return result;
    } catch (error) {
      throw new KVPrecompileError(`Keys operation failed: ${error}`);
    }
  }

  /**
   * Listen for KeySet events
   */
  onKeySet(callback: (key: string, valueHash: string, sender: string) => void): void {
    this.contract.on('KeySet', callback);
  }

  /**
   * Listen for KeyDeleted events
   */
  onKeyDeleted(callback: (key: string, sender: string) => void): void {
    this.contract.on('KeyDeleted', callback);
  }

  /**
   * Stop listening for events
   */
  removeAllListeners(): void {
    this.contract.removeAllListeners();
  }

  /**
   * Get contract instance for advanced usage
   */
  getContract(): ethers.Contract {
    return this.contract;
  }
}

/**
 * Utility function to create a KV precompile instance
 */
export function createKVPrecompile(
  rpcUrl: string,
  privateKey?: string
): KVPrecompile {
  const provider = new ethers.JsonRpcProvider(rpcUrl);
  const signer = privateKey ? new ethers.Wallet(privateKey, provider) : undefined;
  
  return new KVPrecompile(provider, signer);
}

/**
 * Utility function to generate a random 32-byte key
 */
export function generateRandomKey(): string {
  return ethers.hexlify(ethers.randomBytes(32));
}

/**
 * Utility function to hash a string into a 32-byte key
 */
export function hashToKey(input: string): string {
  return ethers.keccak256(ethers.toUtf8Bytes(input));
}
