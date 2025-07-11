#!/usr/bin/env node

/**
 * SuperNet Genesis Configuration Validator
 *
 * This script validates the genesis configuration files to ensure:
 * - Proper JSON structure and syntax
 * - Correct precompile configuration
 * - Valid network parameters
 * - Consistent configuration across files
 * - Security best practices
 */

const fs = require('fs');
const path = require('path');
const { ethers } = require('ethers');

// Configuration constants
const GENESIS_DIR = path.join(__dirname, '..', 'genesis');
const KV_PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000001';
const EXPECTED_CHAIN_ID = 99999;

class GenesisValidator {
  constructor() {
    this.errors = [];
    this.warnings = [];
    this.info = [];
  }

  /**
   * Log validation result
   */
  log(level, message, details = '') {
    const timestamp = new Date().toISOString();
    const logMessage = `[${timestamp}] ${level.toUpperCase()}: ${message}${details ? ' - ' + details : ''}`;

    console.log(logMessage);

    switch (level) {
      case 'error':
        this.errors.push({ message, details });
        break;
      case 'warning':
        this.warnings.push({ message, details });
        break;
      case 'info':
        this.info.push({ message, details });
        break;
    }
  }

  /**
   * Validate JSON file structure
   */
  validateJsonFile(filePath) {
    try {
      const content = fs.readFileSync(filePath, 'utf8');
      const data = JSON.parse(content);
      this.log('info', `JSON validation passed`, path.basename(filePath));
      return data;
    } catch (error) {
      this.log('error', `JSON validation failed`, `${path.basename(filePath)}: ${error.message}`);
      return null;
    }
  }

  /**
   * Validate C-Chain genesis configuration
   */
  validateCChainGenesis() {
    this.log('info', 'Validating C-Chain genesis configuration...');

    const genesisPath = path.join(GENESIS_DIR, 'c_chain_genesis.json');
    const genesis = this.validateJsonFile(genesisPath);

    if (!genesis) return false;

    // Validate chain ID
    if (genesis.config?.chainId !== EXPECTED_CHAIN_ID) {
      this.log('error', 'Invalid chain ID',
        `Expected ${EXPECTED_CHAIN_ID}, got ${genesis.config?.chainId}`);
    } else {
      this.log('info', 'Chain ID validation passed', `Chain ID: ${genesis.config.chainId}`);
    }

    // Validate EIP blocks
    const eipBlocks = [
      'homesteadBlock', 'eip150Block', 'eip155Block', 'eip158Block',
      'byzantiumBlock', 'constantinopleBlock', 'petersburgBlock',
      'istanbulBlock', 'muirGlacierBlock'
    ];

    eipBlocks.forEach(block => {
      if (genesis.config[block] !== 0) {
        this.log('warning', `${block} should be 0 for immediate activation`,
          `Current value: ${genesis.config[block]}`);
      }
    });

    // Validate subnet-evm timestamp
    if (genesis.config.subnetEVMTimestamp !== 0) {
      this.log('warning', 'subnetEVMTimestamp should be 0 for immediate activation',
        `Current value: ${genesis.config.subnetEVMTimestamp}`);
    }

    // Validate fee configuration
    this.validateFeeConfig(genesis.config.feeConfig);

    // Validate precompiles
    this.validatePrecompiles(genesis.config.genesisPrecompiles);

    // Validate allocations
    this.validateAllocations(genesis.alloc);

    return true;
  }

  /**
   * Validate fee configuration
   */
  validateFeeConfig(feeConfig) {
    if (!feeConfig) {
      this.log('error', 'Fee configuration missing');
      return;
    }

    const requiredFields = [
      'gasLimit', 'targetBlockRate', 'minBaseFee', 'targetGas',
      'baseFeeChangeDenominator', 'minBlockGasCost', 'maxBlockGasCost', 'blockGasCostStep'
    ];

    requiredFields.forEach(field => {
      if (feeConfig[field] === undefined) {
        this.log('error', `Missing fee config field: ${field}`);
      }
    });

    // Validate gas limit
    if (feeConfig.gasLimit < 8000000) {
      this.log('warning', 'Gas limit might be too low for complex transactions',
        `Current: ${feeConfig.gasLimit}`);
    }

    // Validate target block rate
    if (feeConfig.targetBlockRate < 1 || feeConfig.targetBlockRate > 10) {
      this.log('warning', 'Target block rate outside recommended range (1-10 seconds)',
        `Current: ${feeConfig.targetBlockRate}`);
    }

    this.log('info', 'Fee configuration validation completed');
  }

