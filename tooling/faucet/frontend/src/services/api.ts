/**
 * @fileoverview API service for SuperNet Faucet Frontend
 */

import type { FaucetStatus, DripRequest, DripResponse, ApiError } from '../types';

const API_BASE_URL = '/api';

class FaucetApiService {
  /**
   * Get faucet status and metrics
   */
  async getStatus(): Promise<FaucetStatus> {
    const response = await fetch(`${API_BASE_URL}/status`);
    
    if (!response.ok) {
      throw new Error(`Failed to fetch status: ${response.statusText}`);
    }
    
    return response.json();
  }

  /**
   * Request tokens from the faucet
   */
  async requestDrip(request: DripRequest): Promise<DripResponse> {
    const response = await fetch(`${API_BASE_URL}/drip`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(request),
    });

    const data = await response.json();

    if (!response.ok) {
      const error = data as ApiError;
      throw new Error(error.error || 'Failed to request drip');
    }

    return data as DripResponse;
  }

  /**
   * Get health status
   */
  async getHealth(): Promise<{ status: string; timestamp: number }> {
    const response = await fetch(`${API_BASE_URL}/health`);
    
    if (!response.ok) {
      throw new Error(`Health check failed: ${response.statusText}`);
    }
    
    return response.json();
  }

  /**
   * Get metrics
   */
  async getMetrics(): Promise<any> {
    const response = await fetch(`${API_BASE_URL}/metrics`);
    
    if (!response.ok) {
      throw new Error(`Failed to fetch metrics: ${response.statusText}`);
    }
    
    return response.json();
  }
}

export const faucetApi = new FaucetApiService();
