/**
 * SuperNet KV Precompile Load Test
 * 
 * This k6 script performs load testing on the KV precompile
 * targeting ≥250 TPS sustained for 2 minutes with latency metrics.
 * 
 * Usage:
 *   k6 run --vus 50 --duration 2m bench/kv_benchmark/kv_load_test.js
 */

import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';
import { randomString, randomIntBetween } from 'https://jslib.k6.io/k6-utils/1.2.0/index.js';

// Custom metrics
const kvSetRate = new Rate('kv_set_success_rate');
const kvGetRate = new Rate('kv_get_success_rate');
const kvDeleteRate = new Rate('kv_delete_success_rate');
const kvExistsRate = new Rate('kv_exists_success_rate');
const kvKeysRate = new Rate('kv_keys_success_rate');

const kvSetLatency = new Trend('kv_set_latency');
const kvGetLatency = new Trend('kv_get_latency');
const kvDeleteLatency = new Trend('kv_delete_latency');
const kvExistsLatency = new Trend('kv_exists_latency');
const kvKeysLatency = new Trend('kv_keys_latency');

const totalOperations = new Counter('total_kv_operations');
const gasUsed = new Trend('gas_used_per_operation');

// Configuration
const KV_PRECOMPILE_ADDRESS = '0x0300000000000000000000000000000000000000';
const RPC_ENDPOINTS = [
  'http://localhost:9650/ext/bc/C/rpc',
  'http://localhost:9652/ext/bc/C/rpc',
  'http://localhost:9654/ext/bc/C/rpc',
  'http://localhost:9656/ext/bc/C/rpc',
  'http://localhost:9658/ext/bc/C/rpc'
];

// Test configuration
export const options = {
  stages: [
    { duration: '30s', target: 20 },   // Ramp up
    { duration: '2m', target: 50 },    // Sustained load (targeting 250+ TPS)
    { duration: '30s', target: 0 },    // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<1000'], // 95% of requests under 1s
    http_req_failed: ['rate<0.1'],     // Error rate under 10%
    kv_set_success_rate: ['rate>0.95'], // 95% success rate for sets
    kv_get_success_rate: ['rate>0.95'], // 95% success rate for gets
    total_kv_operations: ['count>30000'], // At least 30k operations in 3 minutes
  },
};

// KV Precompile function signatures (simplified)
const KV_FUNCTIONS = {
  set: '0x9507d39a',      // set(bytes32,bytes)
  get: '0x693ec85e',      // get(bytes32)
  delete: '0x19cae462',   // delete(bytes32)
  exists: '0x9013e617',   // exists(bytes32)
  keys: '0x4622ab03'      // keys()
};

// Helper functions
function getRandomEndpoint() {
  return RPC_ENDPOINTS[randomIntBetween(0, RPC_ENDPOINTS.length - 1)];
}

function generateRandomKey() {
  // Generate 32-byte key (64 hex chars)
  return '0x' + randomString(64, '0123456789abcdef');
}

function generateRandomValue() {
  // Generate random value (up to 1KB)
  const length = randomIntBetween(10, 1000);
  return '0x' + randomString(length * 2, '0123456789abcdef');
}

function encodeSetCall(key, value) {
  // Simplified encoding for set(bytes32 key, bytes value)
  // In real implementation, would use proper ABI encoding
  const keyPadded = key.slice(2).padStart(64, '0');
  const valueLength = (value.length - 2) / 2;
  const valueLengthHex = valueLength.toString(16).padStart(64, '0');
  const valuePadded = value.slice(2).padEnd(Math.ceil((value.length - 2) / 64) * 64, '0');
  
  return KV_FUNCTIONS.set + keyPadded + '0000000000000000000000000000000000000000000000000000000000000040' + valueLengthHex + valuePadded;
}

function encodeGetCall(key) {
  const keyPadded = key.slice(2).padStart(64, '0');
  return KV_FUNCTIONS.get + keyPadded;
}

function encodeDeleteCall(key) {
  const keyPadded = key.slice(2).padStart(64, '0');
  return KV_FUNCTIONS.delete + keyPadded;
}

function encodeExistsCall(key) {
  const keyPadded = key.slice(2).padStart(64, '0');
  return KV_FUNCTIONS.exists + keyPadded;
}

function encodeKeysCall() {
  return KV_FUNCTIONS.keys;
}

function makeRPCCall(endpoint, method, params) {
  const payload = {
    jsonrpc: '2.0',
    method: method,
    params: params,
    id: randomIntBetween(1, 1000000)
  };

  const response = http.post(endpoint, JSON.stringify(payload), {
    headers: { 'Content-Type': 'application/json' },
    timeout: '30s'
  });

  return response;
}

function performKVSet(key, value) {
  const endpoint = getRandomEndpoint();
  const data = encodeSetCall(key, value);
  
  const startTime = Date.now();
  const response = makeRPCCall(endpoint, 'eth_sendTransaction', [{
    to: KV_PRECOMPILE_ADDRESS,
    data: data,
    gas: '0x4E20', // 20000 gas
    gasPrice: '0x5D21DBA00' // 25 gwei
  }]);
  const duration = Date.now() - startTime;

  const success = check(response, {
    'KV set status is 200': (r) => r.status === 200,
    'KV set has no error': (r) => !JSON.parse(r.body).error,
  });

  kvSetRate.add(success);
  kvSetLatency.add(duration);
  totalOperations.add(1);

  if (success && response.body) {
    const result = JSON.parse(response.body);
    if (result.result) {
      // Extract gas used from transaction receipt (simplified)
      gasUsed.add(20000); // Approximate gas usage
    }
  }

  return success;
}

