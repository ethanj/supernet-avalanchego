/**
 * @fileoverview Blockchain service for SuperNet Faucet
 *
 * This service handles all blockchain interactions including sending drip transactions,
 * checking balances, and monitoring network health using ethers.js.
 */

import { ethers } from 'ethers';
import {
  BlockchainService,
  DripResponse,
  FaucetConfig,
  InsufficientFundsError,
  NetworkError
} from '../types/index.js';

/**
 * Implementation of BlockchainService using ethers.js
 */
export class EthersBlockchainService implements BlockchainService {
  private provider: ethers.JsonRpcProvider;
  private wallet: ethers.Wallet;
  private config: FaucetConfig;

  constructor(config: FaucetConfig) {
    this.config = config;

    // Initialize provider with custom configuration
    this.provider = new ethers.JsonRpcProvider(config.rpcUrl, {
      chainId: config.chainId,
      name: 'supernet-localnet',
    });

    // Initialize wallet with private key
    this.wallet = new ethers.Wallet(config.privateKey, this.provider);

    console.log(`🔗 Blockchain service initialized for chain ${config.chainId}`);
    console.log(`   Faucet address: ${this.wallet.address}`);
  }

  /**
   * Send a drip transaction to the specified address
   * @param address Recipient address
   * @returns Transaction details
   */
  async sendDrip(address: string): Promise<DripResponse> {
    try {
      // Validate address format
      if (!ethers.isAddress(address)) {
        throw new Error('Invalid recipient address');
      }

      // Check faucet balance before sending
      const balance = await this.wallet.provider!.getBalance(this.wallet.address);
      const dripAmount = BigInt(this.config.dripAmount);
      const estimatedGasCost = BigInt(this.config.gasLimit) * BigInt(this.config.maxPriorityFeePerGas);
      const totalRequired = dripAmount + estimatedGasCost;

      if (balance < totalRequired) {
        throw new InsufficientFundsError(
          ethers.formatEther(balance),
          ethers.formatEther(totalRequired)
        );
      }

      // Get current network fee data
      const feeData = await this.provider.getFeeData();

      // Prepare transaction
      const transaction = {
        to: address,
        value: dripAmount,
        gasLimit: this.config.gasLimit,
        maxPriorityFeePerGas: BigInt(this.config.maxPriorityFeePerGas),
        maxFeePerGas: feeData.maxFeePerGas || BigInt(this.config.maxPriorityFeePerGas) * 2n,
        type: 2, // EIP-1559 transaction
      };

      console.log(`💧 Sending drip to ${address}:`);
      console.log(`   Amount: ${ethers.formatEther(dripAmount)} AVAX`);
      console.log(`   Gas Limit: ${transaction.gasLimit}`);
      console.log(`   Max Priority Fee: ${ethers.formatUnits(transaction.maxPriorityFeePerGas, 'gwei')} gwei`);

      // Send transaction
      const txResponse = await this.wallet.sendTransaction(transaction);

      console.log(`   Transaction sent: ${txResponse.hash}`);
      console.log(`   Waiting for confirmation...`);

      // Wait for transaction to be mined
      const receipt = await txResponse.wait();

      if (!receipt) {
        throw new NetworkError('Transaction receipt not available');
      }

      if (receipt.status !== 1) {
        throw new NetworkError(`Transaction failed with status ${receipt.status}`);
      }

      console.log(`✅ Drip confirmed in block ${receipt.blockNumber}`);
      console.log(`   Gas used: ${receipt.gasUsed}`);

      return {
        success: true,
        txHash: receipt.hash,
        amount: this.config.dripAmount,
        recipient: address,
        timestamp: Math.floor(Date.now() / 1000),
      };

    } catch (error) {
      console.error('❌ Drip transaction failed:', error);

      if (error instanceof InsufficientFundsError) {
        throw error;
      }

      if (error instanceof Error) {
        // Handle specific ethers errors
        if (error.message.includes('insufficient funds')) {
          const balance = await this.getBalance();
          throw new InsufficientFundsError(balance, ethers.formatEther(this.config.dripAmount));
        }

        if (error.message.includes('network') || error.message.includes('timeout')) {
          throw new NetworkError(`Network error: ${error.message}`);
        }

        throw new NetworkError(`Transaction failed: ${error.message}`);
      }

      throw new NetworkError('Unknown error occurred during transaction');
    }
  }

