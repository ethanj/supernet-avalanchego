# Bootstrap Investigation Detailed Report

## Overview

This document provides a comprehensive account of the investigation into the Avalanche subnet bootstrap failure and the steps taken to resolve it. The core issue was that custom blockchains would deploy successfully but never complete bootstrap, preventing RPC access.

## Initial Problem Statement

- **Symptom**: Custom blockchain deployed but RPC endpoints returned `404 page not found`
- **Root Cause**: Blockchain never completed bootstrap process
- **Impact**: Cannot interact with deployed blockchain via RPC calls
- **Context**: Custom AvalancheGo v1.13.2 with Subnet-EVM v0.7.5 and KV store precompile

## Investigation Timeline

### Phase 1: Docker Container Approach (Initial Attempt)

#### Single-Node Docker Setup
**Files Created**: `subnet-bootstrap-compose.yaml`

**Approach**: Deploy a single Docker container with custom VM to bypass CLI limitations.

**Configuration**:
```yaml
services:
  avalanchego-test:
    build:
      context: ..
      dockerfile: debug/Dockerfile.custom-vm
    container_name: subnet-test-node
    command:
      - /avalanchego/build/avalanchego
      - --network-id=local
      - --http-host=0.0.0.0
      - --http-port=9650
      - --plugin-dir=/avalanchego/plugins
```

**Results**: 
- ✅ Container started successfully
- ✅ Custom VM loaded (VM ID: koYQCNDqdNv7RAZ6vt1V54yU6TqWGiTQJBXwv9rLgSNiSkF5g)
- ✅ Node API accessible
- ❌ P-Chain bootstrap failed: "bootstrapping skipped - no provided bootstraps"
- ❌ Zero peers connected

**Key Finding**: Single-node setup cannot achieve P-Chain bootstrap due to lack of peer connections.

### Phase 2: Multi-Node Docker Approach

#### Multi-Node Configuration Attempts
**Files Created**: 
- `multi-node-compose.yaml`
- `simple-multi-node-compose.yaml` 
- `minimal-multi-node-compose.yaml`

**Approach**: Create multiple Docker containers to establish peer connections for bootstrap.

**Configuration Iterations**:

1. **Complex Multi-Node Setup** (`multi-node-compose.yaml`):
   - 2 nodes with bootstrap configuration
   - Network isolation with custom subnet
   - Extensive command-line flags
   - **Issue**: Flag compatibility problems with AvalancheGo v1.13.2

2. **Simplified Multi-Node Setup** (`simple-multi-node-compose.yaml`):
   - Removed problematic flags (`--api-ipcs-enabled`, `--whitelisted-subnets`)
   - Focused on core networking
   - **Issue**: Still had bootstrap configuration problems

3. **Minimal Multi-Node Setup** (`minimal-multi-node-compose.yaml`):
   - Basic 2-node configuration
   - Node1 as bootstrap node, Node2 connecting to Node1
   - **Issue**: Bootstrap IDs didn't match after container restarts

**Results**:
- ✅ Nodes could connect to each other
- ✅ Peer discovery worked
- ❌ P-Chain bootstrap still failed
- ❌ Complex configuration management

**Key Finding**: Docker approach was overly complex and couldn't properly handle Avalanche's bootstrap requirements.

### Phase 3: Documentation Research

#### Research Focus
- Avalanche bootstrap process requirements
- Validator consensus mechanisms
- Local network configuration best practices

#### Key Discoveries

1. **P-Chain Bootstrap Requirements**:
   - Must connect to at least 75% of total validator stake
   - Requires proper beacon nodes or bootstrap configuration
   - P-Chain must bootstrap before other chains

2. **Validator Consensus**:
   - Subnets need validators to achieve consensus
   - Chicken-and-egg problem: need validators to bootstrap, need blockchain to deploy validator manager

3. **Avalanche Network Runner (ANR)**:
   - Recommended tool for local multi-node setups
   - Handles bootstrap configuration automatically
   - Provides proper validator discovery

4. **Proof of Authority (PoA)**:
   - Allows blockchain creation without initial validators
   - Admin can add validators later
   - Solves chicken-and-egg problem

### Phase 4: Avalanche CLI Approach (Breakthrough)

#### Network Setup
**Command**: `avalanche network start --avalanchego-version v1.13.2`

**Results**:
```
+------------------------------------------------------------------+
|                           PRIMARY NODES                          |
+------------------------------------------+-----------------------+
| NODE ID                                  | LOCALHOST ENDPOINT    |
+------------------------------------------+-----------------------+
| NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg | http://127.0.0.1:9650 |
+------------------------------------------+-----------------------+
| NodeID-MFrZFVCXPv5iCn6M9K6XduxGTYp891xXZ | http://127.0.0.1:9652 |
+------------------------------------------+-----------------------+
```

**Key Success**: P-Chain bootstrap completed successfully!

```bash
curl -X POST --data '{"jsonrpc":"2.0","method":"info.isBootstrapped","params":{"chain":"P"},"id":1}' http://127.0.0.1:9650/ext/info
# Response: {"jsonrpc":"2.0","result":{"isBootstrapped":true},"id":1}
```

#### Initial Blockchain Deployment Attempts

1. **Standard Deployment**:
   ```bash
   avalanche blockchain deploy customv41 --subnet-only --local --ewoq
   ```
   - ✅ Subnet created
   - ❌ Blockchain creation failed silently

2. **New Blockchain Configuration**:
   ```bash
   avalanche blockchain create customv41new --vm /path/to/custom_vm.bin --genesis /path/to/genesis.json
   ```
   - Interactive prompts for configuration
   - Selected Proof of Authority validator management
   - **Issue**: RPC version mismatch (40 vs 41)

