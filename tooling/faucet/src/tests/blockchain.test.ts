/**
 * @fileoverview Unit tests for blockchain service
 *
 * Tests the EthersBlockchainService implementation including
 * transaction sending, balance checking, and error handling.
 */

import { describe, it, expect, beforeEach, afterEach } from 'vitest';
import { EthersBlockchainService } from '../services/blockchain.js';
import { InsufficientFundsError, NetworkError } from '../types/index.js';
import {
  testConfig,
  setupRpcMocks,
  cleanupMocks,
  randomAddress,
  randomTxHash
} from './setup.js';

describe('EthersBlockchainService', () => {
  let blockchainService: EthersBlockchainService;
  let rpcMocks: ReturnType<typeof setupRpcMocks>;

  beforeEach(() => {
    rpcMocks = setupRpcMocks();
    blockchainService = new EthersBlockchainService(testConfig);
  });

  afterEach(() => {
    cleanupMocks();
  });

  describe('constructor', () => {
    it('should initialize with valid configuration', () => {
      expect(blockchainService).toBeDefined();
    });

    it('should create wallet with correct address', () => {
      // The test private key should generate a known address
      const expectedAddress = '0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC';
      expect((blockchainService as any).wallet.address).toBe(expectedAddress);
    });
  });

  describe('sendDrip', () => {
    it('should send drip successfully', async () => {
      const recipientAddress = randomAddress();
      const txHash = randomTxHash();

      rpcMocks.mockSuccess();

      const result = await blockchainService.sendDrip(recipientAddress);

      expect(result.success).toBe(true);
      expect(result.recipient).toBe(recipientAddress);
      expect(result.amount).toBe(testConfig.dripAmount);
      expect(result.txHash).toBeDefined();
      expect(result.timestamp).toBeGreaterThan(0);
    });

    it('should reject invalid addresses', async () => {
      const invalidAddress = 'invalid-address';

      await expect(blockchainService.sendDrip(invalidAddress))
        .rejects
        .toThrow('Invalid recipient address');
    });

    it('should handle insufficient funds', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockInsufficientFunds();

      await expect(blockchainService.sendDrip(recipientAddress))
        .rejects
        .toThrow(InsufficientFundsError);
    });

    it('should handle network errors', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockNetworkError();

      await expect(blockchainService.sendDrip(recipientAddress))
        .rejects
        .toThrow(NetworkError);
    });

    it('should handle RPC errors', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockError(-32000, 'Transaction failed');

      await expect(blockchainService.sendDrip(recipientAddress))
        .rejects
        .toThrow(NetworkError);
    });

    it('should validate sufficient balance before sending', async () => {
      const recipientAddress = randomAddress();

      // Mock very low balance
      rpcMocks.scope
        .post('/ext/bc/C/rpc')
        .reply(200, function(uri, requestBody: any) {
          const { method } = requestBody;

          if (method === 'eth_getBalance') {
            return {
              jsonrpc: '2.0',
              id: 1,
              result: '0x1', // Very low balance (1 wei)
            };
          }

          return {
            jsonrpc: '2.0',
            id: 1,
            result: '0x0',
          };
        })
        .persist();

      await expect(blockchainService.sendDrip(recipientAddress))
        .rejects
        .toThrow(InsufficientFundsError);
    });
  });

  describe('getBalance', () => {
    it('should return balance in AVAX', async () => {
      rpcMocks.mockSuccess();

      const balance = await blockchainService.getBalance();

      expect(balance).toBe('100.0'); // 100 AVAX from mock
    });

    it('should handle RPC errors', async () => {
      rpcMocks.mockError(-32000, 'Failed to get balance');

      await expect(blockchainService.getBalance())
        .rejects
        .toThrow(NetworkError);
    });

    it('should handle network errors', async () => {
      rpcMocks.mockNetworkError();

      await expect(blockchainService.getBalance())
        .rejects
        .toThrow(NetworkError);
    });
  });

  describe('getGasPrice', () => {
    it('should return gas price in gwei', async () => {
      rpcMocks.mockSuccess();

      const gasPrice = await blockchainService.getGasPrice();

      expect(gasPrice).toBe('25.0'); // 25 gwei from mock
    });

    it('should handle RPC errors', async () => {
      rpcMocks.mockError(-32000, 'Failed to get gas price');

      await expect(blockchainService.getGasPrice())
        .rejects
        .toThrow(NetworkError);
    });
  });

  describe('isHealthy', () => {
    it('should return true when RPC is accessible', async () => {
      rpcMocks.mockSuccess();

      const isHealthy = await blockchainService.isHealthy();

      expect(isHealthy).toBe(true);
    });

    it('should return false when RPC is not accessible', async () => {
      rpcMocks.mockNetworkError();

      const isHealthy = await blockchainService.isHealthy();

      expect(isHealthy).toBe(false);
    });

    it('should return false when RPC returns errors', async () => {
      rpcMocks.mockError(-32000, 'RPC error');

      const isHealthy = await blockchainService.isHealthy();

      expect(isHealthy).toBe(false);
    });
  });

  describe('getNetworkInfo', () => {
    it('should return network information', async () => {
      rpcMocks.mockSuccess();

      const networkInfo = await (blockchainService as any).getNetworkInfo();

      expect(networkInfo).toMatchObject({
        chainId: testConfig.chainId,
        blockNumber: expect.any(Number),
        gasPrice: expect.any(String),
        faucetBalance: expect.any(String),
        faucetAddress: expect.any(String),
      });
    });

    it('should handle RPC errors', async () => {
      rpcMocks.mockError(-32000, 'Network error');

      await expect((blockchainService as any).getNetworkInfo())
        .rejects
        .toThrow(NetworkError);
    });
  });

  describe('estimateGas', () => {
    it('should return estimated gas', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockSuccess();

      const gasEstimate = await (blockchainService as any).estimateGas(recipientAddress);

      expect(gasEstimate).toBe(21000); // From mock
    });

    it('should return configured gas limit on error', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockError(-32000, 'Gas estimation failed');

      const gasEstimate = await (blockchainService as any).estimateGas(recipientAddress);

      expect(gasEstimate).toBe(testConfig.gasLimit);
    });

    it('should reject invalid addresses', async () => {
      const invalidAddress = 'invalid-address';

      const gasEstimate = await (blockchainService as any).estimateGas(invalidAddress);

      expect(gasEstimate).toBe(testConfig.gasLimit); // Fallback to configured limit
    });
  });

  describe('getTransactionReceipt', () => {
    it('should return transaction receipt', async () => {
      const txHash = randomTxHash();

      rpcMocks.mockSuccess();

      const receipt = await (blockchainService as any).getTransactionReceipt(txHash);

      expect(receipt).toBeDefined();
      expect(receipt.transactionHash).toBeDefined();
    });

    it('should return null on error', async () => {
      const txHash = randomTxHash();

      rpcMocks.mockError(-32000, 'Transaction not found');

      const receipt = await (blockchainService as any).getTransactionReceipt(txHash);

      expect(receipt).toBeNull();
    });
  });

  describe('hasRecentDrip', () => {
    it('should check for recent drips', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockSuccess();

      const hasRecent = await (blockchainService as any).hasRecentDrip(recipientAddress);

      expect(typeof hasRecent).toBe('boolean');
    });

    it('should handle RPC errors gracefully', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockError(-32000, 'Failed to get logs');

      const hasRecent = await (blockchainService as any).hasRecentDrip(recipientAddress);

      expect(hasRecent).toBe(false);
    });
  });

  describe('integration scenarios', () => {
    it('should handle complete drip workflow', async () => {
      const recipientAddress = randomAddress();

      rpcMocks.mockSuccess();

      // Check initial health
      const isHealthy = await blockchainService.isHealthy();
      expect(isHealthy).toBe(true);

      // Check balance
      const balance = await blockchainService.getBalance();
      expect(parseFloat(balance)).toBeGreaterThan(0);

      // Send drip
      const result = await blockchainService.sendDrip(recipientAddress);
      expect(result.success).toBe(true);
      expect(result.recipient).toBe(recipientAddress);
    });

    it('should handle multiple consecutive drips', async () => {
      const addresses = [randomAddress(), randomAddress(), randomAddress()];

      rpcMocks.mockSuccess();

      const results = await Promise.all(
        addresses.map(addr => blockchainService.sendDrip(addr))
      );

      results.forEach((result, index) => {
        expect(result.success).toBe(true);
        expect(result.recipient).toBe(addresses[index]);
      });
    });
  });
});
