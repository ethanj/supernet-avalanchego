# SuperNet KV Precompile Benchmark Suite

This directory contains comprehensive benchmarking tools for the SuperNet KV precompile, targeting ≥250 TPS sustained performance with detailed latency metrics.

## Overview

The benchmark suite includes:

- **k6 Load Test**: Professional-grade load testing with k6
- **Python Simple Benchmark**: Standalone Python benchmark (no external dependencies)
- **Configuration Files**: Customizable test scenarios
- **Result Analysis**: Automated report generation and analysis

## Quick Start

### Prerequisites

**For k6 benchmarks:**
```bash
# Install k6
curl https://github.com/grafana/k6/releases/download/v0.47.0/k6-v0.47.0-linux-amd64.tar.gz -L | tar xvz --strip-components 1
sudo mv k6 /usr/local/bin/
```

**For Python benchmarks:**
```bash
# Install Python dependencies
pip install aiohttp
```

**LocalNet must be running:**
```bash
# Start 5-validator LocalNet
./scripts/localnet.sh start

# Verify network is healthy
./scripts/localnet.sh health
```

### Run Benchmarks

#### Method 1: k6 Load Test (Recommended)

```bash
# Run standard load test (250 TPS target, 2 minutes)
./bench/kv_benchmark/run_benchmark.sh load

# Run all test types (load, stress, spike)
./bench/kv_benchmark/run_benchmark.sh all

# Run stress test (higher load, longer duration)
./bench/kv_benchmark/run_benchmark.sh stress
```

#### Method 2: Python Simple Benchmark

```bash
# Run with default settings (250 TPS, 2 minutes, 50 users)
python3 bench/kv_benchmark/simple_benchmark.py

# Custom configuration
python3 bench/kv_benchmark/simple_benchmark.py --tps 500 --duration 300 --users 100

# Save results to specific file
python3 bench/kv_benchmark/simple_benchmark.py --output my_results.json
```

## Test Scenarios

### Load Test (Default)
- **Target**: 250 TPS sustained for 2 minutes
- **Ramp-up**: 30 seconds to 50 virtual users
- **Sustained**: 2 minutes at 50 virtual users
- **Ramp-down**: 30 seconds to 0 users
- **Operations**: Mixed KV operations (40% set, 30% get, 15% exists, 10% delete, 5% keys)

### Stress Test
- **Target**: Higher load to find breaking point
- **Duration**: 5 minutes sustained high load
- **Users**: Up to 100 virtual users
- **Purpose**: Identify maximum sustainable TPS

### Spike Test
- **Target**: Sudden load spikes
- **Pattern**: Normal → Spike → Normal
- **Purpose**: Test system resilience under sudden load changes

## Configuration

### k6 Configuration (`config.json`)

```json
{
  "scenarios": {
    "kv_load_test": {
      "executor": "ramping-vus",
      "stages": [
        { "duration": "30s", "target": 20 },
        { "duration": "2m", "target": 50 },
        { "duration": "30s", "target": 0 }
      ]
    }
  },
  "thresholds": {
    "http_req_duration": ["p(95)<1000"],
    "http_req_failed": ["rate<0.1"],
    "total_kv_operations": ["count>30000"]
  }
}
```

### Python Configuration

Modify constants in `simple_benchmark.py`:

```python
# Target performance
TARGET_TPS = 250
TEST_DURATION = 120  # seconds
CONCURRENT_USERS = 50

# RPC endpoints (automatically uses all 5 validators)
RPC_ENDPOINTS = [
    "http://localhost:9650/ext/bc/C/rpc",
    "http://localhost:9652/ext/bc/C/rpc",
    # ... etc
]
```

## KV Precompile Operations

The benchmark tests all KV precompile operations:

### Set Operation
- **Function**: `set(bytes32 key, bytes value)`
- **Gas Cost**: 20,000
- **Weight**: 40% of operations
- **Purpose**: Store key-value pairs

### Get Operation
- **Function**: `get(bytes32 key) returns (bytes)`
- **Gas Cost**: 5,000
- **Weight**: 30% of operations
- **Purpose**: Retrieve values by key

### Exists Operation
- **Function**: `exists(bytes32 key) returns (bool)`
- **Gas Cost**: 3,000
- **Weight**: 15% of operations
- **Purpose**: Check if key exists

### Delete Operation
- **Function**: `delete(bytes32 key)`
- **Gas Cost**: 15,000
- **Weight**: 10% of operations
- **Purpose**: Remove key-value pairs

### Keys Operation
- **Function**: `keys() returns (bytes32[])`
- **Gas Cost**: 10,000
- **Weight**: 5% of operations
- **Purpose**: List all stored keys

