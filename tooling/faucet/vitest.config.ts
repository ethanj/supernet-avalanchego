/**
 * @fileoverview Vitest configuration for SuperNet Faucet
 * 
 * Configuration for running unit and integration tests with proper
 * TypeScript support and test environment setup.
 */

import { defineConfig } from 'vitest/config';
import { resolve } from 'path';

export default defineConfig({
  test: {
    // Test environment
    environment: 'node',
    
    // Test files pattern
    include: ['src/tests/**/*.test.ts'],
    exclude: ['node_modules', 'dist', 'build'],
    
    // Global test setup
    globals: true,
    
    // Coverage configuration
    coverage: {
      provider: 'v8',
      reporter: ['text', 'json', 'html'],
      exclude: [
        'node_modules/',
        'src/tests/',
        'dist/',
        'build/',
        '**/*.d.ts',
        '**/*.config.*',
        '**/index.ts', // Entry point, tested via integration
      ],
      thresholds: {
        global: {
          branches: 80,
          functions: 80,
          lines: 80,
          statements: 80,
        },
      },
    },
    
    // Test timeout
    testTimeout: 10000,
    hookTimeout: 10000,
    
    // Setup files
    setupFiles: ['src/tests/setup.ts'],
    
    // Reporter configuration
    reporter: ['verbose', 'json'],
    outputFile: {
      json: './test-results.json',
    },
    
    // Retry configuration
    retry: 2,
    
    // Pool configuration for better performance
    pool: 'threads',
    poolOptions: {
      threads: {
        singleThread: false,
        minThreads: 1,
        maxThreads: 4,
      },
    },
  },
  
  // Resolve configuration
  resolve: {
    alias: {
      '@': resolve(__dirname, './src'),
    },
  },
  
  // Define configuration for environment variables
  define: {
    'process.env.NODE_ENV': '"test"',
  },
});
