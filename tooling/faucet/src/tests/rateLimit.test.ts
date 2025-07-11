/**
 * @fileoverview Unit tests for rate limiting middleware
 *
 * Tests the Redis-based rate limiting implementation including
 * store operations, middleware functionality, and error handling.
 */

import { describe, it, expect, beforeEach, afterEach, vi } from 'vitest';
import { Request, Response } from 'express';
import { RedisRateLimitStore, RateLimiter } from '../middleware/rateLimit.js';
import { RateLimitError } from '../types/index.js';
import { MockRedisClient, testConfig } from './setup.js';

describe('RedisRateLimitStore', () => {
  let mockRedis: MockRedisClient;
  let store: RedisRateLimitStore;

  beforeEach(() => {
    mockRedis = new MockRedisClient();
    store = new RedisRateLimitStore(mockRedis as any);
  });

  afterEach(() => {
    mockRedis.clear();
  });

  describe('incr', () => {
    it('should increment counter for new key', async () => {
      const result = await store.incr('test-key');
      expect(result).toBe(1);
    });

    it('should increment existing counter', async () => {
      await store.incr('test-key');
      const result = await store.incr('test-key');
      expect(result).toBe(2);
    });

    it('should handle multiple increments', async () => {
      for (let i = 1; i <= 5; i++) {
        const result = await store.incr('test-key');
        expect(result).toBe(i);
      }
    });
  });

  describe('decr', () => {
    it('should decrement counter', async () => {
      await store.incr('test-key');
      await store.incr('test-key');
      const result = await store.decr('test-key');
      expect(result).toBe(1);
    });

    it('should not go below zero', async () => {
      const result = await store.decr('test-key');
      expect(result).toBe(0);
    });
  });

  describe('get', () => {
    it('should return null for non-existent key', async () => {
      const result = await store.get('non-existent');
      expect(result).toBeNull();
    });

    it('should return current value', async () => {
      await store.incr('test-key');
      await store.incr('test-key');
      const result = await store.get('test-key');
      expect(result).toBe(2);
    });

    it('should return null for expired key', async () => {
      await store.incr('test-key');
      await store.expire('test-key', 1);

      // Simulate time passing
      const item = (mockRedis as any).store.get('faucet:ratelimit:test-key');
      if (item) {
        item.expireAt = Date.now() - 1000; // Expired 1 second ago
      }

      const result = await store.get('test-key');
      expect(result).toBeNull();
    });
  });

  describe('resetKey', () => {
    it('should reset key to zero', async () => {
      await store.incr('test-key');
      await store.incr('test-key');
      await store.resetKey('test-key');

      const result = await store.get('test-key');
      expect(result).toBeNull();
    });
  });

  describe('expire', () => {
    it('should set expiration for existing key', async () => {
      await store.incr('test-key');
      await store.expire('test-key', 60);

      const ttl = await (store as any).ttl('test-key');
      expect(ttl).toBeGreaterThan(0);
      expect(ttl).toBeLessThanOrEqual(60);
    });

    it('should not set expiration for non-existent key', async () => {
      await store.expire('non-existent', 60);

      const ttl = await (store as any).ttl('non-existent');
      expect(ttl).toBe(-2); // Key doesn't exist
    });
  });

  describe('ttl', () => {
    it('should return -1 for key without expiration', async () => {
      await store.incr('test-key');

      const ttl = await (store as any).ttl('test-key');
      expect(ttl).toBe(-1);
    });

    it('should return -2 for non-existent key', async () => {
      const ttl = await (store as any).ttl('non-existent');
      expect(ttl).toBe(-2);
    });

    it('should return remaining time for expiring key', async () => {
      await store.incr('test-key');
      await store.expire('test-key', 60);

      const ttl = await (store as any).ttl('test-key');
      expect(ttl).toBeGreaterThan(0);
      expect(ttl).toBeLessThanOrEqual(60);
    });
  });
});

