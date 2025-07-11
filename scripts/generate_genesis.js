#!/usr/bin/env node

/**
 * SuperNet Genesis Configuration Generator
 *
 * This script generates genesis configuration files for different environments:
 * - localnet: Local development with pre-funded accounts
 * - testnet: Test network configuration
 * - mainnet: Production network configuration
 */

const fs = require('fs');
const path = require('path');
const { ethers } = require('ethers');

// Configuration templates
const ENVIRONMENTS = {
  localnet: {
    chainId: 99999,
    targetBlockRate: 2,
    gasLimit: 15000000,
    minBaseFee: 25000000000,
    preFundedAccounts: [
      '0xa8f596963196dc5ce5b570db1ede72b9b8e8a8fd',
      '0x7d44d0da5c738f17185d9df267fba8ad761e4ee0',
      '0x1dafb7f256bb162e156637ee3e41f1330257781e',
      '0x2a99532de4e067a9442cc30f38f9c0cf8f599e7d',
      '0x5caeacbf8fb05ed8a8809691985867e917470687'
    ],
    preFundAmount: '0x21e19e0c9bab2400000' // 10000 AVAX
  },
  testnet: {
    chainId: 100000,
    targetBlockRate: 2,
    gasLimit: 12000000,
    minBaseFee: 50000000000,
    preFundedAccounts: [],
    preFundAmount: '0x0'
  },
  mainnet: {
    chainId: 100001,
    targetBlockRate: 2,
    gasLimit: 10000000,
    minBaseFee: 100000000000,
    preFundedAccounts: [],
    preFundAmount: '0x0'
  }
};

const KV_PRECOMPILE_CONFIG = {
  address: '0x0300000000000000000000000000000000000001',
  blockTimestamp: 0,
  disable: false,
  gasSchedule: {
    set: 20000,
    get: 5000,
    delete: 15000,
    exists: 3000,
    keys: 10000
  }
};

class GenesisGenerator {
  constructor(environment = 'localnet') {
    this.environment = environment;
    this.config = ENVIRONMENTS[environment];

    if (!this.config) {
      throw new Error(`Unknown environment: ${environment}`);
    }

    console.log(`🏗️  Generating genesis for environment: ${environment}`);
  }

  /**
   * Generate C-Chain genesis configuration
   */
  generateCChainGenesis() {
    const timestamp = Math.floor(Date.now() / 1000);

    // Create allocations
    const alloc = {};
    this.config.preFundedAccounts.forEach(address => {
      alloc[address] = {
        balance: this.config.preFundAmount
      };
    });

    const genesis = {
      config: {
        chainId: this.config.chainId,
        homesteadBlock: 0,
        eip150Block: 0,
        eip150Hash: "0x0000000000000000000000000000000000000000000000000000000000000000",
        eip155Block: 0,
        eip158Block: 0,
        byzantiumBlock: 0,
        constantinopleBlock: 0,
        petersburgBlock: 0,
        istanbulBlock: 0,
        muirGlacierBlock: 0,
        subnetEVMTimestamp: 0,
        feeConfig: {
          gasLimit: this.config.gasLimit,
          targetBlockRate: this.config.targetBlockRate,
          minBaseFee: this.config.minBaseFee,
          targetGas: this.config.gasLimit,
          baseFeeChangeDenominator: 36,
          minBlockGasCost: 0,
          maxBlockGasCost: 1000000,
          blockGasCostStep: 200000
        },
        genesisPrecompiles: {
          [KV_PRECOMPILE_CONFIG.address]: {
            blockTimestamp: KV_PRECOMPILE_CONFIG.blockTimestamp,
            disable: KV_PRECOMPILE_CONFIG.disable,
            gasSchedule: KV_PRECOMPILE_CONFIG.gasSchedule
          }
        }
      },
      nonce: "0x0",
      timestamp: `0x${timestamp.toString(16)}`,
      extraData: "0x00",
      gasLimit: `0x${this.config.gasLimit.toString(16)}`,
      difficulty: "0x0",
      mixHash: "0x0000000000000000000000000000000000000000000000000000000000000000",
      coinbase: "0x0000000000000000000000000000000000000000",
      alloc: alloc,
      airdropHash: "0x0000000000000000000000000000000000000000000000000000000000000000",
      airdropAmount: null,
      number: "0x0",
      gasUsed: "0x0",
      parentHash: "0x0000000000000000000000000000000000000000000000000000000000000000"
    };

    return genesis;
  }

