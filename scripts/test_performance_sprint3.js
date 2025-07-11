#!/usr/bin/env node

/**
 * Sprint 3 Performance Test Orchestrator
 * 
 * Main entry point for comprehensive performance testing
 * Following clean code principles with focused responsibilities
 */

const SmartContractPerformanceTester = require('./performance/SmartContractPerformanceTester');
const PrecompilePerformanceTester = require('./performance/PrecompilePerformanceTester');
const FaucetPerformanceTester = require('./performance/FaucetPerformanceTester');

class Sprint3PerformanceOrchestrator {
  constructor() {
    this.results = {};
    this.summary = {};
  }

  /**
   * Log message with timestamp
   * @param {string} message Message to log
   */
  log(message) {
    console.log(`[${new Date().toISOString()}] ${message}`);
  }

  /**
   * Run smart contract performance tests
   * @returns {Object} Smart contract test results
   */
  async runSmartContractTests() {
    this.log('🔧 Starting Smart Contract Performance Tests...');
    
    const tester = new SmartContractPerformanceTester();
    
    const hasContract = await tester.loadContractAddress();
    if (!hasContract) {
      this.log('⚠️  No smart contract deployed - skipping smart contract tests');
      return { skipped: true, reason: 'No contract deployed' };
    }

    const results = await tester.runPerformanceTests();
    tester.logResults(results);
    
    return results;
  }

  /**
   * Run direct precompile performance tests
   * @returns {Object} Precompile test results
   */
  async runPrecompileTests() {
    this.log('⚡ Starting Direct Precompile Performance Tests...');
    
    const tester = new PrecompilePerformanceTester();
    const results = await tester.runPerformanceTests();
    tester.logResults(results);
    
    return results;
  }

  /**
   * Run faucet performance tests
   * @returns {Object} Faucet test results
   */
  async runFaucetTests() {
    this.log('💧 Starting Faucet Performance Tests...');
    
    const tester = new FaucetPerformanceTester();
    const results = await tester.runPerformanceTests();
    tester.logResults(results);
    
    return results;
  }

  /**
   * Compare smart contract vs direct precompile performance
   * @param {Object} contractResults Smart contract results
   * @param {Object} precompileResults Precompile results
   * @returns {Object} Comparison results
   */
  generatePerformanceComparison(contractResults, precompileResults) {
    if (contractResults.skipped || contractResults.error || precompileResults.error) {
      return { unavailable: true };
    }

    const comparison = {};

    // Compare set operation latency
    const contractSetTime = contractResults.singleOperations?.set?.average;
    const precompileSetTime = precompileResults.singleOperations?.set?.average;

    if (contractSetTime && precompileSetTime) {
      comparison.setLatency = {
        contractTime: contractSetTime,
        precompileTime: precompileSetTime,
        overhead: contractSetTime - precompileSetTime,
        overheadPercentage: ((contractSetTime - precompileSetTime) / precompileSetTime) * 100
      };
    }

    // Compare gas consumption
    const contractGas = contractResults.gasConsumption?.set?.gasUsed;
    const precompileGas = precompileResults.gasConsumption?.set?.gasUsed;

    if (contractGas && precompileGas) {
      const contractGasNum = Number(contractGas);
      const precompileGasNum = Number(precompileGas);
      
      comparison.gasConsumption = {
        contractGas: contractGasNum,
        precompileGas: precompileGasNum,
        overhead: contractGasNum - precompileGasNum,
        overheadPercentage: ((contractGasNum - precompileGasNum) / precompileGasNum) * 100
      };
    }

    return comparison;
  }