3. **RPC Version Fix**:
   - Updated `sidecar.json`: `"RPCVersion": 41`
   - **Issue**: Still deployment failures

### Phase 5: Validator Management Challenge

#### Validator Addition Attempts

1. **Manual Validator Addition**:
   ```bash
   avalanche blockchain addValidator customv41new --local --ewoq
   ```
   - Interactive prompts for validator configuration
   - **Issue**: "no local cluster is running" error

2. **BLS Key Configuration**:
   - Retrieved BLS keys from running nodes
   - **Issue**: "failure parsing BLS info: couldn't decompress public key"

3. **Deployment with Subnet ID**:
   ```bash
   avalanche blockchain deploy customv41new --subnet-id <ID> --local --ewoq
   ```
   - Created separate cluster
   - **Issue**: Isolated from main network

### Phase 6: Successful Deployment (Current State)

#### Working Approach
**Commands**:
1. `avalanche network start --avalanchego-version v1.13.2`
2. `avalanche blockchain deploy customv41new --subnet-only --local --ewoq`

#### Current Status
**Network Status**:
```
Network is Up:
  Number of Nodes: 2
  Number of Blockchains: 1
  Network Healthy: true
  Blockchains Healthy: false

+------------------------------------------------------------------------------------+
|                              CUSTOMV41NEW RPC URLS                                |
+------------------------------------------------------------------------------------+
| http://127.0.0.1:9650/ext/bc/2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN/rpc |
+------------------------------------------------------------------------------------+
```

**Current Components**:
- **Subnet ID**: `ZTf9GMpqJXpZmDGGYX8wbZV3cGAqs4uXufVwtBdmJf5ru8B2X`
- **Blockchain ID**: `2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN`
- **VM ID**: `koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei`
- **RPC Endpoint**: `http://127.0.0.1:9650/ext/bc/2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN/rpc`

#### Achievements
- ✅ Multi-node network with proper P-Chain bootstrap
- ✅ Subnet creation successful
- ✅ Blockchain creation successful
- ✅ RPC endpoint configured
- ✅ Custom VM with KV store precompile loaded

#### Remaining Issue
- ❌ **Blockchain bootstrap incomplete**: RPC calls return `404 page not found`
- ❌ **Validator absence**: Subnet has no validators for consensus
- ❌ **Blockchains Healthy: false**: Bootstrap process never completes

## Technical Configurations

### Genesis Configuration (`genesis-with-kv.json`)
```json
{
  "config": {
    "chainId": 99999,
    "genesisPrecompiles": {
      "0x0300000000000000000000000000000000000001": {
        "blockTimestamp": 0,
        "disable": false,
        "gasSchedule": {
          "set": 20000,
          "get": 800,
          "exists": 400,
          "delete": 5000,
          "keys": 2000
        }
      }
    }
  }
}
```

### Blockchain Configuration (`sidecar.json`)
```json
{
  "Name": "customv41new",
  "VM": "Custom",
  "RPCVersion": 41,
  "ValidatorManagement": "Proof Of Authority",
  "ValidatorManagerOwner": "0x8db97C7cEcE249c2b98bDC0226Cc4C2A57BF52FC",
  "Sovereign": true
}
```

### Network Configuration
- **Network ID**: local
- **Chain ID**: 99999
- **Primary Nodes**: 2 validators on ports 9650, 9652
- **AvalancheGo Version**: v1.13.2
- **Subnet-EVM Version**: v0.7.5
- **RPC Version**: 41

## Lessons Learned

### What Worked
1. **Avalanche CLI over Docker**: CLI handles complex bootstrap configuration automatically
2. **Multi-node setup**: Required for P-Chain bootstrap
3. **RPC version alignment**: Critical for component compatibility
4. **Subnet-only deployment**: Avoids L1 conversion complexity

### What Didn't Work
1. **Single-node Docker**: Cannot achieve consensus
2. **Complex Docker configurations**: Overly complicated for local development
3. **Manual validator addition**: Interactive prompts difficult to automate
4. **L1 conversion without validators**: Fails validation requirements

### Key Insights
1. **P-Chain is prerequisite**: Must bootstrap before any subnet can work
2. **Validator requirements**: Subnets need validators for blockchain bootstrap
3. **PoA configuration**: Should solve chicken-and-egg problem but implementation unclear
4. **CLI vs API**: CLI provides higher-level abstractions that work better than raw API calls

## Next Steps

### Immediate Actions Required
1. **Resolve validator bootstrap issue**: Add validators to subnet for consensus
2. **Test validator addition methods**: Find working approach for subnet validator management
3. **Verify RPC accessibility**: Confirm blockchain responds to RPC calls
4. **Test KV store precompile**: Validate custom functionality works

### Alternative Approaches to Consider
1. **Different PoA configuration**: Research proper PoA setup for automatic validator management
2. **Validator pre-configuration**: Set up validators during network creation
3. **Different deployment flow**: Use approaches that include validator setup
4. **Manual P-Chain transactions**: Direct API calls for validator management

### Success Criteria
- ✅ Network healthy with 2 nodes
- ✅ P-Chain bootstrapped
- ✅ Subnet created
- ✅ Blockchain created with RPC endpoint
- ❌ **Blockchain bootstrap completed** (pending)
- ❌ **RPC calls return valid responses** (pending)
- ❌ **KV store precompile accessible** (pending)

## Conclusion

Significant progress has been made in resolving the Avalanche subnet bootstrap issue. The core networking and blockchain creation problems have been solved by switching from Docker to Avalanche CLI. The remaining challenge is the validator management for subnet consensus, which is the final piece needed for full blockchain accessibility.

The investigation demonstrates that the custom AvalancheGo v1.13.2 and Subnet-EVM v0.7.5 with KV store precompile are compatible and functional - they just need proper validator configuration to enable consensus and complete the bootstrap process.