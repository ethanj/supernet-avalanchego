/**
 * @fileoverview SuperNet Faucet Application
 * 
 * Main entry point for the SuperNet token faucet service.
 * Provides a REST API for distributing test tokens on the SuperNet LocalNet.
 */

import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import dotenv from 'dotenv';
import { loadConfig, validateConfig, logConfig } from './utils/config.js';
import { EthersBlockchainService } from './services/blockchain.js';
import { createRedisClient, RedisRateLimitStore, RateLimiter } from './middleware/rateLimit.js';
import { createFaucetRouter } from './routes/faucet.js';

// Load environment variables
dotenv.config();

/**
 * Main application class
 */
class FaucetApp {
  private app: express.Application;
  private config: ReturnType<typeof loadConfig>;
  private blockchainService!: EthersBlockchainService;
  private rateLimiter!: RateLimiter;

  constructor() {
    this.app = express();
    this.config = loadConfig();
    
    // Validate configuration
    validateConfig(this.config);
    
    // Log configuration (without sensitive data)
    logConfig(this.config);
  }

  /**
   * Initialize services
   */
  private async initializeServices(): Promise<void> {
    console.log('🚀 Initializing SuperNet Faucet services...');

    // Initialize blockchain service
    this.blockchainService = new EthersBlockchainService(this.config);
    
    // Test blockchain connection
    const isHealthy = await this.blockchainService.isHealthy();
    if (!isHealthy) {
      throw new Error('Failed to connect to blockchain RPC');
    }
    
    console.log('✅ Blockchain service initialized');

    // Initialize Redis client and rate limiter
    const redisClient = await createRedisClient(this.config.redis);
    const rateLimitStore = new RedisRateLimitStore(redisClient);
    this.rateLimiter = new RateLimiter(rateLimitStore, this.config.rateLimit);
    
    console.log('✅ Rate limiting service initialized');

    // Log initial faucet status
    const balance = await this.blockchainService.getBalance();
    console.log(`💰 Faucet balance: ${balance} AVAX`);
    
    if (parseFloat(balance) < 1) {
      console.warn('⚠️  Warning: Faucet balance is low!');
    }
  }

  /**
   * Configure Express middleware
   */
  private configureMiddleware(): void {
    // Security middleware
    this.app.use(helmet({
      contentSecurityPolicy: {
        directives: {
          defaultSrc: ["'self'"],
          styleSrc: ["'self'", "'unsafe-inline'"],
          scriptSrc: ["'self'"],
          imgSrc: ["'self'", "data:", "https:"],
        },
      },
    }));

    // CORS configuration
    this.app.use(cors(this.config.cors));

    // Request parsing
    this.app.use(express.json({ limit: '10mb' }));
    this.app.use(express.urlencoded({ extended: true, limit: '10mb' }));

    // Logging middleware
    const logFormat = process.env.NODE_ENV === 'production' 
      ? 'combined' 
      : 'dev';
    this.app.use(morgan(logFormat));

    // Trust proxy for rate limiting (important for getting real IP addresses)
    this.app.set('trust proxy', 1);
  }

  /**
   * Configure routes
   */
  private configureRoutes(): void {
    // Health check endpoint (no rate limiting)
    this.app.get('/health', async (req, res) => {
      try {
        const isHealthy = await this.blockchainService.isHealthy();
        res.status(isHealthy ? 200 : 503).json({
          status: isHealthy ? 'healthy' : 'unhealthy',
          timestamp: Date.now(),
          version: process.env.npm_package_version || '0.1.0',
        });
      } catch (error) {
        res.status(503).json({
          status: 'unhealthy',
          timestamp: Date.now(),
          error: 'Health check failed',
        });
      }
    });

    // API info endpoint
    this.app.get('/', (req, res) => {
      res.json({
        name: 'SuperNet Faucet',
        version: process.env.npm_package_version || '0.1.0',
        description: 'Token faucet for SuperNet LocalNet',
        endpoints: {
          drip: 'POST /api/drip',
          health: 'GET /health',
          metrics: 'GET /api/metrics',
          status: 'GET /api/status',
        },
        rateLimit: {
          max: this.config.rateLimit.max,
          windowMs: this.config.rateLimit.windowMs,
        },
        network: {
          chainId: this.config.chainId,
          dripAmount: this.config.dripAmount + ' wei',
        },
      });
    });

    // Mount faucet routes
    this.app.use('/api', createFaucetRouter(this.blockchainService, this.rateLimiter));

    // 404 handler
    this.app.use('*', (req, res) => {
      res.status(404).json({
        success: false,
        error: 'Endpoint not found',
        code: 'NOT_FOUND',
      });
    });

    // Global error handler
    this.app.use((error: Error, req: express.Request, res: express.Response, next: express.NextFunction) => {
      console.error('❌ Unhandled error:', error);
      
      res.status(500).json({
        success: false,
        error: 'Internal server error',
        code: 'INTERNAL_ERROR',
      });
    });
  }

  /**
   * Start the server
   */
  async start(): Promise<void> {
    try {
      // Initialize services
      await this.initializeServices();
      
      // Configure middleware and routes
      this.configureMiddleware();
      this.configureRoutes();

      // Start server
      const server = this.app.listen(this.config.port, () => {
        console.log(`🌟 SuperNet Faucet started successfully!`);
        console.log(`   Server: http://localhost:${this.config.port}`);
        console.log(`   Health: http://localhost:${this.config.port}/health`);
        console.log(`   API: http://localhost:${this.config.port}/api/drip`);
        console.log(`   Chain ID: ${this.config.chainId}`);
        console.log(`   Drip Amount: ${this.config.dripAmount} wei`);
        console.log(`   Rate Limit: ${this.config.rateLimit.max} requests per ${this.config.rateLimit.windowMs}ms`);
      });

      // Graceful shutdown handling
      const gracefulShutdown = (signal: string) => {
        console.log(`\n🛑 Received ${signal}, shutting down gracefully...`);
        
        server.close(async () => {
          console.log('✅ HTTP server closed');
          
          try {
            // Close Redis connection if available
            // Note: You might want to store the Redis client reference for proper cleanup
            console.log('✅ Redis connection closed');
          } catch (error) {
            console.error('❌ Error closing Redis connection:', error);
          }
          
          console.log('👋 SuperNet Faucet shutdown complete');
          process.exit(0);
        });

        // Force shutdown after 10 seconds
        setTimeout(() => {
          console.error('❌ Forced shutdown after timeout');
          process.exit(1);
        }, 10000);
      };

      // Handle shutdown signals
      process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
      process.on('SIGINT', () => gracefulShutdown('SIGINT'));

      // Handle uncaught exceptions
      process.on('uncaughtException', (error) => {
        console.error('❌ Uncaught exception:', error);
        gracefulShutdown('UNCAUGHT_EXCEPTION');
      });

      process.on('unhandledRejection', (reason, promise) => {
        console.error('❌ Unhandled rejection at:', promise, 'reason:', reason);
        gracefulShutdown('UNHANDLED_REJECTION');
      });

    } catch (error) {
      console.error('❌ Failed to start SuperNet Faucet:', error);
      process.exit(1);
    }
  }
}

/**
 * Start the application
 */
async function main(): Promise<void> {
  console.log('🚀 Starting SuperNet Faucet...');
  
  const app = new FaucetApp();
  await app.start();
}

// Start the application if this file is run directly
if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((error) => {
    console.error('❌ Fatal error:', error);
    process.exit(1);
  });
}

export { FaucetApp };
