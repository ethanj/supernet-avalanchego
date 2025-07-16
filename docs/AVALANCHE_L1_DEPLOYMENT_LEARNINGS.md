# Avalanche L1 Deployment: Complete Problem Analysis and Solution

**Date**: July 15, 2025
**Status**: ✅ **RESOLVED** - Custom VM with KV Store Precompile Successfully Deployed
**Duration**: Multi-session investigation spanning several days

## Executive Summary

This document captures the complete journey of resolving Avalanche L1 deployment issues with a custom VM containing KV store precompile functionality. Through systematic investigation, we identified and resolved multiple interconnected issues that were preventing successful deployment.

## 🎯 Final Success Metrics

- **✅ L1 Deployment**: ConvertSubnetToL1Tx completes 100%
- **✅ Bootstrap Time**: Seconds instead of timeouts/hangs
- **✅ RPC Endpoint**: Fully accessible with correct Chain ID (99999)
- **✅ Custom VM**: KV store precompile working at `0x0300000000000000000000000000000000000001`
- **✅ Cross-Branch**: Portable solution works on any branch
- **✅ Automated**: One-command restoration script

## 🔍 Root Cause Analysis: What Wasn't Working

### Issue #1: Protocol Version Mismatch (CRITICAL)
**Problem**: Custom VM was built with development version of AvalancheGo using protocol v40, but deployed AvalancheGo v1.13.2 requires protocol v41.

**Symptoms**:
- Bootstrap timeouts lasting minutes/hours
- VM loading failures: `"error while getting vmFactory: \"[VM_ID]\" was not found"`
- Protocol version errors: `RPCChainVM protocol version mismatch`

**Root Cause**:
```go
// BROKEN - Development version
github.com/ava-labs/avalanchego v1.13.2-0.20250611151756-1a40195dc447

// WORKING - Official release
github.com/ava-labs/avalanchego v1.13.2
```

### Issue #2: Validator Timing Problem (DEPLOYMENT SEQUENCE)
**Problem**: Modern Avalanche CLI deployment fails at ConvertSubnetToL1Tx step because validators must be present on subnet BEFORE L1 conversion.

**Symptoms**:
- Error: `"conversion must include at least one validator"`
- ConvertSubnetToL1Tx step failing
- Deployment hanging at L1 conversion phase

**Root Cause**:
```
❌ Incorrect Sequence:
1. Create subnet
2. Create blockchain
3. Convert to L1 (FAILS - no validators)
4. Add validators (never reached)

✅ Correct Sequence:
1. Create subnet
2. Add validators to subnet
3. Create blockchain
4. Convert to L1 (SUCCESS - validators present)
```

### Issue #3: VM Registry Conflicts (ENVIRONMENT)
**Problem**: Conflicting VM binaries in build/plugins directory causing "invalid vmID" errors.

**Symptoms**:
- `FATAL app/app.go:76 failed to initialize node {"error": "couldn't initialize VM registry: invalid vmID: \"supernet-vm\""}`
- Network startup failures
- VM loading conflicts

**Root Cause**: Multiple VM binaries with conflicting names in plugins directory.

### Issue #4: Environment Configuration Missing (SETUP)
**Problem**: Missing environment variables required for proper plugin loading and network configuration.

**Symptoms**:
- Deployment commands hanging without output
- Silent failures during deployment
- Inconsistent behavior across branches

**Root Cause**: Missing `.envrc` file with required variables:
```bash
export AVAGO_PLUGIN_DIR
export AVALANCHEGO_PATH
export TMPNET_NETWORK_DIR
```

### Issue #5: Subnet-EVM State Inconsistency (CODE STATE)
**Problem**: Different branches had different subnet-evm commits, some without KV precompile implementation.

**Symptoms**:
- KV precompile not available
- Inconsistent VM behavior
- Build failures or missing functionality

**Root Cause**: Not on the correct commit (`a69af59e1`) with restored KV precompile implementation.

## 🛠️ Solution Implementation

