# Performance Testing Scripts

This directory contains scripts for testing and validating the performance of various SuperNet components.

## Available Scripts

### `test_kv_cast.sh`
**Purpose**: Comprehensive testing and validation of the KV precompile functionality
- Tests all KV precompile functions (`keys()`, `exists()`, `get()`, `set()`, `delete()`)
- Uses Foundry's `cast` tool for direct precompile interaction
- Validates network connectivity and gas pricing
- Provides instructions for write operations

**Usage**:
```bash
./scripts/performance/test_kv_cast.sh
```

**Requirements**:
- Running blockchain with KV precompile enabled
- Foundry tools installed (`cast`)

### `PrecompilePerformanceTester.js`
**Purpose**: JavaScript-based performance testing for precompile functions
- Tests precompile response times and gas usage
- Provides benchmarking metrics

**Usage**:
```bash
node scripts/performance/PrecompilePerformanceTester.js
```

### `SmartContractPerformanceTester.js`
**Purpose**: Performance testing for smart contract deployments and interactions
- Tests contract deployment speed
- Measures transaction throughput
- Validates gas estimation accuracy

**Usage**:
```bash
node scripts/performance/SmartContractPerformanceTester.js
```

### `FaucetPerformanceTester.js`
**Purpose**: Performance testing for the faucet service
- Tests faucet response times
- Validates token distribution functionality
- Measures throughput under load

**Usage**:
```bash
node scripts/performance/FaucetPerformanceTester.js
```

## Testing Best Practices

1. **Environment Setup**: Ensure your test blockchain is running before executing tests
2. **Resource Monitoring**: Monitor system resources during performance tests
3. **Baseline Measurements**: Establish baseline metrics for comparison
4. **Regular Testing**: Run these scripts regularly to catch performance regressions

## Dependencies

- **Foundry**: Required for `test_kv_cast.sh`
- **Node.js**: Required for JavaScript testing scripts
- **Running Blockchain**: All scripts require an active blockchain connection

## Integration with CI/CD

These scripts can be integrated into continuous integration workflows to ensure performance standards are maintained across releases.
