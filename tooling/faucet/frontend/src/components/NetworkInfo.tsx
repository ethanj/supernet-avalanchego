/**
 * @fileoverview Network information component
 */

import React from 'react';
import { Globe, Hash, Fuel, Wallet } from 'lucide-react';

interface NetworkInfoProps {
  network: {
    chainId: number;
    blockNumber: number;
    gasPrice: string;
    faucetBalance: string;
    faucetAddress: string;
  };
}

export function NetworkInfo({ network }: NetworkInfoProps) {
  /**
   * Truncate address for display
   */
  const truncateAddress = (address: string): string => {
    return `${address.slice(0, 6)}...${address.slice(-4)}`;
  };

  /**
   * Copy address to clipboard
   */
  const copyAddress = async (address: string) => {
    try {
      await navigator.clipboard.writeText(address);
      // You could add a toast notification here
    } catch (error) {
      console.error('Failed to copy address:', error);
    }
  };

  return (
    <div className="card">
      <div className="card-header">
        <h3>
          <Globe size={20} style={{ display: 'inline', marginRight: '0.5rem' }} />
          Network Info
        </h3>
      </div>

      <div className="status-grid">
        <div className="status-item">
          <span className="status-label">Chain ID</span>
          <span className="status-value">{network.chainId}</span>
        </div>

        <div className="status-item">
          <span className="status-label">
            <Hash size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Latest Block
          </span>
          <span className="status-value">{network.blockNumber.toLocaleString()}</span>
        </div>

        <div className="status-item">
          <span className="status-label">
            <Fuel size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Gas Price
          </span>
          <span className="status-value">{parseFloat(network.gasPrice).toFixed(2)} gwei</span>
        </div>

        <div className="status-item" style={{ gridColumn: '1 / -1' }}>
          <span className="status-label">
            <Wallet size={16} style={{ display: 'inline', marginRight: '0.25rem' }} />
            Faucet Address
          </span>
          <button
            onClick={() => copyAddress(network.faucetAddress)}
            style={{
              background: 'none',
              border: 'none',
              color: '#3b82f6',
              cursor: 'pointer',
              fontFamily: 'monospace',
              fontSize: '0.875rem',
              padding: 0,
              textDecoration: 'underline'
            }}
            title="Click to copy full address"
          >
            {truncateAddress(network.faucetAddress)}
          </button>
        </div>
      </div>

      <div style={{
        marginTop: '1rem',
        padding: '0.75rem',
        background: 'rgba(34, 197, 94, 0.1)',
        border: '1px solid rgba(34, 197, 94, 0.3)',
        borderRadius: '0.5rem',
        fontSize: '0.875rem',
        color: '#059669'
      }}>
        <h4 style={{ margin: '0 0 0.5rem 0', fontSize: '0.875rem', fontWeight: '600' }}>
          🌐 Network Details:
        </h4>
        <ul style={{ margin: 0, paddingLeft: '1.25rem' }}>
          <li>SuperNet LocalNet (Test Environment)</li>
          <li>RPC: http://localhost:9650/ext/bc/C/rpc</li>
          <li>Explorer: http://localhost:4000</li>
          <li>Native Token: AVAX (18 decimals)</li>
        </ul>
      </div>
    </div>
  );
}
