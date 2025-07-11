#!/usr/bin/env node

/**
 * SuperNet Sprint 3 - Technical Deep Dive Demo
 * 
 * Demonstrates advanced technical features including smart contract
 * architecture, precompile integration, and performance characteristics
 * Duration: 10 minutes
 * Audience: Engineering teams
 */

const { ethers } = require('ethers');
const { RobustContractWrapper } = require('../../utils/RobustContractWrapper');
const SmartContractPerformanceTester = require('../../performance/SmartContractPerformanceTester');
const PrecompilePerformanceTester = require('../../performance/PrecompilePerformanceTester');

// Demo configuration
const DEMO_CONFIG = {
  rpc: 'http://localhost:9650/ext/bc/C/rpc',
  kvPrecompile: '0x0300000000000000000000000000000000000001',
  testPrivateKey: '0x56289e99c94b6912bfc12adc093c9b51124f0dc54ac7a766b2bc5ccf558d8027'
};

// Smart contract ABI
const KEY_VALUE_MANAGER_ABI = [
  'function set(bytes32 key, bytes value) external',
  'function get(bytes32 key) external view returns (bytes)',
  'function exists(bytes32 key) external view returns (bool)',
  'function deleteKey(bytes32 key) external',
  'function getAllKeys() external view returns (bytes32[])',
  'function batchSet((bytes32,bytes)[] pairs) external returns ((bool,bytes32,string)[])',
  'function version() external view returns (string)',
  'function hasRole(bytes32 role, address account) external view returns (bool)',
  'function WRITER_ROLE() external view returns (bytes32)'
];

class TechnicalDeepDiveDemo {
  constructor() {
    this.contractAddress = null;
    this.performanceMetrics = {};
    this.technicalDetails = [];
  }

  /**
   * Log technical detail with timestamp
   */
  logTechnical(section, detail, data = null) {
    const timestamp = new Date().toLocaleTimeString();
    console.log(`🔧 [${timestamp}] ${section}: ${detail}`);
    
    if (data) {
      console.log(`   📊 Data: ${JSON.stringify(data, null, 2)}`);
    }
    
    this.technicalDetails.push({ section, detail, data, timestamp });
  }

  /**
   * Load deployed contract address
   */
  async loadContractAddress() {
    try {
      const fs = require('fs');
      const path = require('path');
      
      const deploymentFile = path.join(__dirname, '../../../smart-contracts/deployments/supernet_local-99999.json');
      if (fs.existsSync(deploymentFile)) {
        const deployment = JSON.parse(fs.readFileSync(deploymentFile, 'utf8'));
        this.contractAddress = deployment.contracts?.KeyValueManager?.address;
        return !!this.contractAddress;
      }
      return false;
    } catch (error) {
      console.error('Failed to load contract address:', error.message);
      return false;
    }
  }

  /**
   * Demo Section 1: Architecture Overview
   */
  async section1_architectureOverview() {
    console.log('\n🏗️  Section 1: Architecture Overview');
    console.log('===================================');
    
    this.logTechnical('Architecture', 'SuperNet consists of multiple integrated layers');
    
    // Show the architecture components
    const architecture = {
      'Layer 1': 'Avalanche Subnet with KV Precompile',
      'Layer 2': 'Smart Contract Wrapper (KeyValueManager)',
      'Layer 3': 'Application Services (Faucet, Explorer)',
      'Layer 4': 'Developer Tools (Hardhat, Foundry, Testing)'
    };
    
    this.logTechnical('Components', 'System architecture layers', architecture);
    
    // Load and display contract information
    if (await this.loadContractAddress()) {
      this.logTechnical('Smart Contract', `Deployed at ${this.contractAddress}`);
      
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const wallet = new ethers.Wallet(DEMO_CONFIG.testPrivateKey, provider);
      
      const contractWrapper = new RobustContractWrapper(
        this.contractAddress,
        KEY_VALUE_MANAGER_ABI,
        provider,
        wallet
      );
      
      // Get contract version and details
      try {
        const version = await contractWrapper.read('version', []);
        const writerRole = await contractWrapper.read('WRITER_ROLE', []);
        
        this.logTechnical('Contract Details', 'Smart contract information', {
          version,
          writerRole,
          address: this.contractAddress
        });
      } catch (error) {
        this.logTechnical('Contract Details', `Error reading contract: ${error.message}`);
      }
    }
    
    return true;
  }

