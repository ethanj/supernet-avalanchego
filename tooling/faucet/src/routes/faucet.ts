/**
 * @fileoverview Faucet routes for SuperNet Faucet
 *
 * This module defines the REST API endpoints for the faucet service,
 * including the main drip endpoint and health/status endpoints.
 */

import { Router, Request, Response } from 'express';
import {
  DripRequestSchema,
  BlockchainService,
  FaucetError,
  ValidationError,
  HealthResponse,
  MetricsResponse
} from '../types/index.js';
import { RateLimiter } from '../middleware/rateLimit.js';

/**
 * Faucet metrics for monitoring
 */
class FaucetMetrics {
  private startTime: number = Date.now();
  private totalDrips: number = 0;
  private successfulDrips: number = 0;
  private failedDrips: number = 0;
  private totalAmount: bigint = 0n;
  private totalGasUsed: bigint = 0n;
  private lastDripTimestamp: number = 0;

  recordDrip(success: boolean, amount?: string, gasUsed?: number): void {
    this.totalDrips++;
    this.lastDripTimestamp = Date.now();

    if (success) {
      this.successfulDrips++;
      if (amount) {
        this.totalAmount += BigInt(amount);
      }
      if (gasUsed) {
        this.totalGasUsed += BigInt(gasUsed);
      }
    } else {
      this.failedDrips++;
    }
  }

  getMetrics(faucetBalance: string): MetricsResponse {
    return {
      totalDrips: this.totalDrips,
      totalAmount: this.totalAmount.toString(),
      successfulDrips: this.successfulDrips,
      failedDrips: this.failedDrips,
      averageGasUsed: this.successfulDrips > 0 ? Number(this.totalGasUsed / BigInt(this.successfulDrips)) : 0,
      lastDripTimestamp: this.lastDripTimestamp,
      faucetBalance,
      uptime: Date.now() - this.startTime,
    };
  }

  reset(): void {
    this.totalDrips = 0;
    this.successfulDrips = 0;
    this.failedDrips = 0;
    this.totalAmount = 0n;
    this.totalGasUsed = 0n;
    this.lastDripTimestamp = 0;
  }
}

/**
 * Create faucet router with all endpoints
 * @param blockchainService Blockchain service instance
 * @param rateLimiter Rate limiter instance
 * @returns Express router
 */