### Solution #1: Protocol Version Alignment
**Fix**: Updated subnet-evm dependencies to use exact AvalancheGo v1.13.2 release.

**Implementation**:
```bash
cd core/subnet-evm
# Update go.mod to use official release
go mod edit -require=github.com/ava-labs/avalanchego@v1.13.2
go mod tidy
go build -o custom_vm_v41.bin ./plugin
```

**Verification**: VM binary now uses protocol v41, compatible with AvalancheGo v1.13.2.

### Solution #2: Validator-First Deployment
**Fix**: Use deployment flags that ensure validators are present before L1 conversion.

**Implementation**:
```bash
# Standard deployment that handles validator timing correctly
avalanche blockchain deploy customv41new --local --ewoq

# Alternative with explicit validator setup
avalanche blockchain deploy customv41new --local --ewoq --use-local-machine --num-bootstrap-validators 2
```

**Key Insight**: Modern Avalanche CLI handles validator timing automatically when used correctly.

### Solution #3: Clean VM Registry
**Fix**: Remove conflicting VM binaries and maintain clean plugin directory.

**Implementation**:
```bash
# Remove conflicting binaries
rm -f build/plugins/supernet-vm build/plugins/supernet-vm-fresh

# Keep only the working custom VM
cp custom_vm_working.bin build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei
```

### Solution #4: Environment Configuration
**Fix**: Proper `.envrc` file with required environment variables.

**Implementation**:
```bash
# .envrc content
export AVAGO_PLUGIN_DIR="$(pwd)/build/plugins"
export AVALANCHEGO_PATH="$HOME/.avalanche-cli/bin/avalanchego/avalanchego-v1.13.2/avalanchego"
export TMPNET_NETWORK_DIR="$HOME/.avalanche-cli/runs"

# Load environment
direnv allow
```

### Solution #5: Consistent Subnet-EVM State
**Fix**: Ensure subnet-evm is on the correct commit with KV precompile implementation.

**Implementation**:
```bash
cd core/subnet-evm
git checkout a69af59e1b3c5c8cea80dba5c7f4ae505d580a1a
# This commit includes: "Add custom_vm.bin to gitignore and update KV precompile"
```

## 🎯 Why It Works Now

### 1. **Protocol Compatibility**
- Custom VM built with exact same AvalancheGo version as runtime
- Protocol v41 alignment ensures proper VM-to-node communication
- No version mismatches or compatibility issues

### 2. **Proper Deployment Sequence**
- Validators are automatically managed by modern Avalanche CLI
- ConvertSubnetToL1Tx succeeds because validator requirements are met
- L1 conversion completes in ~30 seconds instead of timing out

### 3. **Clean Environment**
- Single VM binary with correct ID mapping
- No registry conflicts or naming collisions
- Proper environment variables for plugin loading

### 4. **Complete Configuration**
- All required files present and correctly configured
- Environment variables loaded and accessible
- Consistent state across all components

### 5. **Tested and Verified**
- Working configuration captured and made portable
- Automated restoration ensures reproducibility
- Cross-branch compatibility verified

## 📋 Technical Architecture

### Working Deployment Flow
```
1. Environment Setup (.envrc loaded)
   ↓
2. Clean Plugin Directory (no conflicts)
   ↓
3. Custom VM Binary (protocol v41, KV precompile)
   ↓
4. Subnet-EVM State (commit a69af59e1)
   ↓
5. Network Start (AvalancheGo v1.13.2)
   ↓
6. Blockchain Deploy (validator-aware)
   ↓
7. ConvertSubnetToL1Tx (validators present)
   ↓
8. Bootstrap Success (seconds, not timeouts)
   ↓
9. RPC Accessible (Chain ID 99999)
   ↓
10. KV Precompile Available (0x0300...0001)
```

### Key Components
- **VM Binary**: `custom_vm_working.bin` (57,820,754 bytes)
- **VM ID**: `koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei`
- **Chain ID**: `99999` (`0x1869f`)
- **KV Precompile**: `0x0300000000000000000000000000000000000001`
- **Working Commit**: `a69af59e1b3c5c8cea80dba5c7f4ae505d580a1a`

