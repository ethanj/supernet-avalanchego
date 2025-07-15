# Comprehensive Debug Logging Strategy

## Overview
This document outlines a comprehensive logging strategy to debug the Avalanche subnet bootstrap issue with maximum information capture and minimal assumptions.

## Logging Levels and Locations

### 1. AvalancheGo Core Logging
**Location**: Core AvalancheGo binary
**Purpose**: Capture all network, consensus, and chain management events

#### Configuration Changes:
```bash
# Enable maximum logging in AvalancheGo
--log-level=DEBUG
--log-display-level=DEBUG
--log-display-highlight=
--log-format=json
--log-dir=/tmp/avalanche-debug-logs
```

#### Key Areas to Log:
- P-Chain validator set changes
- Subnet creation and management
- Blockchain creation and bootstrap process
- Network peer discovery and connections
- Consensus engine state changes
- RPC server initialization and requests
- VM loading and initialization

### 2. Subnet-EVM Logging
**Location**: Subnet-EVM plugin
**Purpose**: Capture EVM-specific bootstrap and consensus events

#### Configuration:
```bash
# VM-specific logging
--vm-log-level=DEBUG
--vm-log-display-level=DEBUG
```

#### Key Areas:
- VM initialization sequence
- Genesis block processing
- Consensus participation
- Block production and validation
- RPC endpoint registration
- Precompile initialization (KV store)

### 3. Network Layer Logging
**Location**: P2P networking components
**Purpose**: Understand peer connections and message passing

#### Areas to Monitor:
- Peer discovery and handshaking
- Message routing between nodes
- Subnet validator announcements
- Bootstrap message exchanges
- Network health checks

### 4. Consensus Engine Logging
**Location**: Snowman consensus implementation
**Purpose**: Track consensus progress and validator participation

#### Key Events:
- Validator set updates
- Block proposals and votes
- Consensus rounds and decisions
- Bootstrap completion signals
- Finalization events

## Implementation Strategy

### Phase 1: Enable Maximum Logging
1. **Stop current network**
2. **Configure comprehensive logging**
3. **Restart with debug configuration**
4. **Capture all startup events**

### Phase 2: Targeted Event Capture
1. **Network initialization sequence**
2. **Subnet creation process**
3. **Blockchain deployment steps**
4. **Validator addition process**
5. **Bootstrap attempt monitoring**

### Phase 3: RPC Endpoint Analysis
1. **HTTP server initialization**
2. **Route registration**
3. **Request handling**
4. **Error responses**

## Logging Configuration Files

### AvalancheGo Config
```json
{
  "log-level": "DEBUG",
  "log-display-level": "DEBUG",
  "log-format": "json",
  "log-dir": "/tmp/avalanche-debug-logs",
  "log-file": "avalanchego.log",
  "log-rotater-max-size": 100,
  "log-rotater-max-files": 10,
  "log-rotater-max-age": 7,
  "log-rotater-compress-enabled": false
}
```

### VM-Specific Logging
```json
{
  "vm-log-level": "DEBUG",
  "vm-log-display-level": "DEBUG",
  "vm-log-format": "json"
}
```

## Data Collection Points

### 1. System State Snapshots
- **Before**: Network start
- **During**: Each major operation
- **After**: Each completion/failure

### 2. API Call Logging
- All P-Chain API calls
- All Info API calls  
- All blockchain RPC attempts
- Response codes and bodies

### 3. File System Monitoring
- Database writes
- Configuration file reads
- Plugin loading
- Certificate generation

### 4. Process Monitoring
- Memory usage patterns
- CPU utilization
- Network connections
- File descriptors

## Automated Log Analysis

### Real-time Monitoring Script
```bash
#!/bin/bash
# Monitor logs in real-time with pattern matching
tail -f /tmp/avalanche-debug-logs/*.log | grep -E "(ERROR|WARN|bootstrap|validator|RPC|consensus)"
```

### Log Parsing Utilities
- JSON log parser for structured analysis
- Timeline reconstruction
- Error correlation
- State transition tracking

## Expected Log Patterns

### Successful Bootstrap Sequence
1. Network initialization
2. P-Chain bootstrap completion
3. Subnet creation
4. Blockchain creation
5. VM loading
6. Validator set establishment
7. Consensus start
8. RPC endpoint activation

### Failure Indicators
- Timeout messages
- Connection failures
- Consensus stalls
- RPC registration failures
- Validator set inconsistencies

## Tools and Scripts

### Log Collection Script
```bash
#!/bin/bash
# Collect all relevant logs
mkdir -p debug-logs-$(date +%Y%m%d-%H%M%S)
cp -r /tmp/avalanche-debug-logs/* debug-logs-$(date +%Y%m%d-%H%M%S)/
cp ~/.avalanche-cli/local/*/logs/* debug-logs-$(date +%Y%m%d-%H%M%S)/
```

### Analysis Scripts
- Timeline generator
- Error extractor
- State diff analyzer
- Performance profiler

## Next Steps
1. Implement comprehensive logging configuration
2. Restart network with debug settings
3. Capture complete bootstrap sequence
4. Analyze logs for failure points
5. Implement targeted fixes