  /**
   * Demo Section 2: Precompile Integration
   */
  async section2_precompileIntegration() {
    console.log('\n⚡ Section 2: Precompile Integration');
    console.log('===================================');
    
    this.logTechnical('Precompile', 'Demonstrating direct precompile access');
    
    try {
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const wallet = new ethers.Wallet(DEMO_CONFIG.testPrivateKey, provider);
      
      // Direct precompile interaction
      const kvPrecompile = new ethers.Contract(
        DEMO_CONFIG.kvPrecompile,
        [
          'function set(bytes32 key, bytes value) external returns (bool)',
          'function get(bytes32 key) external view returns (bytes)',
          'function exists(bytes32 key) external view returns (bool)'
        ],
        wallet
      );
      
      // Demonstrate direct precompile usage
      const directKey = ethers.keccak256(ethers.toUtf8Bytes('direct-precompile-demo'));
      const directValue = ethers.toUtf8Bytes('Direct precompile interaction');
      
      this.logTechnical('Direct Precompile', 'Setting value directly on precompile');
      const directTx = await kvPrecompile.set(directKey, directValue);
      const directReceipt = await directTx.wait();
      
      this.logTechnical('Direct Precompile', 'Transaction completed', {
        txHash: directReceipt.transactionHash,
        gasUsed: directReceipt.gasUsed.toString(),
        blockNumber: directReceipt.blockNumber
      });
      
      // Verify the value
      const retrievedValue = await kvPrecompile.get(directKey);
      const exists = await kvPrecompile.exists(directKey);
      
      this.logTechnical('Direct Precompile', 'Value verification', {
        retrieved: ethers.toUtf8String(retrievedValue),
        exists,
        keyHash: directKey
      });
      
      return true;
    } catch (error) {
      this.logTechnical('Precompile', `Error: ${error.message}`);
      return false;
    }
  }

  /**
   * Demo Section 3: Smart Contract Features
   */
  async section3_smartContractFeatures() {
    console.log('\n📋 Section 3: Smart Contract Features');
    console.log('=====================================');
    
    if (!this.contractAddress) {
      this.logTechnical('Smart Contract', 'Contract not available');
      return false;
    }
    
    try {
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const wallet = new ethers.Wallet(DEMO_CONFIG.testPrivateKey, provider);
      
      const contractWrapper = new RobustContractWrapper(
        this.contractAddress,
        KEY_VALUE_MANAGER_ABI,
        provider,
        wallet
      );
      
      // Demonstrate batch operations
      this.logTechnical('Batch Operations', 'Demonstrating batch set functionality');
      
      const batchPairs = [
        [ethers.keccak256(ethers.toUtf8Bytes('batch-key-1')), ethers.toUtf8Bytes('Batch value 1')],
        [ethers.keccak256(ethers.toUtf8Bytes('batch-key-2')), ethers.toUtf8Bytes('Batch value 2')],
        [ethers.keccak256(ethers.toUtf8Bytes('batch-key-3')), ethers.toUtf8Bytes('Batch value 3')]
      ];
      
      const batchStartTime = Date.now();
      const batchReceipt = await contractWrapper.write('batchSet', [batchPairs]);
      const batchDuration = Date.now() - batchStartTime;
      
      this.logTechnical('Batch Operations', 'Batch set completed', {
        pairs: batchPairs.length,
        duration: `${batchDuration}ms`,
        gasUsed: batchReceipt.gasUsed.toString(),
        gasPerOperation: Math.round(Number(batchReceipt.gasUsed) / batchPairs.length)
      });
      
      // Demonstrate access control
      this.logTechnical('Access Control', 'Checking role-based permissions');
      
      const writerRole = await contractWrapper.read('WRITER_ROLE', []);
      const hasWriterRole = await contractWrapper.read('hasRole', [writerRole, wallet.address]);
      
      this.logTechnical('Access Control', 'Role verification', {
        writerRole,
        userAddress: wallet.address,
        hasWriterRole
      });
      
      // Demonstrate key enumeration
      this.logTechnical('Key Management', 'Retrieving all stored keys');
      const allKeys = await contractWrapper.read('getAllKeys', []);
      
      this.logTechnical('Key Management', 'Key enumeration results', {
        totalKeys: allKeys.length,
        sampleKeys: allKeys.slice(0, 3).map(key => key)
      });
      
      return true;
    } catch (error) {
      this.logTechnical('Smart Contract', `Error: ${error.message}`);
      return false;
    }
  }