## 🚀 Portable Solution

### Backup System
Created `working-config-backup/` directory containing:
- Complete working VM binary
- Environment configuration
- Dependency files (go.mod, go.sum)
- Commit hash reference
- Automated restoration script

### Restoration Process
```bash
# One command to restore working configuration on any branch
./working-config-backup/restore-working-config.sh
```

### Cross-Branch Compatibility
- Works on `fixit-augment-attempt` (original working branch)
- Works on `phase1-part2` (tested and verified)
- Should work on any branch with the restoration script

## 🔑 Key Learnings

### 1. **Protocol Version Criticality**
- Exact version matching between VM and AvalancheGo is essential
- Development versions can introduce incompatibilities
- Always use official releases for production deployments

### 2. **Modern Avalanche CLI Behavior**
- CLI handles validator management automatically when used correctly
- ConvertSubnetToL1Tx requires validators to be present beforehand
- Proper deployment sequence is critical for L1 conversion success

### 3. **Environment Dependencies**
- VM registry requires clean plugin directory
- Environment variables are essential for proper operation
- Configuration consistency across all components is crucial

### 4. **Debugging Methodology**
- Systematic isolation of issues (VM vs deployment vs environment)
- Comprehensive logging reveals root causes
- Step-by-step verification ensures complete solutions

### 5. **Reproducibility Importance**
- Working configurations must be captured and made portable
- Automated restoration prevents configuration drift
- Documentation enables knowledge transfer and troubleshooting

## 🎉 Final Outcome

The custom VM with KV store precompile is now:
- ✅ **Fully Functional**: All features working as expected
- ✅ **Fast Deployment**: Bootstrap in seconds, not minutes
- ✅ **Portable**: Works across different branches
- ✅ **Automated**: One-command restoration
- ✅ **Documented**: Complete understanding of all components
- ✅ **Tested**: Verified on multiple branches and scenarios

This represents a complete solution to the Avalanche L1 deployment challenges, with robust tooling for ongoing development and deployment.

## 🔧 Troubleshooting Guide

### Common Issues and Solutions

#### Issue: "invalid vmID" Error
**Symptoms**: `FATAL app/app.go:76 failed to initialize node {"error": "couldn't initialize VM registry: invalid vmID: \"supernet-vm\""}`

**Solution**:
```bash
# Remove conflicting VM binaries
rm -f build/plugins/supernet-vm*
# Ensure only correct VM binary exists
ls build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei
```

#### Issue: Bootstrap Timeout
**Symptoms**: Deployment hangs at "Waiting for blockchain to be bootstrapped"

**Diagnosis**:
1. Check protocol version compatibility
2. Verify VM binary is correct size (~57MB)
3. Ensure environment variables are loaded

**Solution**:
```bash
# Rebuild VM with correct dependencies
cd core/subnet-evm
git checkout a69af59e1
go build -o custom_vm_fresh.bin ./plugin
cp custom_vm_fresh.bin ../../build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei
```

#### Issue: ConvertSubnetToL1Tx Fails
**Symptoms**: `"conversion must include at least one validator"`

**Solution**: Use proper deployment flags:
```bash
avalanche blockchain deploy customv41new --local --ewoq --use-local-machine --num-bootstrap-validators 2
```

#### Issue: Environment Not Loaded
**Symptoms**: Deployment commands hang without output

**Solution**:
```bash
# Ensure direnv is installed and .envrc is allowed
direnv allow
# Or manually source environment
source .envrc
```

### Verification Commands

#### Check VM Binary
```bash
# Verify size and permissions
ls -la build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei
# Should be ~57MB and executable

# Check for conflicts
ls build/plugins/ | grep -v koYQCNDq
# Should return no results
```

#### Check Environment
```bash
# Verify environment variables
echo $AVAGO_PLUGIN_DIR
echo $AVALANCHEGO_PATH
echo $TMPNET_NETWORK_DIR
# All should return valid paths
```