  /**
   * Generate network configuration
   */
  generateNetworkConfig() {
    return {
      network: {
        name: `SuperNet ${this.environment}`,
        chainId: this.config.chainId,
        environment: this.environment,
        consensus: "subnet-evm",
        features: {
          kvPrecompile: true,
          customGasSchedule: true
        }
      },
      rpc: {
        endpoints: this.environment === 'localnet' ? [
          "http://localhost:9650/ext/bc/C/rpc"
        ] : [],
        wsEndpoints: this.environment === 'localnet' ? [
          "ws://localhost:9650/ext/bc/C/ws"
        ] : []
      },
      explorer: {
        enabled: true,
        url: this.environment === 'localnet' ? "http://localhost:4000" : ""
      },
      faucet: {
        enabled: this.environment !== 'mainnet',
        url: this.environment === 'localnet' ? "http://localhost:3000" : ""
      }
    };
  }

  /**
   * Generate validators configuration
   */
  generateValidatorsConfig() {
    const validators = {
      validators: [],
      delegators: [],
      minValidatorStake: "2000000000000000000000", // 2000 AVAX
      maxValidatorStake: "3000000000000000000000000", // 3M AVAX
      minDelegatorStake: "25000000000000000000", // 25 AVAX
      minDelegationFee: 20000, // 2%
      maxValidationPeriod: 365 * 24 * 3600, // 1 year
      maxDelegationPeriod: 365 * 24 * 3600, // 1 year
      minStakeDuration: 24 * 3600, // 1 day
      maxStakeDuration: 365 * 24 * 3600, // 1 year
      rewardConfig: {
        maxConsumptionRate: 120000,
        minConsumptionRate: 100000,
        mintingPeriod: 365 * 24 * 3600,
        supplyCap: 720000000000000000000000000 // 720M AVAX
      }
    };

    return validators;
  }

  /**
   * Generate all configuration files
   */
  async generate(outputDir = null) {
    const baseDir = outputDir || path.join(__dirname, '..', 'genesis');
    const envDir = path.join(baseDir, this.environment);

    // Create environment directory
    if (!fs.existsSync(envDir)) {
      fs.mkdirSync(envDir, { recursive: true });
    }

    console.log(`📁 Output directory: ${envDir}`);

    // Generate configurations
    const cChainGenesis = this.generateCChainGenesis();
    const networkConfig = this.generateNetworkConfig();
    const validatorsConfig = this.generateValidatorsConfig();

    // Write files
    const files = [
      { name: 'c_chain_genesis.json', data: cChainGenesis },
      { name: 'network_config.json', data: networkConfig },
      { name: 'validators.json', data: validatorsConfig }
    ];

    files.forEach(file => {
      const filePath = path.join(envDir, file.name);
      fs.writeFileSync(filePath, JSON.stringify(file.data, null, 2));
      console.log(`✅ Generated: ${file.name}`);
    });

    // Generate summary
    const summary = {
      environment: this.environment,
      chainId: this.config.chainId,
      generated: new Date().toISOString(),
      files: files.map(f => f.name),
      precompiles: {
        kvStore: {
          address: KV_PRECOMPILE_CONFIG.address,
          enabled: !KV_PRECOMPILE_CONFIG.disable
        }
      },
      preFundedAccounts: this.config.preFundedAccounts.length,
      totalPreFunding: this.config.preFundedAccounts.length > 0 ?
        ethers.utils.formatEther(ethers.BigNumber.from(this.config.preFundAmount).mul(this.config.preFundedAccounts.length)) + ' AVAX' :
        '0 AVAX'
    };

    const summaryPath = path.join(envDir, 'genesis_summary.json');
    fs.writeFileSync(summaryPath, JSON.stringify(summary, null, 2));
    console.log(`📋 Generated: genesis_summary.json`);

    console.log('\n🎉 Genesis generation completed successfully!');
    console.log(`\n📊 Summary for ${this.environment}:`);
    console.log(`   Chain ID: ${summary.chainId}`);
    console.log(`   Pre-funded accounts: ${summary.preFundedAccounts}`);
    console.log(`   Total pre-funding: ${summary.totalPreFunding}`);
    console.log(`   KV Precompile: ${summary.precompiles.kvStore.enabled ? '✅ Enabled' : '❌ Disabled'}`);

    return envDir;
  }
}

/**
 * Main execution
 */
async function main() {
  const args = process.argv.slice(2);
  const environment = args[0] || 'localnet';
  const outputDir = args[1] || null;

  if (!ENVIRONMENTS[environment]) {
    console.error(`❌ Unknown environment: ${environment}`);
    console.error(`Available environments: ${Object.keys(ENVIRONMENTS).join(', ')}`);
    process.exit(1);
  }

  try {
    const generator = new GenesisGenerator(environment);
    await generator.generate(outputDir);
  } catch (error) {
    console.error(`❌ Genesis generation failed: ${error.message}`);
    process.exit(1);
  }
}

if (require.main === module) {
  main();
}