  /**
   * Generate comprehensive performance summary
   * @returns {Object} Performance summary
   */
  generatePerformanceSummary() {
    const summary = {
      timestamp: new Date().toISOString(),
      testResults: {
        smartContract: this.getComponentStatus(this.results.smartContract),
        precompile: this.getComponentStatus(this.results.precompile),
        faucet: this.getComponentStatus(this.results.faucet)
      },
      comparison: this.results.comparison || { unavailable: true }
    };

    // Add key metrics if available
    if (this.results.smartContract && !this.results.smartContract.error) {
      summary.keyMetrics = {
        contractSetLatency: this.results.smartContract.singleOperations?.set?.average || 'N/A',
        contractGasUsage: this.results.smartContract.gasConsumption?.set?.gasUsed || 'N/A'
      };
    }

    if (this.results.precompile && !this.results.precompile.error) {
      summary.keyMetrics = {
        ...summary.keyMetrics,
        precompileSetLatency: this.results.precompile.singleOperations?.set?.average || 'N/A',
        precompileGasUsage: this.results.precompile.gasConsumption?.set?.gasUsed || 'N/A'
      };
    }

    return summary;
  }

  /**
   * Get component test status
   * @param {Object} componentResults Component test results
   * @returns {string} Status string
   */
  getComponentStatus(componentResults) {
    if (!componentResults) return 'NOT_RUN';
    if (componentResults.skipped) return 'SKIPPED';
    if (componentResults.error) return 'FAILED';
    return 'PASSED';
  }

  /**
   * Log performance summary
   * @param {Object} summary Performance summary
   */
  logPerformanceSummary(summary) {
    console.log('\n📊 Sprint 3 Performance Test Summary');
    console.log('====================================');
    
    console.log(`Timestamp: ${summary.timestamp}`);
    console.log(`Smart Contract Tests: ${summary.testResults.smartContract}`);
    console.log(`Precompile Tests: ${summary.testResults.precompile}`);
    console.log(`Faucet Tests: ${summary.testResults.faucet}`);

    if (summary.keyMetrics) {
      console.log('\n📈 Key Performance Metrics:');
      Object.entries(summary.keyMetrics).forEach(([metric, value]) => {
        console.log(`   ${metric}: ${value}`);
      });
    }

    if (summary.comparison && !summary.comparison.unavailable) {
      console.log('\n⚖️  Performance Comparison:');
      
      if (summary.comparison.setLatency) {
        const latency = summary.comparison.setLatency;
        console.log(`   Set Operation Overhead: ${latency.overhead.toFixed(2)}ms (${latency.overheadPercentage.toFixed(1)}%)`);
      }
      
      if (summary.comparison.gasConsumption) {
        const gas = summary.comparison.gasConsumption;
        console.log(`   Gas Consumption Overhead: ${gas.overhead} gas (${gas.overheadPercentage.toFixed(1)}%)`);
      }
    }
  }

  /**
   * Check if all critical tests passed
   * @returns {boolean} True if all critical tests passed
   */
  allTestsPassed() {
    const criticalComponents = ['precompile', 'faucet'];
    
    return criticalComponents.every(component => {
      const result = this.results[component];
      return result && !result.error;
    });
  }

  /**
   * Run all performance tests
   * @returns {boolean} True if all tests passed
   */
  async runAllPerformanceTests() {
    console.log('⚡ Starting Sprint 3 Performance Tests');
    console.log('=====================================');

    try {
      // Run all test suites
      this.results.smartContract = await this.runSmartContractTests();
      this.results.precompile = await this.runPrecompileTests();
      this.results.faucet = await this.runFaucetTests();

      // Generate comparison if both contract and precompile tests ran
      this.results.comparison = this.generatePerformanceComparison(
        this.results.smartContract,
        this.results.precompile
      );

      // Generate and log summary
      this.summary = this.generatePerformanceSummary();
      this.logPerformanceSummary(this.summary);

      console.log('\n🎉 Sprint 3 performance testing complete!');
      
      return this.allTestsPassed();
    } catch (error) {
      console.error(`❌ Performance testing failed: ${error.message}`);
      return false;
    }
  }
}

/**
 * Main execution function
 */
async function main() {
  const orchestrator = new Sprint3PerformanceOrchestrator();
  const success = await orchestrator.runAllPerformanceTests();
  
  process.exit(success ? 0 : 1);
}

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});

if (require.main === module) {
  main();
}
