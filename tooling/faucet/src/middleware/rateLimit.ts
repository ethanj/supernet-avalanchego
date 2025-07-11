/**
 * @fileoverview Rate limiting middleware for SuperNet Faucet
 *
 * This module implements rate limiting using Redis as the storage backend
 * to prevent abuse and ensure fair distribution of faucet funds.
 */

import { Request, Response, NextFunction } from 'express';
import { createClient, RedisClientType } from 'redis';
import { FaucetConfig, RateLimitError, RateLimitStore } from '../types/index.js';

/**
 * Redis-based rate limit store implementation
 */
export class RedisRateLimitStore implements RateLimitStore {
  private client: RedisClientType;
  private keyPrefix: string;

  constructor(client: RedisClientType, keyPrefix: string = 'faucet:ratelimit:') {
    this.client = client;
    this.keyPrefix = keyPrefix;
  }

  /**
   * Increment the hit count for a key
   * @param key Rate limit key
   * @returns Current hit count
   */
  async incr(key: string): Promise<number> {
    const fullKey = this.keyPrefix + key;
    return await this.client.incr(fullKey);
  }

  /**
   * Decrement the hit count for a key
   * @param key Rate limit key
   * @returns Current hit count
   */
  async decr(key: string): Promise<number> {
    const fullKey = this.keyPrefix + key;
    return await this.client.decr(fullKey);
  }

  /**
   * Reset the hit count for a key
   * @param key Rate limit key
   */
  async resetKey(key: string): Promise<void> {
    const fullKey = this.keyPrefix + key;
    await this.client.del(fullKey);
  }

  /**
   * Set expiration for a key
   * @param key Rate limit key
   * @param seconds Expiration time in seconds
   */
  async expire(key: string, seconds: number): Promise<void> {
    const fullKey = this.keyPrefix + key;
    await this.client.expire(fullKey, seconds);
  }

  /**
   * Get the current hit count for a key
   * @param key Rate limit key
   * @returns Current hit count or null if key doesn't exist
   */
  async get(key: string): Promise<number | null> {
    const fullKey = this.keyPrefix + key;
    const value = await this.client.get(fullKey);
    return value ? parseInt(value, 10) : null;
  }

  /**
   * Get time to live for a key
   * @param key Rate limit key
   * @returns TTL in seconds, -1 if no expiration, -2 if key doesn't exist
   */
  async ttl(key: string): Promise<number> {
    const fullKey = this.keyPrefix + key;
    return await this.client.ttl(fullKey);
  }
}

/**
 * Rate limiting middleware factory
 */
export class RateLimiter {
  private store: RateLimitStore;
  private config: FaucetConfig['rateLimit'];
  private windowSizeInSeconds: number;

  constructor(store: RateLimitStore, config: FaucetConfig['rateLimit']) {
    this.store = store;
    this.config = config;
    this.windowSizeInSeconds = Math.ceil(config.windowMs / 1000);
  }

  /**
   * Generate rate limit key for a request
   * @param req Express request object
   * @returns Rate limit key
   */
  private generateKey(req: Request): string {
    // Use IP address as the primary identifier
    const ip = req.ip || req.connection.remoteAddress || 'unknown';

    // For additional security, you could also include user agent or other headers
    // const userAgent = req.get('User-Agent') || 'unknown';
    // return `${ip}:${crypto.createHash('md5').update(userAgent).digest('hex')}`;

    return ip;
  }

