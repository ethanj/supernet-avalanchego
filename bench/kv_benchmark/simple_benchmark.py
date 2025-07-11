#!/usr/bin/env python3
"""
SuperNet KV Precompile Simple Benchmark

A Python-based benchmark tool for the KV precompile that doesn't require k6.
Targets ≥250 TPS for 2 minutes with latency metrics.

Usage:
    python3 bench/kv_benchmark/simple_benchmark.py
"""

import asyncio
import aiohttp
import json
import time
import random
import statistics
from typing import List, Dict, Any
from dataclasses import dataclass, asdict
import argparse

# Configuration
KV_PRECOMPILE_ADDRESS = "0x0300000000000000000000000000000000000000"
RPC_ENDPOINTS = [
    "http://localhost:9650/ext/bc/C/rpc",
    "http://localhost:9652/ext/bc/C/rpc", 
    "http://localhost:9654/ext/bc/C/rpc",
    "http://localhost:9656/ext/bc/C/rpc",
    "http://localhost:9658/ext/bc/C/rpc"
]

# KV Function signatures (simplified)
KV_FUNCTIONS = {
    "set": "0x9507d39a",
    "get": "0x693ec85e", 
    "delete": "0x19cae462",
    "exists": "0x9013e617",
    "keys": "0x4622ab03"
}

@dataclass
class BenchmarkResult:
    operation: str
    success: bool
    latency_ms: float
    timestamp: float
    endpoint: str
    error: str = ""

@dataclass
class BenchmarkSummary:
    total_operations: int
    successful_operations: int
    failed_operations: int
    success_rate: float
    avg_latency_ms: float
    p95_latency_ms: float
    p99_latency_ms: float
    min_latency_ms: float
    max_latency_ms: float
    actual_tps: float
    duration_seconds: float
    target_tps: int
    target_met: bool