  /**
   * Demo Section 4: Performance Analysis
   */
  async section4_performanceAnalysis() {
    console.log('\n📊 Section 4: Performance Analysis');
    console.log('==================================');
    
    this.logTechnical('Performance', 'Running performance comparison tests');
    
    try {
      // Test smart contract performance
      const contractTester = new SmartContractPerformanceTester();
      if (await contractTester.loadContractAddress()) {
        this.logTechnical('Performance', 'Testing smart contract performance...');
        const contractResults = await contractTester.runPerformanceTests();
        
        if (!contractResults.error) {
          this.performanceMetrics.smartContract = {
            setLatency: contractResults.singleOperations?.set?.average || 'N/A',
            getLatency: contractResults.singleOperations?.get?.average || 'N/A',
            gasUsed: contractResults.gasConsumption?.set?.gasUsed || 'N/A'
          };
          
          this.logTechnical('Performance', 'Smart contract metrics', this.performanceMetrics.smartContract);
        }
      }
      
      // Test direct precompile performance
      const precompileTester = new PrecompilePerformanceTester();
      this.logTechnical('Performance', 'Testing direct precompile performance...');
      const precompileResults = await precompileTester.runPerformanceTests();
      
      if (!precompileResults.error) {
        this.performanceMetrics.precompile = {
          setLatency: precompileResults.singleOperations?.set?.average || 'N/A',
          getLatency: precompileResults.singleOperations?.get?.average || 'N/A',
          gasUsed: precompileResults.gasConsumption?.set?.gasUsed || 'N/A'
        };
        
        this.logTechnical('Performance', 'Direct precompile metrics', this.performanceMetrics.precompile);
      }
      
      // Performance comparison
      if (this.performanceMetrics.smartContract && this.performanceMetrics.precompile) {
        const contractLatency = parseFloat(this.performanceMetrics.smartContract.setLatency);
        const precompileLatency = parseFloat(this.performanceMetrics.precompile.setLatency);
        
        if (!isNaN(contractLatency) && !isNaN(precompileLatency)) {
          const overhead = contractLatency - precompileLatency;
          const overheadPercentage = (overhead / precompileLatency) * 100;
          
          this.logTechnical('Performance', 'Comparison analysis', {
            contractLatency: `${contractLatency}ms`,
            precompileLatency: `${precompileLatency}ms`,
            overhead: `${overhead.toFixed(2)}ms`,
            overheadPercentage: `${overheadPercentage.toFixed(1)}%`
          });
        }
      }
      
      return true;
    } catch (error) {
      this.logTechnical('Performance', `Error: ${error.message}`);
      return false;
    }
  }