  /**
   * Get the current balance of the faucet wallet
   * @returns Balance in AVAX as string
   */
  async getBalance(): Promise<string> {
    try {
      const balance = await this.provider.getBalance(this.wallet.address);
      return ethers.formatEther(balance);
    } catch (error) {
      console.error('Failed to get balance:', error);
      throw new NetworkError('Failed to retrieve wallet balance');
    }
  }

  /**
   * Get the current gas price from the network
   * @returns Gas price in gwei as string
   */
  async getGasPrice(): Promise<string> {
    try {
      const feeData = await this.provider.getFeeData();
      const gasPrice = feeData.gasPrice || BigInt(this.config.maxPriorityFeePerGas);
      return ethers.formatUnits(gasPrice, 'gwei');
    } catch (error) {
      console.error('Failed to get gas price:', error);
      throw new NetworkError('Failed to retrieve gas price');
    }
  }

  /**
   * Check if the service is healthy (can connect to RPC)
   * @returns True if healthy, false otherwise
   */
  async isHealthy(): Promise<boolean> {
    try {
      // Try to get the latest block number
      const blockNumber = await this.provider.getBlockNumber();

      // Check if we can get our wallet balance
      await this.provider.getBalance(this.wallet.address);

      console.log(`🏥 Health check passed - Latest block: ${blockNumber}`);
      return true;
    } catch (error) {
      console.error('❌ Health check failed:', error);
      return false;
    }
  }

  /**
   * Get detailed network information for monitoring
   * @returns Network information object
   */
  async getNetworkInfo(): Promise<{
    chainId: number;
    blockNumber: number;
    gasPrice: string;
    faucetBalance: string;
    faucetAddress: string;
  }> {
    try {
      const [chainId, blockNumber, feeData, balance] = await Promise.all([
        this.provider.getNetwork().then(network => Number(network.chainId)),
        this.provider.getBlockNumber(),
        this.provider.getFeeData(),
        this.provider.getBalance(this.wallet.address),
      ]);

      const gasPrice = feeData.gasPrice || BigInt(this.config.maxPriorityFeePerGas);

      return {
        chainId,
        blockNumber,
        gasPrice: ethers.formatUnits(gasPrice, 'gwei'),
        faucetBalance: ethers.formatEther(balance),
        faucetAddress: this.wallet.address,
      };
    } catch (error) {
      console.error('Failed to get network info:', error);
      throw new NetworkError('Failed to retrieve network information');
    }
  }

  /**
   * Estimate gas for a drip transaction
   * @param address Recipient address
   * @returns Estimated gas limit
   */
  async estimateGas(address: string): Promise<number> {
    try {
      if (!ethers.isAddress(address)) {
        throw new Error('Invalid recipient address');
      }

      const gasEstimate = await this.provider.estimateGas({
        to: address,
        value: BigInt(this.config.dripAmount),
        from: this.wallet.address,
      });

      return Number(gasEstimate);
    } catch (error) {
      console.error('Failed to estimate gas:', error);
      // Return configured gas limit as fallback
      return this.config.gasLimit;
    }
  }

  /**
   * Get transaction receipt by hash
   * @param txHash Transaction hash
   * @returns Transaction receipt or null if not found
   */
  async getTransactionReceipt(txHash: string): Promise<ethers.TransactionReceipt | null> {
    try {
      return await this.provider.getTransactionReceipt(txHash);
    } catch (error) {
      console.error('Failed to get transaction receipt:', error);
      return null;
    }
  }

  /**
   * Check if an address has received a recent drip
   * @param address Address to check
   * @param blockRange Number of blocks to check back
   * @returns True if address received a drip recently
   */
  async hasRecentDrip(address: string, blockRange: number = 100): Promise<boolean> {
    try {
      const currentBlock = await this.provider.getBlockNumber();
      const fromBlock = Math.max(0, currentBlock - blockRange);

      // Get transaction history for the faucet address
      // Note: This is a simplified check - in production you might want to use event logs
      const history = await this.provider.getLogs({
        fromBlock,
        toBlock: 'latest',
        address: this.wallet.address,
      });

      // This is a basic implementation - you might want to enhance this
      // to actually parse transaction data and check recipients
      return history.length > 0;
    } catch (error) {
      console.error('Failed to check recent drips:', error);
      return false;
    }
  }
}
