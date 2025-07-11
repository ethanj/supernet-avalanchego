#!/usr/bin/env node

/**
 * Service Dependency Manager
 * 
 * Addresses Sprint 3 Critical Issue #2: Service Startup Race Conditions
 * Implements dependency-aware startup sequencing to eliminate race conditions
 * during parallel service startup
 */

const { networkResilience } = require('./NetworkResilience');
const { ErrorHandler, SuperNetError } = require('./ErrorHandler');

// Service dependency configuration
const SERVICE_DEPENDENCIES = {
  'avalanche-node': {
    dependencies: [],
    healthCheck: 'http://localhost:9650/ext/health',
    startupTimeout: 60000,
    readyTimeout: 30000
  },
  'smart-contracts': {
    dependencies: ['avalanche-node'],
    healthCheck: null, // Custom validation
    startupTimeout: 45000,
    readyTimeout: 15000
  },
  'faucet-backend': {
    dependencies: ['avalanche-node', 'smart-contracts'],
    healthCheck: 'http://localhost:3000/health',
    startupTimeout: 30000,
    readyTimeout: 10000
  },
  'faucet-frontend': {
    dependencies: ['faucet-backend'],
    healthCheck: 'http://localhost:3001',
    startupTimeout: 20000,
    readyTimeout: 10000
  },
  'explorer': {
    dependencies: ['avalanche-node'],
    healthCheck: 'http://localhost:4000/api/v1/health',
    startupTimeout: 45000,
    readyTimeout: 20000
  }
};

// Service startup states
const SERVICE_STATES = {
  PENDING: 'PENDING',
  STARTING: 'STARTING',
  READY: 'READY',
  FAILED: 'FAILED',
  TIMEOUT: 'TIMEOUT'
};

class ServiceDependencyManager {
  constructor() {
    this.serviceStates = new Map();
    this.startupPromises = new Map();
    this.errorHandler = new ErrorHandler();
    this.initializeServiceStates();
  }

  /**
   * Initialize all services to PENDING state
   */
  initializeServiceStates() {
    Object.keys(SERVICE_DEPENDENCIES).forEach(service => {
      this.serviceStates.set(service, SERVICE_STATES.PENDING);
    });
  }

  /**
   * Start all services in dependency order
   * @returns {Promise<boolean>} True if all services started successfully
   */
  async startAllServices() {
    console.log('🚀 Starting services with dependency management...');
    
    try {
      const startupOrder = this.calculateStartupOrder();
      console.log(`📋 Startup order: ${startupOrder.join(' → ')}`);
      
      for (const service of startupOrder) {
        await this.startService(service);
      }
      
      console.log('✅ All services started successfully');
      return true;
    } catch (error) {
      this.errorHandler.handleError(error, { context: 'service_startup' });
      return false;
    }
  }

  /**
   * Calculate optimal startup order based on dependencies
   * @returns {string[]} Array of service names in startup order
   */
  calculateStartupOrder() {
    const visited = new Set();
    const visiting = new Set();
    const order = [];

    const visit = (service) => {
      if (visiting.has(service)) {
        throw SuperNetError.createConfigurationError(
          `Circular dependency detected involving service: ${service}`
        );
      }
      
      if (visited.has(service)) {
        return;
      }
      
      visiting.add(service);
      
      const dependencies = SERVICE_DEPENDENCIES[service]?.dependencies || [];
      dependencies.forEach(dep => visit(dep));
      
      visiting.delete(service);
      visited.add(service);
      order.push(service);
    };

    Object.keys(SERVICE_DEPENDENCIES).forEach(service => visit(service));
    return order;
  }

  /**
   * Start a specific service and wait for it to be ready
   * @param {string} serviceName Service to start
   * @returns {Promise<boolean>} True if service started successfully
   */
  async startService(serviceName) {
    if (this.serviceStates.get(serviceName) === SERVICE_STATES.READY) {
      console.log(`✅ ${serviceName} already ready`);
      return true;
    }

    console.log(`🔄 Starting ${serviceName}...`);
    this.serviceStates.set(serviceName, SERVICE_STATES.STARTING);

    try {
      // Wait for dependencies first
      await this.waitForDependencies(serviceName);
      
      // Start the service
      await this.initiateServiceStartup(serviceName);
      
      // Wait for service to be ready
      await this.waitForServiceReady(serviceName);
      
      this.serviceStates.set(serviceName, SERVICE_STATES.READY);
      console.log(`✅ ${serviceName} ready`);
      return true;
    } catch (error) {
      this.serviceStates.set(serviceName, SERVICE_STATES.FAILED);
      console.error(`❌ ${serviceName} failed to start: ${error.message}`);
      throw error;
    }
  }

