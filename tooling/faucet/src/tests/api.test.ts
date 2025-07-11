/**
 * @fileoverview Integration tests for faucet API endpoints
 * 
 * Tests the complete API functionality including drip endpoint,
 * health checks, metrics, and error handling.
 */

import { describe, it, expect, beforeEach, afterEach, vi } from 'vitest';
import request from 'supertest';
import express from 'express';
import { createFaucetRouter } from '../routes/faucet.js';
import { EthersBlockchainService } from '../services/blockchain.js';
import { RedisRateLimitStore, RateLimiter } from '../middleware/rateLimit.js';
import { InsufficientFundsError, NetworkError, ValidationError } from '../types/index.js';
import { MockRedisClient, testConfig, randomAddress, randomTxHash } from './setup.js';

describe('Faucet API', () => {
  let app: express.Application;
  let mockBlockchainService: Partial<EthersBlockchainService>;
  let mockRedis: MockRedisClient;
  let rateLimiter: RateLimiter;

  beforeEach(() => {
    // Create mock blockchain service
    mockBlockchainService = {
      sendDrip: vi.fn(),
      getBalance: vi.fn(),
      isHealthy: vi.fn(),
      getGasPrice: vi.fn(),
      getNetworkInfo: vi.fn(),
    };

    // Create mock Redis and rate limiter
    mockRedis = new MockRedisClient();
    const store = new RedisRateLimitStore(mockRedis as any);
    rateLimiter = new RateLimiter(store, testConfig.rateLimit);

    // Create Express app with routes
    app = express();
    app.use(express.json());
    app.use('/api', createFaucetRouter(
      mockBlockchainService as EthersBlockchainService,
      rateLimiter
    ));
  });

  afterEach(() => {
    vi.clearAllMocks();
    mockRedis.clear();
  });

  describe('POST /api/drip', () => {
    it('should send drip successfully', async () => {
      const recipientAddress = randomAddress();
      const txHash = randomTxHash();
      
      (mockBlockchainService.sendDrip as any).mockResolvedValue({
        success: true,
        txHash,
        amount: testConfig.dripAmount,
        recipient: recipientAddress,
        timestamp: Math.floor(Date.now() / 1000),
      });

      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(200);

      expect(response.body).toMatchObject({
        success: true,
        txHash,
        amount: testConfig.dripAmount,
        recipient: recipientAddress,
      });

      expect(mockBlockchainService.sendDrip).toHaveBeenCalledWith(recipientAddress);
    });

    it('should reject invalid address format', async () => {
      const response = await request(app)
        .post('/api/drip')
        .send({ address: 'invalid-address' })
        .expect(400);

      expect(response.body).toMatchObject({
        success: false,
        code: 'VALIDATION_ERROR',
      });

      expect(mockBlockchainService.sendDrip).not.toHaveBeenCalled();
    });

    it('should reject missing address', async () => {
      const response = await request(app)
        .post('/api/drip')
        .send({})
        .expect(400);

      expect(response.body).toMatchObject({
        success: false,
        code: 'VALIDATION_ERROR',
      });
    });

    it('should handle insufficient funds error', async () => {
      const recipientAddress = randomAddress();
      
      (mockBlockchainService.sendDrip as any).mockRejectedValue(
        new InsufficientFundsError('0.1', '1.0')
      );

      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(503);

      expect(response.body).toMatchObject({
        success: false,
        code: 'INSUFFICIENT_FUNDS',
      });
    });

    it('should handle network errors', async () => {
      const recipientAddress = randomAddress();
      
      (mockBlockchainService.sendDrip as any).mockRejectedValue(
        new NetworkError('RPC connection failed')
      );

      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(503);

      expect(response.body).toMatchObject({
        success: false,
        code: 'NETWORK_ERROR',
      });
    });

    it('should handle rate limiting', async () => {
      const recipientAddress = randomAddress();
      
      (mockBlockchainService.sendDrip as any).mockResolvedValue({
        success: true,
        txHash: randomTxHash(),
        amount: testConfig.dripAmount,
        recipient: recipientAddress,
        timestamp: Math.floor(Date.now() / 1000),
      });

      // First request should succeed
      await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(200);

      // Second request should be rate limited
      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(429);

      expect(response.body).toMatchObject({
        success: false,
        code: 'RATE_LIMIT_EXCEEDED',
        retryAfter: expect.any(Number),
      });

      expect(response.headers['x-ratelimit-limit']).toBe('1');
      expect(response.headers['x-ratelimit-remaining']).toBe('0');
      expect(response.headers['retry-after']).toBeDefined();
    });

    it('should handle unexpected errors', async () => {
      const recipientAddress = randomAddress();
      
      (mockBlockchainService.sendDrip as any).mockRejectedValue(
        new Error('Unexpected error')
      );

      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(500);

      expect(response.body).toMatchObject({
        success: false,
        code: 'INTERNAL_ERROR',
      });
    });

    it('should set rate limit headers on success', async () => {
      const recipientAddress = randomAddress();
      
      (mockBlockchainService.sendDrip as any).mockResolvedValue({
        success: true,
        txHash: randomTxHash(),
        amount: testConfig.dripAmount,
        recipient: recipientAddress,
        timestamp: Math.floor(Date.now() / 1000),
      });

      const response = await request(app)
        .post('/api/drip')
        .send({ address: recipientAddress })
        .expect(200);

      expect(response.headers['x-ratelimit-limit']).toBe('1');
      expect(response.headers['x-ratelimit-remaining']).toBe('0');
      expect(response.headers['x-ratelimit-reset']).toBeDefined();
    });
  });

  describe('GET /api/health', () => {
    it('should return healthy status', async () => {
      (mockBlockchainService.isHealthy as any).mockResolvedValue(true);
      (mockBlockchainService.getBalance as any).mockResolvedValue('100.0');

      const response = await request(app)
        .get('/api/health')
        .expect(200);

      expect(response.body).toMatchObject({
        status: 'healthy',
        timestamp: expect.any(Number),
        version: expect.any(String),
        services: {
          rpc: true,
          redis: true,
        },
        faucet: {
          balance: '100.0',
        },
      });
    });

    it('should return unhealthy status when RPC fails', async () => {
      (mockBlockchainService.isHealthy as any).mockResolvedValue(false);
      (mockBlockchainService.getBalance as any).mockResolvedValue('0');

      const response = await request(app)
        .get('/api/health')
        .expect(503);

      expect(response.body).toMatchObject({
        status: 'unhealthy',
        services: {
          rpc: false,
          redis: true,
        },
      });
    });

    it('should handle health check errors', async () => {
      (mockBlockchainService.isHealthy as any).mockRejectedValue(new Error('Health check failed'));

      const response = await request(app)
        .get('/api/health')
        .expect(503);

      expect(response.body).toMatchObject({
        status: 'unhealthy',
        error: 'Health check failed',
      });
    });
  });

  describe('GET /api/metrics', () => {
    it('should return metrics', async () => {
      (mockBlockchainService.getBalance as any).mockResolvedValue('100.0');

      const response = await request(app)
        .get('/api/metrics')
        .expect(200);

      expect(response.body).toMatchObject({
        totalDrips: expect.any(Number),
        totalAmount: expect.any(String),
        successfulDrips: expect.any(Number),
        failedDrips: expect.any(Number),
        averageGasUsed: expect.any(Number),
        lastDripTimestamp: expect.any(Number),
        faucetBalance: '100.0',
        uptime: expect.any(Number),
      });
    });

    it('should handle metrics errors', async () => {
      (mockBlockchainService.getBalance as any).mockRejectedValue(new Error('Balance error'));

      const response = await request(app)
        .get('/api/metrics')
        .expect(500);

      expect(response.body).toMatchObject({
        error: 'Failed to retrieve metrics',
      });
    });
  });

  describe('GET /api/status', () => {
    it('should return detailed status', async () => {
      (mockBlockchainService.getBalance as any).mockResolvedValue('100.0');
      (mockBlockchainService as any).getNetworkInfo = vi.fn().mockResolvedValue({
        chainId: testConfig.chainId,
        blockNumber: 1234,
        gasPrice: '25.0',
        faucetBalance: '100.0',
        faucetAddress: '0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC',
      });

      const response = await request(app)
        .get('/api/status')
        .expect(200);

      expect(response.body).toMatchObject({
        timestamp: expect.any(Number),
        network: {
          chainId: testConfig.chainId,
          blockNumber: 1234,
        },
        faucet: {
          balance: '100.0',
        },
        metrics: expect.any(Object),
      });
    });
  });

  describe('Admin endpoints', () => {
    describe('POST /api/admin/reset-metrics', () => {
      it('should reset metrics', async () => {
        const response = await request(app)
          .post('/api/admin/reset-metrics')
          .expect(200);

        expect(response.body).toMatchObject({
          success: true,
          message: 'Metrics reset successfully',
        });
      });
    });

    describe('POST /api/admin/reset-rate-limit', () => {
      it('should reset rate limit for IP', async () => {
        const response = await request(app)
          .post('/api/admin/reset-rate-limit')
          .send({ ip: '127.0.0.1' })
          .expect(200);

        expect(response.body).toMatchObject({
          success: true,
          message: 'Rate limit reset for IP 127.0.0.1',
        });
      });

      it('should require IP parameter', async () => {
        const response = await request(app)
          .post('/api/admin/reset-rate-limit')
          .send({})
          .expect(400);

        expect(response.body).toMatchObject({
          success: false,
          error: 'IP address is required',
        });
      });
    });

    describe('GET /api/admin/rate-limit/:ip', () => {
      it('should return rate limit status for IP', async () => {
        const response = await request(app)
          .get('/api/admin/rate-limit/127.0.0.1')
          .expect(200);

        expect(response.body).toMatchObject({
          ip: '127.0.0.1',
          hits: expect.any(Number),
          remaining: expect.any(Number),
          resetTime: expect.any(String),
          isLimited: expect.any(Boolean),
        });
      });
    });
  });
});