function performKVGet(key) {
  const endpoint = getRandomEndpoint();
  const data = encodeGetCall(key);
  
  const startTime = Date.now();
  const response = makeRPCCall(endpoint, 'eth_call', [{
    to: KV_PRECOMPILE_ADDRESS,
    data: data
  }, 'latest']);
  const duration = Date.now() - startTime;

  const success = check(response, {
    'KV get status is 200': (r) => r.status === 200,
    'KV get has no error': (r) => !JSON.parse(r.body).error,
  });

  kvGetRate.add(success);
  kvGetLatency.add(duration);
  totalOperations.add(1);
  gasUsed.add(5000); // Approximate gas usage for reads

  return success;
}

function performKVDelete(key) {
  const endpoint = getRandomEndpoint();
  const data = encodeDeleteCall(key);
  
  const startTime = Date.now();
  const response = makeRPCCall(endpoint, 'eth_sendTransaction', [{
    to: KV_PRECOMPILE_ADDRESS,
    data: data,
    gas: '0x3A98', // 15000 gas
    gasPrice: '0x5D21DBA00' // 25 gwei
  }]);
  const duration = Date.now() - startTime;

  const success = check(response, {
    'KV delete status is 200': (r) => r.status === 200,
    'KV delete has no error': (r) => !JSON.parse(r.body).error,
  });

  kvDeleteRate.add(success);
  kvDeleteLatency.add(duration);
  totalOperations.add(1);
  gasUsed.add(15000); // Approximate gas usage

  return success;
}

function performKVExists(key) {
  const endpoint = getRandomEndpoint();
  const data = encodeExistsCall(key);
  
  const startTime = Date.now();
  const response = makeRPCCall(endpoint, 'eth_call', [{
    to: KV_PRECOMPILE_ADDRESS,
    data: data
  }, 'latest']);
  const duration = Date.now() - startTime;

  const success = check(response, {
    'KV exists status is 200': (r) => r.status === 200,
    'KV exists has no error': (r) => !JSON.parse(r.body).error,
  });

  kvExistsRate.add(success);
  kvExistsLatency.add(duration);
  totalOperations.add(1);
  gasUsed.add(3000); // Approximate gas usage

  return success;
}

function performKVKeys() {
  const endpoint = getRandomEndpoint();
  const data = encodeKeysCall();
  
  const startTime = Date.now();
  const response = makeRPCCall(endpoint, 'eth_call', [{
    to: KV_PRECOMPILE_ADDRESS,
    data: data
  }, 'latest']);
  const duration = Date.now() - startTime;

  const success = check(response, {
    'KV keys status is 200': (r) => r.status === 200,
    'KV keys has no error': (r) => !JSON.parse(r.body).error,
  });

  kvKeysRate.add(success);
  kvKeysLatency.add(duration);
  totalOperations.add(1);
  gasUsed.add(10000); // Approximate gas usage

  return success;
}

// Global state for test data
let testKeys = [];

export function setup() {
  console.log('Setting up KV precompile load test...');
  console.log(`Target: ≥250 TPS for 2 minutes`);
  console.log(`Endpoints: ${RPC_ENDPOINTS.join(', ')}`);
  console.log(`KV Precompile: ${KV_PRECOMPILE_ADDRESS}`);
  
  // Pre-generate some test keys
  for (let i = 0; i < 1000; i++) {
    testKeys.push(generateRandomKey());
  }
  
  return { testKeys };
}

export default function(data) {
  // Use pre-generated keys or generate new ones
  const availableKeys = data.testKeys.concat(testKeys);
  
  // Weighted operation distribution
  const operation = randomIntBetween(1, 100);
  
  if (operation <= 40) {
    // 40% SET operations
    const key = generateRandomKey();
    const value = generateRandomValue();
    performKVSet(key, value);
    
    // Store key for future operations
    if (testKeys.length < 10000) {
      testKeys.push(key);
    }
  } else if (operation <= 70) {
    // 30% GET operations
    const key = availableKeys[randomIntBetween(0, availableKeys.length - 1)] || generateRandomKey();
    performKVGet(key);
  } else if (operation <= 85) {
    // 15% EXISTS operations
    const key = availableKeys[randomIntBetween(0, availableKeys.length - 1)] || generateRandomKey();
    performKVExists(key);
  } else if (operation <= 95) {
    // 10% DELETE operations
    const key = availableKeys[randomIntBetween(0, availableKeys.length - 1)] || generateRandomKey();
    performKVDelete(key);
  } else {
    // 5% KEYS operations
    performKVKeys();
  }

  // Small delay to control rate
  sleep(0.1);
}

export function teardown(data) {
  console.log('Load test completed!');
  console.log(`Total test keys generated: ${testKeys.length}`);
}
