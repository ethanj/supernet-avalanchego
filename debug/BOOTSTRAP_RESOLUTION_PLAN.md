# Bootstrap Resolution Plan

## Current Status Summary

Based on the detailed investigation in `BOOTSTRAP_INVESTIGATION_DETAILED.md`, we have achieved:

✅ **Completed**:
- Multi-node network with proper P-Chain bootstrap (2 nodes on ports 9650, 9652)
- Subnet creation successful (ID: `ZTf9GMpqJXpZmDGGYX8wbZV3cGAqs4uXufVwtBdmJf5ru8B2X`)
- Blockchain creation successful (ID: `2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN`)
- Custom VM with KV store precompile loaded (VM ID: `koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei`)
- RPC endpoint configured: `http://127.0.0.1:9650/ext/bc/2r2SR6bCPt5XM38v1HcFrNBs1G2JPsghYL271hcw5SFKhZiqVN/rpc`

❌ **Remaining Issues**:
- Blockchain bootstrap incomplete (RPC returns `404 page not found`)
- Subnet has no validators for consensus
- Network status shows "Blockchains Healthy: false"

## Root Cause Analysis

The core issue is **validator absence on the subnet**. The blockchain was created with Proof of Authority (PoA) configuration but no validators were added to the subnet. Without validators:
1. The blockchain cannot achieve consensus
2. Bootstrap process never completes
3. RPC endpoints remain inaccessible

## Resolution Strategy

### Phase 1: Validator Addition Research & Testing
**Objective**: Determine the correct method to add validators to the existing subnet

### Phase 2: Validator Implementation
**Objective**: Add the two running nodes as validators to the subnet

### Phase 3: Bootstrap Verification
**Objective**: Confirm blockchain bootstrap completion and RPC accessibility

### Phase 4: KV Store Precompile Testing
**Objective**: Validate custom functionality works correctly

## Detailed Implementation Plan

### Task 1: Research Current Validator Addition Methods
- Investigate latest Avalanche CLI validator addition commands
- Check for any changes in v1.13.2 validator management
- Review PoA configuration requirements
- Document working approaches from codebase examples

### Task 2: Analyze Current Network Configuration
- Extract subnet ID, blockchain ID, and node IDs from running network
- Verify node BLS keys and configuration
- Check current validator set status on P-Chain
- Document current network state for reference

### Task 3: Implement Validator Addition via CLI
- Use `avalanche blockchain addValidator` command with correct parameters
- Add both nodes (NodeID-7Xhw2mDxuDS44j42TCB6U5579esbSt3Lg, NodeID-MFrZFVCXPv5iCn6M9K6XduxGTYp891xXZ) as subnet validators
- Configure appropriate validator weights and time periods
- Handle any BLS key or configuration issues

### Task 4: Alternative Validator Addition Methods
- If CLI approach fails, implement programmatic validator addition using Go wallet SDK
- Use examples from `wallet/subnet/primary/examples/add-permissioned-subnet-validator/`
- Create custom script for automated validator management
- Test direct P-Chain transaction approach

### Task 5: Bootstrap Status Monitoring
- Monitor blockchain bootstrap progress after validator addition
- Check network status changes (`avalanche network status`)
- Verify "Blockchains Healthy" status becomes true
- Document bootstrap completion indicators

### Task 6: RPC Endpoint Verification
- Test basic RPC calls (`eth_blockNumber`, `eth_chainId`)
- Verify blockchain responds correctly to standard Ethereum JSON-RPC methods
- Test custom precompile accessibility
- Document successful RPC interaction patterns

### Task 7: KV Store Precompile Testing
- Create test transactions that interact with KV store precompile at address `0x0300000000000000000000000000000000000001`
- Test basic operations: set, get, exists, delete, keys
- Verify gas costs match genesis configuration
- Document precompile functionality and usage patterns

### Task 8: Documentation and Cleanup
- Update investigation document with resolution steps
- Create operational runbook for future subnet deployments
- Document lessons learned and best practices
- Clean up temporary files and configurations

## Success Criteria

1. **Network Health**: `avalanche network status` shows "Blockchains Healthy: true"
2. **RPC Accessibility**: HTTP requests to blockchain RPC endpoint return valid JSON responses
3. **Basic Functionality**: Standard Ethereum JSON-RPC methods work correctly
4. **Custom Precompile**: KV store operations execute successfully with correct gas costs
5. **Validator Consensus**: Subnet shows active validators participating in consensus
6. **Bootstrap Completion**: Blockchain bootstrap process completes successfully

## Risk Mitigation

### Potential Issues:
1. **BLS Key Compatibility**: Previous attempts failed with BLS key parsing errors
2. **CLI Version Compatibility**: Commands may have changed in v1.13.2
3. **Network Isolation**: Validator addition might create separate cluster
4. **PoA Configuration**: May need specific PoA setup for validator management

### Mitigation Strategies:
1. **Multiple Approaches**: Prepare both CLI and programmatic validator addition methods
2. **Version Verification**: Check all commands against v1.13.2 documentation
3. **Network Monitoring**: Continuously monitor network status during changes
4. **Rollback Plan**: Document steps to restart network if needed

## Timeline Estimate

- **Phase 1-2**: Research and Analysis (1-2 hours)
- **Phase 3-4**: Validator Implementation (2-3 hours)
- **Phase 5-6**: Verification and Testing (1-2 hours)
- **Phase 7-8**: Documentation (1 hour)

**Total Estimated Time**: 5-8 hours

## FINAL ROOT CAUSE IDENTIFIED

**Error Message**: `"conversion must include at least one validator"`

**Root Cause**: The ConvertSubnetToL1Tx fails because validators must be added to the subnet BEFORE the L1 conversion process, not after. The modern Avalanche CLI deployment process expects validators to be present during the conversion step.

## SOLUTION IMPLEMENTED

### Comprehensive Logging Analysis Completed
- ✅ Added extensive debug logging infrastructure
- ✅ Identified bootstrap loop pattern in logs
- ✅ Discovered chain ID mismatches
- ✅ Found validator configuration timing issue

### Key Findings:
1. **Bootstrap Loop**: Node continuously checks `isBootstrapped` for chain that cannot complete bootstrap
2. **Validator Timing**: Validators must be added BEFORE L1 conversion, not after
3. **Deployment Process**: Modern CLI requires proper L1 deployment flow with ConvertSubnetToL1Tx
4. **Configuration**: Traditional subnet approach is deprecated in favor of L1 deployment

### Next Steps Required:
1. **Pre-populate validators** before L1 conversion
2. **Use proper deployment sequence** with validator setup
3. **Monitor ConvertSubnetToL1Tx** completion
4. **Verify PoA validator manager** initialization

This comprehensive analysis has identified the exact technical root cause and provides the foundation for implementing the correct deployment sequence.