  /**
   * Demo Section 5: Error Handling & Robustness
   */
  async section5_errorHandlingRobustness() {
    console.log('\n🛡️  Section 5: Error Handling & Robustness');
    console.log('==========================================');
    
    this.logTechnical('Robustness', 'Demonstrating error handling capabilities');
    
    try {
      const provider = new ethers.JsonRpcProvider(DEMO_CONFIG.rpc);
      const wallet = new ethers.Wallet(DEMO_CONFIG.testPrivateKey, provider);
      
      if (this.contractAddress) {
        const contractWrapper = new RobustContractWrapper(
          this.contractAddress,
          KEY_VALUE_MANAGER_ABI,
          provider,
          wallet
        );
        
        // Demonstrate automatic gas estimation
        this.logTechnical('Gas Estimation', 'Testing automatic gas estimation');
        
        const testKey = ethers.keccak256(ethers.toUtf8Bytes('gas-estimation-test'));
        const testValue = ethers.toUtf8Bytes('Gas estimation test value');
        
        const gasEstimate = await contractWrapper.estimateGas('set', [testKey, testValue]);
        this.logTechnical('Gas Estimation', 'Automatic estimation result', {
          estimatedGas: gasEstimate.toString(),
          estimationMethod: 'RobustContractWrapper'
        });
        
        // Demonstrate error recovery
        this.logTechnical('Error Recovery', 'Testing error handling with invalid operation');
        
        try {
          await contractWrapper.read('nonExistentMethod', []);
        } catch (error) {
          this.logTechnical('Error Recovery', 'Error correctly caught and handled', {
            errorType: error.constructor.name,
            errorMessage: error.message.substring(0, 100) + '...'
          });
        }
        
        // Show operation history
        const operationHistory = contractWrapper.getOperationHistory();
        this.logTechnical('Operation Tracking', 'Contract wrapper operation history', {
          totalOperations: operationHistory.length,
          recentOperations: operationHistory.slice(-3).map(op => ({
            type: op.type,
            method: op.method,
            success: op.success,
            timestamp: new Date(op.timestamp).toLocaleTimeString()
          }))
        });
      }
      
      return true;
    } catch (error) {
      this.logTechnical('Robustness', `Error: ${error.message}`);
      return false;
    }
  }

  /**
   * Demo Section 6: Technical Summary
   */
  async section6_technicalSummary() {
    console.log('\n🎯 Section 6: Technical Summary');
    console.log('===============================');
    
    this.logTechnical('Summary', 'Sprint 3 technical achievements');
    
    const summary = {
      architecture: 'Multi-layer integration with smart contract wrapper',
      precompileIntegration: 'Direct and wrapped access to KV precompile',
      smartContractFeatures: 'Batch operations, access control, key management',
      performanceOptimization: 'Automatic gas estimation and optimization',
      errorHandling: 'Comprehensive error recovery and operation tracking',
      developerExperience: 'Complete tooling ecosystem with testing framework'
    };
    
    this.logTechnical('Summary', 'Key technical features', summary);
    
    if (Object.keys(this.performanceMetrics).length > 0) {
      this.logTechnical('Summary', 'Performance metrics collected', this.performanceMetrics);
    }
    
    console.log('\n📋 Technical Deep Dive Complete!');
    console.log('Key Takeaways:');
    console.log('• Smart contracts provide enhanced functionality over direct precompile access');
    console.log('• Robust error handling ensures reliable operation');
    console.log('• Performance overhead is minimal and acceptable');
    console.log('• Complete developer tooling ecosystem supports rapid development');
    
    return true;
  }

  /**
   * Run the complete technical deep dive demo
   */
  async runDemo() {
    console.log('🔧 SuperNet Sprint 3 - Technical Deep Dive Demo');
    console.log('===============================================');
    console.log('Duration: ~10 minutes');
    console.log('Audience: Engineering teams');
    console.log('Focus: Smart contract integration and precompile usage\n');
    
    const sections = [
      () => this.section1_architectureOverview(),
      () => this.section2_precompileIntegration(),
      () => this.section3_smartContractFeatures(),
      () => this.section4_performanceAnalysis(),
      () => this.section5_errorHandlingRobustness(),
      () => this.section6_technicalSummary()
    ];
    
    let allSectionsSuccessful = true;
    
    for (let i = 0; i < sections.length; i++) {
      try {
        const success = await sections[i]();
        if (!success) {
          allSectionsSuccessful = false;
        }
        
        // Pause between sections for demo pacing
        if (i < sections.length - 1) {
          console.log('\n⏸️  [Demo pause - press Enter to continue to next section]');
          await new Promise(resolve => setTimeout(resolve, 3000));
        }
      } catch (error) {
        console.error(`Section ${i + 1} failed:`, error.message);
        allSectionsSuccessful = false;
      }
    }
    
    console.log('\n🎉 Technical Deep Dive Demo Complete!');
    return allSectionsSuccessful;
  }
}

/**
 * Main execution
 */
async function main() {
  const demo = new TechnicalDeepDiveDemo();
  const success = await demo.runDemo();
  
  process.exit(success ? 0 : 1);
}

if (require.main === module) {
  main();
}