class KVBenchmark:
    def __init__(self, target_tps: int = 250, duration_seconds: int = 120, concurrent_users: int = 50):
        self.target_tps = target_tps
        self.duration_seconds = duration_seconds
        self.concurrent_users = concurrent_users
        self.results: List[BenchmarkResult] = []
        self.test_keys: List[str] = []
        self.start_time = 0
        
    def generate_random_key(self) -> str:
        """Generate a random 32-byte key"""
        return "0x" + "".join(random.choices("0123456789abcdef", k=64))
    
    def generate_random_value(self) -> str:
        """Generate a random value (up to 1KB)"""
        length = random.randint(10, 1000)
        return "0x" + "".join(random.choices("0123456789abcdef", k=length * 2))
    
    def encode_set_call(self, key: str, value: str) -> str:
        """Encode a set(bytes32, bytes) call"""
        key_padded = key[2:].ljust(64, '0')
        value_length = len(value[2:]) // 2
        value_length_hex = f"{value_length:064x}"
        value_padded = value[2:].ljust((len(value[2:]) + 63) // 64 * 64, '0')
        
        return (KV_FUNCTIONS["set"] + key_padded + 
                "0000000000000000000000000000000000000000000000000000000000000040" +
                value_length_hex + value_padded)
    
    def encode_get_call(self, key: str) -> str:
        """Encode a get(bytes32) call"""
        key_padded = key[2:].ljust(64, '0')
        return KV_FUNCTIONS["get"] + key_padded
    
    def encode_delete_call(self, key: str) -> str:
        """Encode a delete(bytes32) call"""
        key_padded = key[2:].ljust(64, '0')
        return KV_FUNCTIONS["delete"] + key_padded
    
    def encode_exists_call(self, key: str) -> str:
        """Encode an exists(bytes32) call"""
        key_padded = key[2:].ljust(64, '0')
        return KV_FUNCTIONS["exists"] + key_padded
    
    def encode_keys_call(self) -> str:
        """Encode a keys() call"""
        return KV_FUNCTIONS["keys"]
    
    async def make_rpc_call(self, session: aiohttp.ClientSession, method: str, params: List[Any]) -> Dict[str, Any]:
        """Make an RPC call to a random endpoint"""
        endpoint = random.choice(RPC_ENDPOINTS)
        payload = {
            "jsonrpc": "2.0",
            "method": method,
            "params": params,
            "id": random.randint(1, 1000000)
        }
        
        start_time = time.time()
        try:
            async with session.post(endpoint, json=payload, timeout=30) as response:
                result = await response.json()
                latency = (time.time() - start_time) * 1000
                
                success = response.status == 200 and "error" not in result
                error = result.get("error", {}).get("message", "") if not success else ""
                
                return {
                    "success": success,
                    "latency": latency,
                    "endpoint": endpoint,
                    "error": error,
                    "result": result
                }
        except Exception as e:
            latency = (time.time() - start_time) * 1000
            return {
                "success": False,
                "latency": latency,
                "endpoint": endpoint,
                "error": str(e),
                "result": None
            }
    
    async def perform_kv_set(self, session: aiohttp.ClientSession) -> BenchmarkResult:
        """Perform a KV set operation"""
        key = self.generate_random_key()
        value = self.generate_random_value()
        data = self.encode_set_call(key, value)
        
        result = await self.make_rpc_call(session, "eth_sendTransaction", [{
            "to": KV_PRECOMPILE_ADDRESS,
            "data": data,
            "gas": "0x4E20",  # 20000 gas
            "gasPrice": "0x5D21DBA00"  # 25 gwei
        }])
        
        # Store key for future operations
        if len(self.test_keys) < 10000:
            self.test_keys.append(key)
        
        return BenchmarkResult(
            operation="set",
            success=result["success"],
            latency_ms=result["latency"],
            timestamp=time.time(),
            endpoint=result["endpoint"],
            error=result["error"]
        )
    
    async def perform_kv_get(self, session: aiohttp.ClientSession) -> BenchmarkResult:
        """Perform a KV get operation"""
        key = random.choice(self.test_keys) if self.test_keys else self.generate_random_key()
        data = self.encode_get_call(key)
        
        result = await self.make_rpc_call(session, "eth_call", [{
            "to": KV_PRECOMPILE_ADDRESS,
            "data": data
        }, "latest"])
        
        return BenchmarkResult(
            operation="get",
            success=result["success"],
            latency_ms=result["latency"],
            timestamp=time.time(),
            endpoint=result["endpoint"],
            error=result["error"]
        )
    
    async def perform_kv_delete(self, session: aiohttp.ClientSession) -> BenchmarkResult:
        """Perform a KV delete operation"""
        key = random.choice(self.test_keys) if self.test_keys else self.generate_random_key()
        data = self.encode_delete_call(key)
        
        result = await self.make_rpc_call(session, "eth_sendTransaction", [{
            "to": KV_PRECOMPILE_ADDRESS,
            "data": data,
            "gas": "0x3A98",  # 15000 gas
            "gasPrice": "0x5D21DBA00"  # 25 gwei
        }])
        
        return BenchmarkResult(
            operation="delete",
            success=result["success"],
            latency_ms=result["latency"],
            timestamp=time.time(),
            endpoint=result["endpoint"],
            error=result["error"]
        )
    
    async def perform_kv_exists(self, session: aiohttp.ClientSession) -> BenchmarkResult:
        """Perform a KV exists operation"""
        key = random.choice(self.test_keys) if self.test_keys else self.generate_random_key()
        data = self.encode_exists_call(key)
        
        result = await self.make_rpc_call(session, "eth_call", [{
            "to": KV_PRECOMPILE_ADDRESS,
            "data": data
        }, "latest"])
        
        return BenchmarkResult(
            operation="exists",
            success=result["success"],
            latency_ms=result["latency"],
            timestamp=time.time(),
            endpoint=result["endpoint"],
            error=result["error"]
        )
    
    async def perform_kv_keys(self, session: aiohttp.ClientSession) -> BenchmarkResult:
        """Perform a KV keys operation"""
        data = self.encode_keys_call()
        
        result = await self.make_rpc_call(session, "eth_call", [{
            "to": KV_PRECOMPILE_ADDRESS,
            "data": data
        }, "latest"])
        
        return BenchmarkResult(
            operation="keys",
            success=result["success"],
            latency_ms=result["latency"],
            timestamp=time.time(),
            endpoint=result["endpoint"],
            error=result["error"]
        )
    
    async def worker(self, session: aiohttp.ClientSession, worker_id: int):
        """Worker coroutine that performs operations"""
        operations = [
            (self.perform_kv_set, 40),      # 40% set operations
            (self.perform_kv_get, 30),      # 30% get operations  
            (self.perform_kv_exists, 15),   # 15% exists operations
            (self.perform_kv_delete, 10),   # 10% delete operations
            (self.perform_kv_keys, 5)       # 5% keys operations
        ]
        
        # Calculate delay between operations to achieve target TPS
        target_ops_per_worker = self.target_tps / self.concurrent_users
        delay_between_ops = 1.0 / target_ops_per_worker if target_ops_per_worker > 0 else 0.1
        
        while time.time() - self.start_time < self.duration_seconds:
            # Choose operation based on weights
            rand = random.randint(1, 100)
            cumulative = 0
            
            for operation_func, weight in operations:
                cumulative += weight
                if rand <= cumulative:
                    try:
                        result = await operation_func(session)
                        self.results.append(result)
                    except Exception as e:
                        error_result = BenchmarkResult(
                            operation="unknown",
                            success=False,
                            latency_ms=0,
                            timestamp=time.time(),
                            endpoint="unknown",
                            error=str(e)
                        )
                        self.results.append(error_result)
                    break
            
            # Wait before next operation
            await asyncio.sleep(delay_between_ops)
    
    async def run_benchmark(self) -> BenchmarkSummary:
        """Run the benchmark"""
        print(f"🚀 Starting KV precompile benchmark")
        print(f"   Target: {self.target_tps} TPS for {self.duration_seconds} seconds")
        print(f"   Concurrent users: {self.concurrent_users}")
        print(f"   Endpoints: {len(RPC_ENDPOINTS)} validators")
        
        # Pre-generate some test keys
        print("📝 Pre-generating test keys...")
        for _ in range(1000):
            self.test_keys.append(self.generate_random_key())
        
        self.start_time = time.time()
        
        # Create HTTP session with connection pooling
        connector = aiohttp.TCPConnector(limit=100, limit_per_host=20)
        timeout = aiohttp.ClientTimeout(total=30)
        
        async with aiohttp.ClientSession(connector=connector, timeout=timeout) as session:
            # Start worker coroutines
            workers = [self.worker(session, i) for i in range(self.concurrent_users)]
            
            print(f"⏱️  Running benchmark for {self.duration_seconds} seconds...")
            await asyncio.gather(*workers)
        
        end_time = time.time()
        actual_duration = end_time - self.start_time
        
        print(f"✅ Benchmark completed in {actual_duration:.2f} seconds")
        
        return self.analyze_results(actual_duration)
    
    def analyze_results(self, actual_duration: float) -> BenchmarkSummary:
        """Analyze benchmark results"""
        if not self.results:
            return BenchmarkSummary(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, actual_duration, self.target_tps, False)
        
        successful_results = [r for r in self.results if r.success]
        failed_results = [r for r in self.results if not r.success]
        
        total_ops = len(self.results)
        successful_ops = len(successful_results)
        failed_ops = len(failed_results)
        success_rate = (successful_ops / total_ops) * 100 if total_ops > 0 else 0
        
        latencies = [r.latency_ms for r in successful_results]
        
        if latencies:
            avg_latency = statistics.mean(latencies)
            p95_latency = statistics.quantiles(latencies, n=20)[18]  # 95th percentile
            p99_latency = statistics.quantiles(latencies, n=100)[98]  # 99th percentile
            min_latency = min(latencies)
            max_latency = max(latencies)
        else:
            avg_latency = p95_latency = p99_latency = min_latency = max_latency = 0
        
        actual_tps = total_ops / actual_duration if actual_duration > 0 else 0
        target_met = actual_tps >= self.target_tps
        
        return BenchmarkSummary(
            total_operations=total_ops,
            successful_operations=successful_ops,
            failed_operations=failed_ops,
            success_rate=success_rate,
            avg_latency_ms=avg_latency,
            p95_latency_ms=p95_latency,
            p99_latency_ms=p99_latency,
            min_latency_ms=min_latency,
            max_latency_ms=max_latency,
            actual_tps=actual_tps,
            duration_seconds=actual_duration,
            target_tps=self.target_tps,
            target_met=target_met
        )
    
    def print_summary(self, summary: BenchmarkSummary):
        """Print benchmark summary"""
        print("\n" + "="*60)
        print("📊 BENCHMARK RESULTS")
        print("="*60)
        print(f"Duration: {summary.duration_seconds:.2f} seconds")
        print(f"Total Operations: {summary.total_operations:,}")
        print(f"Successful Operations: {summary.successful_operations:,}")
        print(f"Failed Operations: {summary.failed_operations:,}")
        print(f"Success Rate: {summary.success_rate:.2f}%")
        print(f"")
        print(f"🎯 TPS Performance:")
        print(f"   Target TPS: {summary.target_tps}")
        print(f"   Actual TPS: {summary.actual_tps:.2f}")
        print(f"   Target Met: {'✅ YES' if summary.target_met else '❌ NO'}")
        print(f"")
        print(f"⏱️  Latency Metrics (ms):")
        print(f"   Average: {summary.avg_latency_ms:.2f}")
        print(f"   95th Percentile: {summary.p95_latency_ms:.2f}")
        print(f"   99th Percentile: {summary.p99_latency_ms:.2f}")
        print(f"   Min: {summary.min_latency_ms:.2f}")
        print(f"   Max: {summary.max_latency_ms:.2f}")
        print("="*60)
    
    def save_results(self, summary: BenchmarkSummary, filename: str = None):
        """Save results to JSON file"""
        if filename is None:
            timestamp = int(time.time())
            filename = f"bench/kv_benchmark/results/benchmark_results_{timestamp}.json"
        
        import os
        os.makedirs(os.path.dirname(filename), exist_ok=True)
        
        data = {
            "summary": asdict(summary),
            "detailed_results": [asdict(r) for r in self.results]
        }
        
        with open(filename, 'w') as f:
            json.dump(data, f, indent=2)
        
        print(f"📁 Results saved to: {filename}")

async def main():
    parser = argparse.ArgumentParser(description="SuperNet KV Precompile Benchmark")
    parser.add_argument("--tps", type=int, default=250, help="Target TPS (default: 250)")
    parser.add_argument("--duration", type=int, default=120, help="Test duration in seconds (default: 120)")
    parser.add_argument("--users", type=int, default=50, help="Concurrent users (default: 50)")
    parser.add_argument("--output", type=str, help="Output file for results")
    
    args = parser.parse_args()
    
    benchmark = KVBenchmark(
        target_tps=args.tps,
        duration_seconds=args.duration,
        concurrent_users=args.users
    )
    
    try:
        summary = await benchmark.run_benchmark()
        benchmark.print_summary(summary)
        benchmark.save_results(summary, args.output)
        
        # Exit with error code if target not met
        if not summary.target_met:
            exit(1)
            
    except KeyboardInterrupt:
        print("\n⚠️  Benchmark interrupted by user")
        exit(1)
    except Exception as e:
        print(f"\n❌ Benchmark failed: {e}")
        exit(1)

if __name__ == "__main__":
    asyncio.run(main())
