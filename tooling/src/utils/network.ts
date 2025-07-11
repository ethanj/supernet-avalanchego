/**
 * Network Utility Functions
 * 
 * This module provides utilities for interacting with the SuperNet LocalNet.
 */

import { ethers } from 'ethers';
import { LOCALNET_CONFIG, NetworkHealth, NetworkError } from '../types/interfaces';

/**
 * Creates a provider for the LocalNet
 */
export function createLocalNetProvider(): ethers.JsonRpcProvider {
  return new ethers.JsonRpcProvider(LOCALNET_CONFIG.RPC_URL);
}

/**
 * Creates a WebSocket provider for the LocalNet
 */
export function createLocalNetWebSocketProvider(): ethers.WebSocketProvider {
  return new ethers.WebSocketProvider(LOCALNET_CONFIG.WS_URL);
}

/**
 * Creates a wallet connected to LocalNet
 */
export function createLocalNetWallet(privateKey: string): ethers.Wallet {
  const provider = createLocalNetProvider();
  return new ethers.Wallet(privateKey, provider);
}

/**
 * Checks the health of the LocalNet
 */
export async function checkNetworkHealth(
  rpcUrl: string = LOCALNET_CONFIG.RPC_URL
): Promise<NetworkHealth> {
  const provider = new ethers.JsonRpcProvider(rpcUrl);

  try {
    // Check basic connectivity
    const network = await provider.getNetwork();
    const latestBlock = await provider.getBlockNumber();
    
    // Check if we can get peer count (may not be available on all networks)
    let peerCount = 0;
    try {
      peerCount = await provider.send('net_peerCount', []);
      peerCount = parseInt(peerCount, 16);
    } catch {
      // Peer count not available, set to 0
    }

    // Check sync status
    let syncing = false;
    try {
      const syncStatus = await provider.send('eth_syncing', []);
      syncing = syncStatus !== false;
    } catch {
      // Sync status not available, assume not syncing
    }

    return {
      rpcConnected: true,
      latestBlock,
      chainId: Number(network.chainId),
      peerCount,
      syncing,
    };
  } catch (error) {
    throw new NetworkError(`Network health check failed: ${error}`);
  }
}

/**
 * Waits for the network to be ready
 */
export async function waitForNetwork(
  rpcUrl: string = LOCALNET_CONFIG.RPC_URL,
  maxRetries: number = 30,
  retryInterval: number = 2000
): Promise<void> {
  for (let i = 0; i < maxRetries; i++) {
    try {
      await checkNetworkHealth(rpcUrl);
      return; // Network is ready
    } catch (error) {
      if (i === maxRetries - 1) {
        throw new NetworkError(`Network not ready after ${maxRetries} attempts: ${error}`);
      }
      
      console.log(`Network not ready, retrying in ${retryInterval}ms... (${i + 1}/${maxRetries})`);
      await new Promise(resolve => setTimeout(resolve, retryInterval));
    }
  }
}

/**
 * Gets the balance of an address
 */
export async function getBalance(
  address: string,
  rpcUrl: string = LOCALNET_CONFIG.RPC_URL
): Promise<string> {
  const provider = new ethers.JsonRpcProvider(rpcUrl);
  
  try {
    const balance = await provider.getBalance(address);
    return ethers.formatEther(balance);
  } catch (error) {
    throw new NetworkError(`Failed to get balance: ${error}`);
  }
}

/**
 * Sends a transaction and waits for confirmation
 */
export async function sendTransaction(
  wallet: ethers.Wallet,
  to: string,
  value: string,
  data?: string
): Promise<ethers.TransactionReceipt> {
  try {
    const tx = await wallet.sendTransaction({
      to,
      value: ethers.parseEther(value),
      data,
    });
    
    const receipt = await tx.wait();
    if (!receipt) {
      throw new NetworkError('Transaction receipt is null');
    }
    
    return receipt;
  } catch (error) {
    throw new NetworkError(`Transaction failed: ${error}`);
  }
}

/**
 * Estimates gas for a transaction
 */
export async function estimateGas(
  provider: ethers.Provider,
  transaction: ethers.TransactionRequest
): Promise<bigint> {
  try {
    return await provider.estimateGas(transaction);
  } catch (error) {
    throw new NetworkError(`Gas estimation failed: ${error}`);
  }
}

/**
 * Gets the current gas price
 */
export async function getGasPrice(
  rpcUrl: string = LOCALNET_CONFIG.RPC_URL
): Promise<bigint> {
  const provider = new ethers.JsonRpcProvider(rpcUrl);
  
  try {
    const feeData = await provider.getFeeData();
    return feeData.gasPrice || BigInt(0);
  } catch (error) {
    throw new NetworkError(`Failed to get gas price: ${error}`);
  }
}

/**
 * Formats an address for display
 */
export function formatAddress(address: string, length: number = 8): string {
  if (address.length <= length + 2) {
    return address;
  }
  
  const start = address.slice(0, length / 2 + 2);
  const end = address.slice(-length / 2);
  return `${start}...${end}`;
}

/**
 * Validates an Ethereum address
 */
export function isValidAddress(address: string): boolean {
  try {
    return ethers.isAddress(address);
  } catch {
    return false;
  }
}

/**
 * Converts wei to ether with specified decimal places
 */
export function formatEther(wei: bigint | string, decimals: number = 4): string {
  const ether = ethers.formatEther(wei);
  const num = parseFloat(ether);
  return num.toFixed(decimals);
}

/**
 * Converts ether to wei
 */
export function parseEther(ether: string): bigint {
  return ethers.parseEther(ether);
}