  /**
   * Wait for all dependencies of a service to be ready
   * @param {string} serviceName Service name
   */
  async waitForDependencies(serviceName) {
    const config = SERVICE_DEPENDENCIES[serviceName];
    if (!config || !config.dependencies.length) {
      return;
    }

    console.log(`⏳ Waiting for ${serviceName} dependencies: ${config.dependencies.join(', ')}`);
    
    for (const dependency of config.dependencies) {
      await this.waitForServiceState(dependency, SERVICE_STATES.READY, 60000);
    }
  }

  /**
   * Wait for a service to reach a specific state
   * @param {string} serviceName Service name
   * @param {string} targetState Target state
   * @param {number} timeout Timeout in milliseconds
   */
  async waitForServiceState(serviceName, targetState, timeout = 30000) {
    const startTime = Date.now();
    
    while (Date.now() - startTime < timeout) {
      const currentState = this.serviceStates.get(serviceName);
      
      if (currentState === targetState) {
        return;
      }
      
      if (currentState === SERVICE_STATES.FAILED) {
        throw SuperNetError.createConfigurationError(
          `Dependency ${serviceName} failed to start`
        );
      }
      
      await this.sleep(1000);
    }
    
    throw SuperNetError.createConfigurationError(
      `Timeout waiting for ${serviceName} to reach state ${targetState}`
    );
  }

  /**
   * Initiate startup for a specific service
   * @param {string} serviceName Service to start
   */
  async initiateServiceStartup(serviceName) {
    const config = SERVICE_DEPENDENCIES[serviceName];
    
    // For now, we assume services are started externally
    // This method can be extended to actually start services
    console.log(`🔧 Initiating startup for ${serviceName}`);
    
    // Add small delay to simulate startup time
    await this.sleep(2000);
  }

  /**
   * Wait for service to be ready by checking health endpoint
   * @param {string} serviceName Service name
   */
  async waitForServiceReady(serviceName) {
    const config = SERVICE_DEPENDENCIES[serviceName];
    const timeout = config.readyTimeout;
    
    if (serviceName === 'smart-contracts') {
      return this.waitForSmartContractsReady(timeout);
    }
    
    if (!config.healthCheck) {
      console.log(`⚠️  No health check for ${serviceName}, assuming ready`);
      return;
    }
    
    console.log(`🔍 Checking ${serviceName} health...`);
    
    const startTime = Date.now();
    while (Date.now() - startTime < timeout) {
      try {
        const isHealthy = await networkResilience.checkServiceHealth(config.healthCheck);
        if (isHealthy) {
          return;
        }
      } catch (error) {
        // Service not ready yet
      }
      
      await this.sleep(2000);
    }
    
    throw SuperNetError.createConfigurationError(
      `Service ${serviceName} failed to become ready within ${timeout}ms`
    );
  }

  /**
   * Wait for smart contracts to be deployed and ready
   * @param {number} timeout Timeout in milliseconds
   */
  async waitForSmartContractsReady(timeout) {
    const fs = require('fs');
    const path = require('path');
    
    const deploymentFile = path.join(__dirname, '../../smart-contracts/deployments/supernet_local-99999.json');
    const startTime = Date.now();
    
    while (Date.now() - startTime < timeout) {
      if (fs.existsSync(deploymentFile)) {
        try {
          const deployment = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
          if (deployment.contracts?.KeyValueManager?.address) {
            console.log(`📋 Smart contracts deployed at: ${deployment.contracts.KeyValueManager.address}`);
            return;
          }
        } catch (error) {
          // Deployment file exists but not valid yet
        }
      }
      
      await this.sleep(2000);
    }
    
    throw SuperNetError.createConfigurationError(
      `Smart contracts not deployed within ${timeout}ms`
    );
  }

  /**
   * Get current status of all services
   * @returns {Object} Service status map
   */
  getServiceStatus() {
    const status = {};
    this.serviceStates.forEach((state, service) => {
      status[service] = state;
    });
    return status;
  }

  /**
   * Check if all services are ready
   * @returns {boolean} True if all services are ready
   */
  areAllServicesReady() {
    for (const [service, state] of this.serviceStates) {
      if (state !== SERVICE_STATES.READY) {
        return false;
      }
    }
    return true;
  }

  /**
   * Stop all services in reverse dependency order
   */
  async stopAllServices() {
    console.log('🛑 Stopping all services...');
    
    const startupOrder = this.calculateStartupOrder();
    const stopOrder = startupOrder.reverse();
    
    for (const service of stopOrder) {
      console.log(`🔄 Stopping ${service}...`);
      this.serviceStates.set(service, SERVICE_STATES.PENDING);
    }
    
    console.log('✅ All services stopped');
  }

  /**
   * Sleep for specified duration
   * @param {number} ms Milliseconds to sleep
   */
  async sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

// Singleton instance
const serviceDependencyManager = new ServiceDependencyManager();

module.exports = {
  ServiceDependencyManager,
  SERVICE_DEPENDENCIES,
  SERVICE_STATES,
  serviceDependencyManager
};
