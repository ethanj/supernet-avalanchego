/**
 * @fileoverview Type definitions for SuperNet Faucet Frontend
 */

export interface FaucetStatus {
  timestamp: number;
  network: {
    chainId: number;
    blockNumber: number;
    gasPrice: string;
    faucetBalance: string;
    faucetAddress: string;
  };
  faucet: {
    balance: string;
  };
  metrics: {
    totalDrips: number;
    totalAmount: string;
    successfulDrips: number;
    failedDrips: number;
    averageGasUsed: number;
    lastDripTimestamp: number;
    faucetBalance: string;
    uptime: number;
  };
}

export interface Transaction {
  success: boolean;
  txHash: string;
  amount: string;
  recipient: string;
  timestamp: number;
}

export interface DripRequest {
  address: string;
}

export interface DripResponse {
  success: boolean;
  txHash: string;
  amount: string;
  recipient: string;
  timestamp: number;
}

export interface ApiError {
  success: false;
  error: string;
  code: string;
  retryAfter?: number;
}

declare global {
  interface Window {
    ethereum?: {
      request: (args: { method: string; params?: any[] }) => Promise<any>;
      isMetaMask?: boolean;
    };
  }
}
