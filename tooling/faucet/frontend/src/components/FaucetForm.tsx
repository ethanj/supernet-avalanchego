/**
 * @fileoverview Faucet form component for requesting tokens
 */

import React, { useState } from 'react';
import { ethers } from 'ethers';
import { Droplets, AlertCircle, CheckCircle, Loader } from 'lucide-react';
import { faucetApi } from '../services/api';
import type { Transaction } from '../types';

interface FaucetFormProps {
  onSuccess: (transaction: Transaction) => void;
}

export function FaucetForm({ onSuccess }: FaucetFormProps) {
  const [address, setAddress] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const [message, setMessage] = useState<{ type: 'success' | 'error'; text: string } | null>(null);

  /**
   * Handle form submission
   */
  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    
    if (!address.trim()) {
      setMessage({ type: 'error', text: 'Please enter a wallet address' });
      return;
    }

    if (!ethers.isAddress(address)) {
      setMessage({ type: 'error', text: 'Please enter a valid Ethereum address' });
      return;
    }

    setIsLoading(true);
    setMessage(null);

    try {
      const response = await faucetApi.requestDrip({ address: address.trim() });
      
      setMessage({
        type: 'success',
        text: `Successfully sent ${ethers.formatEther(response.amount)} AVAX to ${response.recipient}`
      });

      // Notify parent component
      onSuccess({
        success: true,
        txHash: response.txHash,
        amount: response.amount,
        recipient: response.recipient,
        timestamp: response.timestamp,
      });

      // Clear form
      setAddress('');

    } catch (error) {
      console.error('Drip request failed:', error);
      setMessage({
        type: 'error',
        text: error instanceof Error ? error.message : 'Failed to request tokens'
      });
    } finally {
      setIsLoading(false);
    }
  };

  /**
   * Connect and get current wallet address
   */
  const useCurrentWallet = async () => {
    if (typeof window.ethereum !== 'undefined') {
      try {
        const accounts = await window.ethereum.request({ method: 'eth_requestAccounts' });
        if (accounts.length > 0) {
          setAddress(accounts[0]);
          setMessage(null);
        }
      } catch (error) {
        console.error('Failed to get wallet address:', error);
        setMessage({ type: 'error', text: 'Failed to connect to wallet' });
      }
    } else {
      setMessage({ type: 'error', text: 'MetaMask not detected. Please install MetaMask.' });
    }
  };

  return (
    <form onSubmit={handleSubmit} className="form">
      <div className="form-group">
        <label htmlFor="address" className="form-label">
          Wallet Address
        </label>
        <div style={{ display: 'flex', gap: '0.5rem' }}>
          <input
            id="address"
            type="text"
            value={address}
            onChange={(e) => setAddress(e.target.value)}
            placeholder="0x..."
            className="form-input"
            style={{ flex: 1 }}
            disabled={isLoading}
          />
          <button
            type="button"
            onClick={useCurrentWallet}
            className="form-button"
            style={{ 
              padding: '0.75rem',
              background: '#6b7280',
              fontSize: '0.875rem',
              minWidth: 'auto'
            }}
            disabled={isLoading}
          >
            Use Wallet
          </button>
        </div>
        <p style={{ fontSize: '0.75rem', color: '#6b7280', margin: '0.25rem 0 0 0' }}>
          Enter your wallet address or click "Use Wallet" to connect MetaMask
        </p>
      </div>

      <button
        type="submit"
        className="form-button"
        disabled={isLoading || !address.trim()}
      >
        {isLoading ? (
          <>
            <Loader className="loading-icon" size={20} />
            Requesting Tokens...
          </>
        ) : (
          <>
            <Droplets size={20} />
            Request 1 AVAX
          </>
        )}
      </button>

      {message && (
        <div className={message.type === 'success' ? 'success-message' : 'error-message'}>
          {message.type === 'success' ? (
            <CheckCircle size={20} />
          ) : (
            <AlertCircle size={20} />
          )}
          <span>{message.text}</span>
        </div>
      )}

      <div style={{ 
        background: 'rgba(59, 130, 246, 0.1)', 
        border: '1px solid rgba(59, 130, 246, 0.3)',
        borderRadius: '0.5rem',
        padding: '1rem',
        fontSize: '0.875rem',
        color: '#1e40af'
      }}>
        <h4 style={{ margin: '0 0 0.5rem 0', fontSize: '0.875rem', fontWeight: '600' }}>
          ℹ️ How it works:
        </h4>
        <ul style={{ margin: 0, paddingLeft: '1.25rem' }}>
          <li>Enter your wallet address above</li>
          <li>Click "Request 1 AVAX" to receive test tokens</li>
          <li>Tokens will be sent to your address on SuperNet LocalNet</li>
          <li>Rate limited to prevent abuse (check status for limits)</li>
        </ul>
      </div>
    </form>
  );
}
