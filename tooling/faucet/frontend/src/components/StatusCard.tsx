/**
 * @fileoverview Status card component showing faucet metrics
 */

import React from 'react';
import { ethers } from 'ethers';
import { Activity, Droplets, Clock, TrendingUp } from 'lucide-react';
import type { FaucetStatus } from '../types';

interface StatusCardProps {
  status: FaucetStatus;
}

export function StatusCard({ status }: StatusCardProps) {
  const { metrics, faucet } = status;

  /**
   * Format uptime duration
   */
  const formatUptime = (ms: number): string => {
    const seconds = Math.floor(ms / 1000);
    const minutes = Math.floor(seconds / 60);
    const hours = Math.floor(minutes / 60);
    const days = Math.floor(hours / 24);

    if (days > 0) return `${days}d ${hours % 24}h`;
    if (hours > 0) return `${hours}h ${minutes % 60}m`;
    if (minutes > 0) return `${minutes}m ${seconds % 60}s`;
    return `${seconds}s`;
  };

  /**
   * Format timestamp to relative time
   */
  const formatLastDrip = (timestamp: number): string => {
    if (timestamp === 0) return 'Never';
    
    const now = Date.now();
    const diff = now - timestamp;
    const minutes = Math.floor(diff / (1000 * 60));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    
    if (hours > 0) return `${hours}h ago`;
    if (minutes > 0) return `${minutes}m ago`;
    return 'Just now';
  };

  /**
   * Get balance status color
   */
  const getBalanceStatus = (balance: string): 'success' | 'warning' | 'error' => {
    const balanceNum = parseFloat(balance);
    if (balanceNum > 10) return 'success';
    if (balanceNum > 1) return 'warning';
    return 'error';
  };

  /**
   * Calculate success rate
   */
  const successRate = metrics.totalDrips > 0 
    ? Math.round((metrics.successfulDrips / metrics.totalDrips) * 100)
    : 100;

  return (
    <div className="card">
      <div className="card-header">
        <h3>
          <Activity size={20} style={{ display: 'inline', marginRight: '0.5rem' }} />
          Faucet Status
        </h3>
      </div>

      <div className="status-grid">
        <div className="status-item">
          <span className="status-label">
            <Droplets size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Balance
          </span>
          <span className={`status-value ${getBalanceStatus(faucet.balance)}`}>
            {parseFloat(faucet.balance).toFixed(2)} AVAX
          </span>
        </div>

        <div className="status-item">
          <span className="status-label">Total Drips</span>
          <span className="status-value">{metrics.totalDrips.toLocaleString()}</span>
        </div>

        <div className="status-item">
          <span className="status-label">Success Rate</span>
          <span className={`status-value ${successRate >= 95 ? 'success' : successRate >= 80 ? 'warning' : 'error'}`}>
            {successRate}%
          </span>
        </div>

        <div className="status-item">
          <span className="status-label">Total Distributed</span>
          <span className="status-value">
            {parseFloat(ethers.formatEther(metrics.totalAmount || '0')).toFixed(2)} AVAX
          </span>
        </div>

        <div className="status-item">
          <span className="status-label">
            <Clock size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Last Drip
          </span>
          <span className="status-value">
            {formatLastDrip(metrics.lastDripTimestamp)}
          </span>
        </div>

        <div className="status-item">
          <span className="status-label">
            <TrendingUp size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Uptime
          </span>
          <span className="status-value success">
            {formatUptime(metrics.uptime)}
          </span>
        </div>

        {metrics.averageGasUsed > 0 && (
          <div className="status-item">
            <span className="status-label">Avg Gas Used</span>
            <span className="status-value">
              {metrics.averageGasUsed.toLocaleString()}
            </span>
          </div>
        )}
      </div>

      {metrics.failedDrips > 0 && (
        <div style={{
          marginTop: '1rem',
          padding: '0.75rem',
          background: 'rgba(239, 68, 68, 0.1)',
          border: '1px solid rgba(239, 68, 68, 0.3)',
          borderRadius: '0.5rem',
          fontSize: '0.875rem',
          color: '#dc2626'
        }}>
          ⚠️ {metrics.failedDrips} failed drip{metrics.failedDrips !== 1 ? 's' : ''} detected
        </div>
      )}
    </div>
  );
}