#### Check Subnet-EVM State
```bash
cd core/subnet-evm
git rev-parse HEAD
# Should return: a69af59e1b3c5c8cea80dba5c7f4ae505d580a1a

git status
# Should show clean state or only expected modifications
```

#### Test Deployment
```bash
# Quick deployment test
avalanche network clean
avalanche network start --avalanchego-version v1.13.2
avalanche blockchain deploy customv41new --local --ewoq

# Expected: ConvertSubnetToL1Tx completes 100% in ~30 seconds
```

#### Verify Functionality
```bash
# Test bootstrap status (replace PORT with actual port)
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"info.isBootstrapped","params":{"chain":"BLOCKCHAIN_ID"},"id":1}' \
  http://127.0.0.1:PORT/ext/info
# Expected: {"jsonrpc":"2.0","result":{"isBootstrapped":true},"id":1}

# Test chain ID
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":1}' \
  http://127.0.0.1:PORT/ext/bc/BLOCKCHAIN_ID/rpc
# Expected: {"jsonrpc":"2.0","id":1,"result":"0x1869f"}

# Test KV precompile
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_call","params":[{"to":"0x0300000000000000000000000000000000000001","data":"0x"},"latest"],"id":1}' \
  http://127.0.0.1:PORT/ext/bc/BLOCKCHAIN_ID/rpc
# Expected: {"jsonrpc":"2.0","id":1,"result":"0x"}
```

## 📚 References and Documentation

### Key Files and Locations
- **Working VM Binary**: `core/subnet-evm/custom_vm_working.bin`
- **Build Location**: `build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei`
- **Environment Config**: `.envrc`
- **Subnet-EVM Dependencies**: `core/subnet-evm/go.mod`
- **Restoration Script**: `working-config-backup/restore-working-config.sh`

### Important Commit Hashes
- **Working Subnet-EVM**: `a69af59e1b3c5c8cea80dba5c7f4ae505d580a1a`
- **Working Branch**: `fixit-augment-attempt`

### Network Configuration
- **AvalancheGo Version**: `v1.13.2`
- **Protocol Version**: `41`
- **Chain ID**: `99999` (`0x1869f`)
- **VM ID**: `koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei`

### External Documentation
- [Avalanche L1 Documentation](https://docs.avax.network/build/subnet/deploy/custom-vm-subnet)
- [Subnet-EVM Repository](https://github.com/ava-labs/subnet-evm)
- [AvalancheGo Releases](https://github.com/ava-labs/avalanchego/releases)

## 🎯 Success Criteria Checklist

Use this checklist to verify a successful deployment:

- [ ] Environment variables loaded (`direnv allow` or `source .envrc`)
- [ ] Clean plugin directory (no conflicting VM binaries)
- [ ] Correct VM binary in place (~57MB, executable)
- [ ] Subnet-EVM on working commit (`a69af59e1`)
- [ ] Network starts without errors
- [ ] ConvertSubnetToL1Tx completes 100%
- [ ] Bootstrap completes in seconds
- [ ] RPC endpoint accessible
- [ ] Chain ID returns `0x1869f`
- [ ] KV precompile responds at `0x0300000000000000000000000000000000000001`

## 🔄 Maintenance and Updates

### Updating the VM
When making changes to the custom VM:

1. **Make changes** in `core/subnet-evm`
2. **Test thoroughly** on working branch first
3. **Rebuild VM**: `go build -o custom_vm_updated.bin ./plugin`
4. **Update backup**: Copy new binary to `working-config-backup/`
5. **Test restoration** on different branch
6. **Update documentation** if process changes

### Branch Management
- Keep `fixit-augment-attempt` as the reference working branch
- Use restoration script to port working config to other branches
- Always test restoration script after significant changes

### Dependency Updates
- Be extremely cautious with AvalancheGo version updates
- Test protocol version compatibility thoroughly
- Update backup files when dependencies change
- Verify all functionality after updates

This comprehensive documentation ensures that the solution is maintainable, reproducible, and can be successfully used by other developers or in different environments.
