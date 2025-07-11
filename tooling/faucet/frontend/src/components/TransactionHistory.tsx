/**
 * @fileoverview Transaction history component
 */

import React from 'react';
import { ethers } from 'ethers';
import { ExternalLink, Clock } from 'lucide-react';
import type { Transaction } from '../types';

interface TransactionHistoryProps {
  transactions: Transaction[];
}

export function TransactionHistory({ transactions }: TransactionHistoryProps) {
  /**
   * Truncate transaction hash for display
   */
  const truncateHash = (hash: string): string => {
    return `${hash.slice(0, 10)}...${hash.slice(-8)}`;
  };

  /**
   * Truncate address for display
   */
  const truncateAddress = (address: string): string => {
    return `${address.slice(0, 6)}...${address.slice(-4)}`;
  };

  /**
   * Format timestamp to readable time
   */
  const formatTime = (timestamp: number): string => {
    return new Date(timestamp * 1000).toLocaleTimeString();
  };

  /**
   * Get block explorer URL for transaction
   */
  const getExplorerUrl = (txHash: string): string => {
    return `http://localhost:4000/tx/${txHash}`;
  };

  if (transactions.length === 0) {
    return (
      <div style={{
        textAlign: 'center',
        padding: '2rem',
        color: '#6b7280',
        fontSize: '0.875rem'
      }}>
        <Clock size={24} style={{ marginBottom: '0.5rem', opacity: 0.5 }} />
        <p>No recent transactions</p>
      </div>
    );
  }

  return (
    <div className="transaction-list">
      {transactions.map((tx, index) => (
        <div key={`${tx.txHash}-${index}`} className="transaction-item">
          <div className="transaction-info">
            <a
              href={getExplorerUrl(tx.txHash)}
              target="_blank"
              rel="noopener noreferrer"
              className="transaction-hash"
              title={tx.txHash}
            >
              {truncateHash(tx.txHash)}
              <ExternalLink size={12} style={{ marginLeft: '0.25rem', display: 'inline' }} />
            </a>
            <div style={{ display: 'flex', gap: '1rem', fontSize: '0.75rem', color: '#6b7280' }}>
              <span>To: {truncateAddress(tx.recipient)}</span>
              <span className="transaction-time">{formatTime(tx.timestamp)}</span>
            </div>
          </div>
          <div className="transaction-amount">
            +{ethers.formatEther(tx.amount)} AVAX
          </div>
        </div>
      ))}
    </div>
  );
}