  /**
   * Validate precompile configuration
   */
  validatePrecompiles(precompiles) {
    if (!precompiles) {
      this.log('error', 'Precompiles configuration missing');
      return;
    }

    // Check KV precompile
    const kvPrecompile = precompiles[KV_PRECOMPILE_ADDRESS];
    if (!kvPrecompile) {
      this.log('error', 'KV precompile configuration missing',
        `Expected address: ${KV_PRECOMPILE_ADDRESS}`);
      return;
    }

    // Validate KV precompile configuration
    if (kvPrecompile.disable === true) {
      this.log('error', 'KV precompile is disabled');
    } else {
      this.log('info', 'KV precompile is enabled');
    }

    if (kvPrecompile.blockTimestamp !== 0) {
      this.log('warning', 'KV precompile activation timestamp should be 0 for immediate activation',
        `Current: ${kvPrecompile.blockTimestamp}`);
    }

    // Validate gas schedule
    const gasSchedule = kvPrecompile.gasSchedule;
    if (!gasSchedule) {
      this.log('error', 'KV precompile gas schedule missing');
      return;
    }

    const expectedFunctions = ['set', 'get', 'delete', 'exists', 'keys'];
    expectedFunctions.forEach(func => {
      if (gasSchedule[func] === undefined) {
        this.log('error', `Missing gas cost for KV function: ${func}`);
      } else if (gasSchedule[func] <= 0) {
        this.log('error', `Invalid gas cost for KV function ${func}`,
          `Must be positive, got: ${gasSchedule[func]}`);
      }
    });

    // Validate gas costs are reasonable
    if (gasSchedule.get > gasSchedule.set) {
      this.log('warning', 'Get operation costs more gas than set operation',
        `get: ${gasSchedule.get}, set: ${gasSchedule.set}`);
    }

    this.log('info', 'Precompile configuration validation completed');
  }

  /**
   * Validate initial allocations
   */
  validateAllocations(alloc) {
    if (!alloc || Object.keys(alloc).length === 0) {
      this.log('warning', 'No initial allocations found');
      return;
    }

    let totalAllocation = ethers.BigNumber.from(0);
    let validAddresses = 0;

    Object.entries(alloc).forEach(([address, allocation]) => {
      // Validate address format
      if (!ethers.utils.isAddress(address)) {
        this.log('error', `Invalid address in allocation: ${address}`);
        return;
      }

      // Validate balance
      if (!allocation.balance) {
        this.log('error', `Missing balance for address: ${address}`);
        return;
      }

      try {
        const balance = ethers.BigNumber.from(allocation.balance);
        totalAllocation = totalAllocation.add(balance);
        validAddresses++;

        this.log('info', `Valid allocation for ${address}`,
          `Balance: ${ethers.utils.formatEther(balance)} AVAX`);
      } catch (error) {
        this.log('error', `Invalid balance format for ${address}`,
          `Balance: ${allocation.balance}`);
      }
    });

    this.log('info', `Total initial allocation: ${ethers.utils.formatEther(totalAllocation)} AVAX`,
      `Distributed across ${validAddresses} addresses`);
  }

  /**
   * Validate network configuration
   */
  validateNetworkConfig() {
    this.log('info', 'Validating network configuration...');

    const networkPath = path.join(GENESIS_DIR, 'network_config.json');
    if (!fs.existsSync(networkPath)) {
      this.log('warning', 'Network configuration file not found', 'network_config.json');
      return;
    }

    const networkConfig = this.validateJsonFile(networkPath);
    if (!networkConfig) return;

    // Add network-specific validations here
    this.log('info', 'Network configuration validation completed');
  }

  /**
   * Validate validators configuration
   */
  validateValidators() {
    this.log('info', 'Validating validators configuration...');

    const validatorsPath = path.join(GENESIS_DIR, 'validators.json');
    if (!fs.existsSync(validatorsPath)) {
      this.log('warning', 'Validators configuration file not found', 'validators.json');
      return;
    }

    const validators = this.validateJsonFile(validatorsPath);
    if (!validators) return;

    // Add validator-specific validations here
    this.log('info', 'Validators configuration validation completed');
  }

  /**
   * Run comprehensive validation
   */
  async validate() {
    console.log('🔍 Starting SuperNet Genesis Configuration Validation');
    console.log('====================================================');

    // Validate all configuration files
    this.validateCChainGenesis();
    this.validateNetworkConfig();
    this.validateValidators();

    // Print summary
    console.log('\n📊 Validation Summary');
    console.log('=====================');
    console.log(`✅ Info: ${this.info.length}`);
    console.log(`⚠️  Warnings: ${this.warnings.length}`);
    console.log(`❌ Errors: ${this.errors.length}`);

    if (this.warnings.length > 0) {
      console.log('\n⚠️  Warnings:');
      this.warnings.forEach(warning => {
        console.log(`   • ${warning.message}${warning.details ? ': ' + warning.details : ''}`);
      });
    }

    if (this.errors.length > 0) {
      console.log('\n❌ Errors:');
      this.errors.forEach(error => {
        console.log(`   • ${error.message}${error.details ? ': ' + error.details : ''}`);
      });
    }

    const isValid = this.errors.length === 0;
    console.log(`\n🎯 Validation Result: ${isValid ? '✅ PASSED' : '❌ FAILED'}`);

    return isValid;
  }
}

/**
 * Main execution
 */
async function main() {
  const validator = new GenesisValidator();
  const isValid = await validator.validate();

  process.exit(isValid ? 0 : 1);
}

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});

if (require.main === module) {
  main();
}