## Metrics and Analysis

### Performance Metrics

- **TPS (Transactions Per Second)**: Primary performance indicator
- **Latency Percentiles**: P50, P95, P99 response times
- **Success Rate**: Percentage of successful operations
- **Error Rate**: Percentage of failed operations
- **Gas Usage**: Average gas consumption per operation

### Success Criteria

✅ **Target Met** if:
- Actual TPS ≥ 250
- Success rate ≥ 95%
- P95 latency < 1000ms
- Error rate < 10%

### Sample Output

```
📊 BENCHMARK RESULTS
============================================================
Duration: 120.45 seconds
Total Operations: 32,156
Successful Operations: 31,890
Failed Operations: 266
Success Rate: 99.17%

🎯 TPS Performance:
   Target TPS: 250
   Actual TPS: 267.12
   Target Met: ✅ YES

⏱️  Latency Metrics (ms):
   Average: 187.23
   95th Percentile: 456.78
   99th Percentile: 892.34
   Min: 23.45
   Max: 1,234.56
============================================================
```

## Results and Reports

### File Locations

- **k6 Results**: `bench/kv_benchmark/results/benchmark_report_TIMESTAMP.json`
- **Python Results**: `bench/kv_benchmark/results/benchmark_results_TIMESTAMP.json`
- **HTML Reports**: `bench/kv_benchmark/results/benchmark_report_TIMESTAMP.html`
- **Summary**: `bench/kv_benchmark/results/summary_TIMESTAMP.json`

### Analysis Tools

```bash
# Analyze latest results
./bench/kv_benchmark/run_benchmark.sh analyze

# View results in browser (if HTML report generated)
open bench/kv_benchmark/results/benchmark_report_*.html
```

## Troubleshooting

### Common Issues

1. **LocalNet Not Running**
   ```bash
   # Error: Connection refused
   # Solution: Start LocalNet
   ./scripts/localnet.sh start
   ```

2. **Low TPS Performance**
   ```bash
   # Check validator health
   ./scripts/localnet.sh health
   
   # Check system resources
   docker stats
   ```

3. **High Error Rates**
   ```bash
   # Check validator logs
   ./scripts/localnet.sh logs
   
   # Check for gas limit issues
   # Increase gas limits in benchmark scripts
   ```

4. **k6 Not Found**
   ```bash
   # Install k6
   brew install k6  # macOS
   # or
   sudo apt install k6  # Ubuntu
   ```

### Debug Mode

Enable verbose logging:

```bash
# k6 with debug output
k6 run --verbose bench/kv_benchmark/kv_load_test.js

# Python with debug output
python3 bench/kv_benchmark/simple_benchmark.py --verbose
```

## Integration with CI/CD

### GitHub Actions Example

```yaml
- name: Run KV Benchmark
  run: |
    ./scripts/localnet.sh start
    sleep 60  # Wait for network to be ready
    python3 bench/kv_benchmark/simple_benchmark.py --duration 60
    ./scripts/localnet.sh stop
```

### Performance Regression Detection

```bash
# Compare with baseline
python3 bench/kv_benchmark/compare_results.py \
  --baseline baseline_results.json \
  --current current_results.json \
  --threshold 0.1  # 10% regression threshold
```

## Advanced Usage

### Custom Test Scenarios

Create custom k6 scenarios by modifying `config.json`:

```json
{
  "scenarios": {
    "custom_scenario": {
      "executor": "constant-vus",
      "vus": 100,
      "duration": "5m"
    }
  }
}
```

### Load Testing Different Endpoints

```bash
# Test single validator
RPC_ENDPOINTS='["http://localhost:9650/ext/bc/C/rpc"]' \
python3 bench/kv_benchmark/simple_benchmark.py

# Test specific validators
RPC_ENDPOINTS='["http://localhost:9650/ext/bc/C/rpc","http://localhost:9652/ext/bc/C/rpc"]' \
python3 bench/kv_benchmark/simple_benchmark.py
```

### Performance Monitoring

Monitor system resources during benchmarks:

```bash
# Monitor in separate terminal
watch -n 1 'docker stats --no-stream'

# Monitor Prometheus metrics
curl http://localhost:9090/api/v1/query?query=avalanche_vm_gas_used
```

## Next Steps

1. **Baseline Establishment**: Run benchmarks to establish performance baselines
2. **Continuous Monitoring**: Integrate into CI/CD for regression detection
3. **Optimization**: Use results to identify and fix performance bottlenecks
4. **Scaling Tests**: Test with larger validator sets and higher loads
5. **Production Validation**: Adapt benchmarks for production environment testing