  /**
   * Create Express middleware function
   * @returns Express middleware function
   */
  middleware() {
    return async (req: Request, res: Response, next: NextFunction): Promise<void> => {
      try {
        const key = this.generateKey(req);

        // Get current hit count
        const currentHits = await this.store.get(key) || 0;

        // Check if limit is exceeded
        if (currentHits >= this.config.max) {
          const ttl = await (this.store as RedisRateLimitStore).ttl(key);
          const retryAfter = ttl > 0 ? ttl : this.windowSizeInSeconds;

          console.log(`🚫 Rate limit exceeded for ${key}: ${currentHits}/${this.config.max}`);

          // Set rate limit headers
          res.set({
            'X-RateLimit-Limit': this.config.max.toString(),
            'X-RateLimit-Remaining': '0',
            'X-RateLimit-Reset': new Date(Date.now() + retryAfter * 1000).toISOString(),
            'Retry-After': retryAfter.toString(),
          });

          throw new RateLimitError(retryAfter);
        }

        // Increment hit count
        const newHits = await this.store.incr(key);

        // Set expiration on first hit
        if (newHits === 1) {
          await this.store.expire(key, this.windowSizeInSeconds);
        }

        // Calculate remaining requests
        const remaining = Math.max(0, this.config.max - newHits);

        // Get TTL for reset time
        const ttl = await (this.store as RedisRateLimitStore).ttl(key);
        const resetTime = new Date(Date.now() + (ttl > 0 ? ttl * 1000 : this.config.windowMs));

        // Set rate limit headers
        res.set({
          'X-RateLimit-Limit': this.config.max.toString(),
          'X-RateLimit-Remaining': remaining.toString(),
          'X-RateLimit-Reset': resetTime.toISOString(),
        });

        console.log(`📊 Rate limit status for ${key}: ${newHits}/${this.config.max} (${remaining} remaining)`);

        // Store request info for potential rollback on error
        (req as any).rateLimitKey = key;
        (req as any).rateLimitHits = newHits;

        next();
      } catch (error) {
        if (error instanceof RateLimitError) {
          res.status(error.statusCode).json({
            success: false,
            error: error.message,
            code: error.code,
            retryAfter: error.retryAfter,
          });
        } else {
          console.error('Rate limiting error:', error);
          res.status(500).json({
            success: false,
            error: 'Internal server error',
            code: 'RATE_LIMIT_ERROR',
          });
        }
      }
    };
  }

  /**
   * Rollback rate limit increment on request failure
   * Use this in error handlers to avoid counting failed requests
   * @param req Express request object
   */
  async rollback(req: Request): Promise<void> {
    if (this.config.skipSuccessfulRequests) {
      return; // Don't rollback if we're only counting successful requests
    }

    const key = (req as any).rateLimitKey;
    const hits = (req as any).rateLimitHits;

    if (key && hits > 1) {
      try {
        await this.store.decr(key);
        console.log(`🔄 Rolled back rate limit for ${key}`);
      } catch (error) {
        console.error('Failed to rollback rate limit:', error);
      }
    } else if (key && hits === 1) {
      try {
        await this.store.resetKey(key);
        console.log(`🔄 Reset rate limit for ${key}`);
      } catch (error) {
        console.error('Failed to reset rate limit:', error);
      }
    }
  }

  /**
   * Reset rate limit for a specific IP
   * @param ip IP address to reset
   */
  async resetIP(ip: string): Promise<void> {
    try {
      await this.store.resetKey(ip);
      console.log(`🔄 Reset rate limit for IP: ${ip}`);
    } catch (error) {
      console.error('Failed to reset rate limit for IP:', error);
      throw error;
    }
  }

  /**
   * Get rate limit status for an IP
   * @param ip IP address to check
   * @returns Rate limit status
   */
  async getStatus(ip: string): Promise<{
    hits: number;
    remaining: number;
    resetTime: Date;
    isLimited: boolean;
  }> {
    try {
      const hits = await this.store.get(ip) || 0;
      const remaining = Math.max(0, this.config.max - hits);
      const ttl = await (this.store as RedisRateLimitStore).ttl(ip);
      const resetTime = new Date(Date.now() + (ttl > 0 ? ttl * 1000 : this.config.windowMs));
      const isLimited = hits >= this.config.max;

      return {
        hits,
        remaining,
        resetTime,
        isLimited,
      };
    } catch (error) {
      console.error('Failed to get rate limit status:', error);
      throw error;
    }
  }
}

/**
 * Create and configure Redis client
 * @param config Redis configuration
 * @returns Connected Redis client
 */
export async function createRedisClient(config: FaucetConfig['redis']): Promise<RedisClientType> {
  const client = createClient({
    socket: {
      host: config.host,
      port: config.port,
    },
    password: config.password,
    database: config.db,
  });

  client.on('error', (error) => {
    console.error('❌ Redis client error:', error);
  });

  client.on('connect', () => {
    console.log(`🔗 Connected to Redis at ${config.host}:${config.port}/${config.db}`);
  });

  client.on('disconnect', () => {
    console.log('🔌 Disconnected from Redis');
  });

  await client.connect();

  // Test the connection
  await client.ping();
  console.log('✅ Redis connection test successful');

  return client as any;
}