describe('RateLimiter', () => {
  let mockRedis: MockRedisClient;
  let store: RedisRateLimitStore;
  let rateLimiter: RateLimiter;
  let mockReq: Partial<Request>;
  let mockRes: Partial<Response>;
  let mockNext: ReturnType<typeof vi.fn>;

  beforeEach(() => {
    mockRedis = new MockRedisClient();
    store = new RedisRateLimitStore(mockRedis as any);
    rateLimiter = new RateLimiter(store, testConfig.rateLimit);

    mockReq = {
      ip: '127.0.0.1',
      connection: { remoteAddress: '127.0.0.1' },
    };

    const headers: Record<string, string> = {};
    mockRes = {
      set: vi.fn((headerObj: Record<string, string>) => {
        Object.assign(headers, headerObj);
      }),
      status: vi.fn().mockReturnThis(),
      json: vi.fn().mockReturnThis(),
    };

    mockNext = vi.fn();
  });

  afterEach(() => {
    mockRedis.clear();
    vi.clearAllMocks();
  });

  describe('middleware', () => {
    it('should allow first request', async () => {
      const middleware = rateLimiter.middleware();

      await middleware(mockReq as Request, mockRes as Response, mockNext);

      expect(mockNext).toHaveBeenCalled();
      expect(mockRes.set).toHaveBeenCalledWith(
        expect.objectContaining({
          'X-RateLimit-Limit': '1',
          'X-RateLimit-Remaining': '0',
        })
      );
    });

    it('should block second request within window', async () => {
      const middleware = rateLimiter.middleware();

      // First request
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(1);

      // Second request should be blocked
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(1); // Still only called once
      expect(mockRes.status).toHaveBeenCalledWith(429);
      expect(mockRes.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          code: 'RATE_LIMIT_EXCEEDED',
        })
      );
    });

    it('should use IP address as key', async () => {
      const middleware = rateLimiter.middleware();

      // Different IP should be allowed
      mockReq.ip = '192.168.1.1';
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(1);

      // Original IP should still be blocked after first request
      mockReq.ip = '127.0.0.1';
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(1);
    });

    it('should set rate limit headers', async () => {
      const middleware = rateLimiter.middleware();

      await middleware(mockReq as Request, mockRes as Response, mockNext);

      expect(mockRes.set).toHaveBeenCalledWith(
        expect.objectContaining({
          'X-RateLimit-Limit': '1',
          'X-RateLimit-Remaining': '0',
          'X-RateLimit-Reset': expect.any(String),
        })
      );
    });

    it('should handle unknown IP gracefully', async () => {
      const middleware = rateLimiter.middleware();

      mockReq.ip = undefined;
      mockReq.connection = {};

      await middleware(mockReq as Request, mockRes as Response, mockNext);

      expect(mockNext).toHaveBeenCalled();
    });
  });

  describe('rollback', () => {
    it('should rollback rate limit increment', async () => {
      const middleware = rateLimiter.middleware();

      // Make a request
      await middleware(mockReq as Request, mockRes as Response, mockNext);

      // Rollback
      (mockReq as any).rateLimitKey = '127.0.0.1';
      (mockReq as any).rateLimitHits = 1;
      await rateLimiter.rollback(mockReq as Request);

      // Should be able to make another request
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(2);
    });

    it('should reset key if hits was 1', async () => {
      (mockReq as any).rateLimitKey = '127.0.0.1';
      (mockReq as any).rateLimitHits = 1;

      await rateLimiter.rollback(mockReq as Request);

      const count = await store.get('127.0.0.1');
      expect(count).toBeNull();
    });

    it('should not rollback if skipSuccessfulRequests is true', async () => {
      const config = { ...testConfig.rateLimit, skipSuccessfulRequests: true };
      const rateLimiterWithSkip = new RateLimiter(store, config);

      (mockReq as any).rateLimitKey = '127.0.0.1';
      (mockReq as any).rateLimitHits = 2;

      await rateLimiterWithSkip.rollback(mockReq as Request);

      // Should not have changed anything
      const count = await store.get('127.0.0.1');
      expect(count).toBeNull(); // No initial value set
    });
  });

  describe('resetIP', () => {
    it('should reset rate limit for specific IP', async () => {
      const middleware = rateLimiter.middleware();

      // Make a request to trigger rate limit
      await middleware(mockReq as Request, mockRes as Response, mockNext);

      // Reset the IP
      await rateLimiter.resetIP('127.0.0.1');

      // Should be able to make another request
      await middleware(mockReq as Request, mockRes as Response, mockNext);
      expect(mockNext).toHaveBeenCalledTimes(2);
    });
  });

  describe('getStatus', () => {
    it('should return rate limit status', async () => {
      const middleware = rateLimiter.middleware();

      // Make a request
      await middleware(mockReq as Request, mockRes as Response, mockNext);

      const status = await rateLimiter.getStatus('127.0.0.1');

      expect(status).toMatchObject({
        hits: 1,
        remaining: 0,
        resetTime: expect.any(Date),
        isLimited: true,
      });
    });

    it('should return status for non-existent IP', async () => {
      const status = await rateLimiter.getStatus('192.168.1.1');

      expect(status).toMatchObject({
        hits: 0,
        remaining: 1,
        resetTime: expect.any(Date),
        isLimited: false,
      });
    });
  });

  describe('error handling', () => {
    it('should handle Redis errors gracefully', async () => {
      // Mock Redis error
      vi.spyOn(store, 'get').mockRejectedValue(new Error('Redis error'));

      const middleware = rateLimiter.middleware();

      await middleware(mockReq as Request, mockRes as Response, mockNext);

      expect(mockRes.status).toHaveBeenCalledWith(500);
      expect(mockRes.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
          error: 'Internal server error',
        })
      );
    });

    it('should handle store increment errors', async () => {
      // Mock store error
      vi.spyOn(store, 'incr').mockRejectedValue(new Error('Store error'));

      const middleware = rateLimiter.middleware();

      await middleware(mockReq as Request, mockRes as Response, mockNext);

      expect(mockRes.status).toHaveBeenCalledWith(500);
    });
  });
});