export function createFaucetRouter(
  blockchainService: BlockchainService,
  rateLimiter: RateLimiter
): Router {
  const router = Router();
  const metrics = new FaucetMetrics();

  /**
   * POST /drip - Main faucet endpoint
   * Sends tokens to the specified address
   */
  router.post('/drip', rateLimiter.middleware(), async (req: Request, res: Response) => {
    try {
      // Validate request body
      const validation = DripRequestSchema.safeParse(req.body);
      if (!validation.success) {
        throw new ValidationError(
          `Invalid request: ${validation.error.errors.map(e => e.message).join(', ')}`
        );
      }

      const { address } = validation.data;

      console.log(`💧 Processing drip request for ${address}`);

      // Send the drip transaction
      const result = await blockchainService.sendDrip(address);

      // Record successful drip in metrics
      metrics.recordDrip(true, result.amount);

      console.log(`✅ Drip successful: ${result.txHash}`);

      res.status(200).json(result);
    } catch (error) {
      // Record failed drip in metrics
      metrics.recordDrip(false);

      if (error instanceof FaucetError) {
        console.log(`❌ Drip failed: ${error.message}`);

        // Rollback rate limit for certain errors
        if (error.code !== 'RATE_LIMIT_EXCEEDED') {
          await rateLimiter.rollback(req);
        }

        res.status(error.statusCode).json({
          success: false,
          error: error.message,
          code: error.code,
          retryAfter: error.retryAfter,
        });
      } else {
        console.error('❌ Unexpected error during drip:', error);

        // Rollback rate limit for unexpected errors
        await rateLimiter.rollback(req);

        res.status(500).json({
          success: false,
          error: 'Internal server error',
          code: 'INTERNAL_ERROR',
        });
      }
    }
  });

  /**
   * GET /health - Health check endpoint
   * Returns service health status
   */
  router.get('/health', async (req: Request, res: Response) => {
    try {
      const [isRpcHealthy, faucetBalance] = await Promise.all([
        blockchainService.isHealthy(),
        blockchainService.getBalance().catch(() => '0'),
      ]);

      // Check Redis health by testing rate limiter store
      let isRedisHealthy = false;
      try {
        await rateLimiter.getStatus('health-check');
        isRedisHealthy = true;
      } catch {
        isRedisHealthy = false;
      }

      const isHealthy = isRpcHealthy && isRedisHealthy;
      const status = isHealthy ? 'healthy' : 'unhealthy';

      const healthResponse: HealthResponse = {
        status,
        timestamp: Date.now(),
        version: process.env.npm_package_version || '0.1.0',
        services: {
          rpc: isRpcHealthy,
          redis: isRedisHealthy,
        },
        faucet: {
          balance: faucetBalance,
          address: '', // Will be filled by blockchain service if needed
        },
      };

      const statusCode = isHealthy ? 200 : 503;
      res.status(statusCode).json(healthResponse);
    } catch (error) {
      console.error('Health check failed:', error);
      res.status(503).json({
        status: 'unhealthy',
        timestamp: Date.now(),
        error: 'Health check failed',
      });
    }
  });

  /**
   * GET /metrics - Metrics endpoint for monitoring
   * Returns operational metrics
   */
  router.get('/metrics', async (req: Request, res: Response) => {
    try {
      const faucetBalance = await blockchainService.getBalance();
      const metricsData = metrics.getMetrics(faucetBalance);

      res.status(200).json(metricsData);
    } catch (error) {
      console.error('Failed to get metrics:', error);
      res.status(500).json({
        error: 'Failed to retrieve metrics',
      });
    }
  });

  /**
   * GET /status - Detailed status endpoint
   * Returns detailed service status including network info
   */
  router.get('/status', async (req: Request, res: Response) => {
    try {
      const [networkInfo, faucetBalance] = await Promise.all([
        (blockchainService as any).getNetworkInfo?.() || {},
        blockchainService.getBalance(),
      ]);

      res.status(200).json({
        timestamp: Date.now(),
        network: networkInfo,
        faucet: {
          balance: faucetBalance,
          ...networkInfo,
        },
        metrics: metrics.getMetrics(faucetBalance),
      });
    } catch (error) {
      console.error('Failed to get status:', error);
      res.status(500).json({
        error: 'Failed to retrieve status',
      });
    }
  });

  /**
   * POST /admin/reset-metrics - Reset metrics (admin endpoint)
   * Resets all operational metrics
   */
  router.post('/admin/reset-metrics', (req: Request, res: Response) => {
    // In production, you'd want to add authentication here
    metrics.reset();
    console.log('📊 Metrics reset by admin');

    res.status(200).json({
      success: true,
      message: 'Metrics reset successfully',
      timestamp: Date.now(),
    });
  });

  /**
   * POST /admin/reset-rate-limit - Reset rate limit for IP (admin endpoint)
   * Resets rate limiting for a specific IP address
   */
  router.post('/admin/reset-rate-limit', async (req: Request, res: Response) => {
    try {
      const { ip } = req.body;

      if (!ip) {
        return res.status(400).json({
          success: false,
          error: 'IP address is required',
        });
      }

      await rateLimiter.resetIP(ip);
      console.log(`🔄 Rate limit reset for IP ${ip} by admin`);

      return res.status(200).json({
        success: true,
        message: `Rate limit reset for IP ${ip}`,
        timestamp: Date.now(),
      });
    } catch (error) {
      console.error('Failed to reset rate limit:', error);
      return res.status(500).json({
        success: false,
        error: 'Failed to reset rate limit',
      });
    }
  });

  /**
   * GET /admin/rate-limit/:ip - Get rate limit status for IP (admin endpoint)
   * Returns current rate limiting status for a specific IP
   */
  router.get('/admin/rate-limit/:ip', async (req: Request, res: Response) => {
    try {
      const { ip } = req.params;
      const status = await rateLimiter.getStatus(ip);

      res.status(200).json({
        ip,
        ...status,
        timestamp: Date.now(),
      });
    } catch (error) {
      console.error('Failed to get rate limit status:', error);
      res.status(500).json({
        error: 'Failed to get rate limit status',
      });
    }
  });

  return router;
}
