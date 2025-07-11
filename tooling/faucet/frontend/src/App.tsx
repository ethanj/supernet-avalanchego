/**
 * @fileoverview SuperNet Faucet Frontend Application
 * 
 * Main React application component for the SuperNet token faucet.
 * Provides a user-friendly interface for requesting test tokens.
 */

import React, { useState, useEffect } from 'react';
import { ethers } from 'ethers';
import { Droplets, Wallet, AlertCircle, CheckCircle, Clock, ExternalLink } from 'lucide-react';
import { FaucetForm } from './components/FaucetForm';
import { StatusCard } from './components/StatusCard';
import { TransactionHistory } from './components/TransactionHistory';
import { NetworkInfo } from './components/NetworkInfo';
import { faucetApi } from './services/api';
import type { FaucetStatus, Transaction } from './types';
import './App.css';

/**
 * Main application component
 */
function App() {
  const [status, setStatus] = useState<FaucetStatus | null>(null);
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  /**
   * Load initial faucet status and setup periodic updates
   */
  useEffect(() => {
    const loadStatus = async () => {
      try {
        setIsLoading(true);
        const statusData = await faucetApi.getStatus();
        setStatus(statusData);
        setError(null);
      } catch (err) {
        console.error('Failed to load faucet status:', err);
        setError('Failed to connect to faucet service');
      } finally {
        setIsLoading(false);
      }
    };

    // Load initial status
    loadStatus();

    // Setup periodic status updates
    const interval = setInterval(loadStatus, 30000); // Update every 30 seconds

    return () => clearInterval(interval);
  }, []);

  /**
   * Handle successful drip transaction
   */
  const handleDripSuccess = (transaction: Transaction) => {
    // Add transaction to history
    setTransactions(prev => [transaction, ...prev.slice(0, 9)]); // Keep last 10 transactions

    // Refresh status to update balance
    faucetApi.getStatus().then(setStatus).catch(console.error);
  };

  /**
   * Connect to MetaMask wallet
   */
  const connectWallet = async () => {
    if (typeof window.ethereum !== 'undefined') {
      try {
        await window.ethereum.request({ method: 'eth_requestAccounts' });
        
        // Add SuperNet network to MetaMask
        await window.ethereum.request({
          method: 'wallet_addEthereumChain',
          params: [{
            chainId: '0x1869F', // 99999 in hex
            chainName: 'SuperNet LocalNet',
            nativeCurrency: {
              name: 'AVAX',
              symbol: 'AVAX',
              decimals: 18,
            },
            rpcUrls: ['http://localhost:9650/ext/bc/C/rpc'],
            blockExplorerUrls: ['http://localhost:4000'],
          }],
        });
      } catch (error) {
        console.error('Failed to connect wallet:', error);
      }
    } else {
      alert('Please install MetaMask to connect your wallet');
    }
  };

  if (isLoading) {
    return (
      <div className="app">
        <div className="loading">
          <Clock className="loading-icon" />
          <p>Loading SuperNet Faucet...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="app">
      <header className="header">
        <div className="header-content">
          <div className="logo">
            <Droplets className="logo-icon" />
            <h1>SuperNet Faucet</h1>
          </div>
          <button className="connect-wallet-btn" onClick={connectWallet}>
            <Wallet size={20} />
            Connect Wallet
          </button>
        </div>
      </header>

      <main className="main">
        <div className="container">
          {error && (
            <div className="error-banner">
              <AlertCircle size={20} />
              <span>{error}</span>
            </div>
          )}

          <div className="grid">
            {/* Main faucet form */}
            <div className="card main-card">
              <div className="card-header">
                <h2>Request Test Tokens</h2>
                <p>Get AVAX tokens for testing on SuperNet LocalNet</p>
              </div>
              <FaucetForm onSuccess={handleDripSuccess} />
            </div>

            {/* Status information */}
            <div className="sidebar">
              {status && <StatusCard status={status} />}
              {status && <NetworkInfo network={status.network} />}
            </div>
          </div>

          {/* Transaction history */}
          {transactions.length > 0 && (
            <div className="card">
              <div className="card-header">
                <h3>Recent Transactions</h3>
              </div>
              <TransactionHistory transactions={transactions} />
            </div>
          )}

          {/* Footer links */}
          <footer className="footer">
            <div className="footer-links">
              <a href="http://localhost:4000" target="_blank" rel="noopener noreferrer">
                <ExternalLink size={16} />
                Block Explorer
              </a>
              <a href="/api/health" target="_blank" rel="noopener noreferrer">
                <ExternalLink size={16} />
                API Health
              </a>
              <a href="/api/metrics" target="_blank" rel="noopener noreferrer">
                <ExternalLink size={16} />
                Metrics
              </a>
            </div>
            <p className="footer-text">
              SuperNet Phase 1 - LocalNet Test Environment
            </p>
          </footer>
        </div>
      </main>
    </div>
  );
}

export default App;
