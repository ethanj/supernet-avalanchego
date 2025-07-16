# Working Configuration Backup

This directory contains all the necessary files to restore the working custom VM with KV store precompile configuration on any branch.

## 📁 Contents

- `custom_vm_working.bin` - The working VM binary with KV store precompile and protocol v41
- `.envrc` - Environment configuration file with required variables
- `subnet-evm-go.mod` - Working go.mod file for subnet-evm
- `subnet-evm-go.sum` - Working go.sum file for subnet-evm  
- `subnet-evm-commit.txt` - The exact commit hash that works (a69af59e1)
- `restore-working-config.sh` - Automated restoration script
- `README.md` - This file

## 🚀 Quick Start

To restore the working configuration on any branch:

```bash
# From the repository root
./working-config-backup/restore-working-config.sh
```

## 🔧 Manual Restoration Steps

If you prefer to restore manually:

1. **Copy environment file:**
   ```bash
   cp working-config-backup/.envrc .
   direnv allow
   ```

2. **Set subnet-evm to working commit:**
   ```bash
   cd core/subnet-evm
   git checkout a69af59e1
   cp ../../working-config-backup/subnet-evm-go.mod go.mod
   cp ../../working-config-backup/subnet-evm-go.sum go.sum
   ```

3. **Copy working VM binary:**
   ```bash
   cd ../../
   cp working-config-backup/custom_vm_working.bin build/plugins/koYQCNDqdNv7g5wyL2uT3aZc6masbtjg8WHS7tNtdYUvcYYei
   ```

4. **Clean conflicting binaries:**
   ```bash
   rm -f build/plugins/supernet-vm build/plugins/supernet-vm-fresh
   ```

## 🎯 Expected Results

After restoration, you should be able to:

- ✅ Deploy L1 with ConvertSubnetToL1Tx completing 100%
- ✅ Bootstrap completes in seconds (not minutes)
- ✅ RPC endpoint accessible
- ✅ KV store precompile available at `0x0300000000000000000000000000000000000001`

## 📋 Deployment Commands

```bash
avalanche network clean
avalanche network start --avalanchego-version v1.13.2
avalanche blockchain deploy customv41new --local --ewoq
```

## 🔍 Key Success Factors

This configuration works because it includes:

1. **Correct Protocol Version**: VM built with AvalancheGo v1.13.2 (protocol v41)
2. **Working Commit**: subnet-evm at commit a69af59e1 with KV precompile
3. **Clean Environment**: No conflicting VM binaries
4. **Proper Environment**: Required environment variables set

## 🐛 Troubleshooting

If deployment fails:

1. **Check environment**: Ensure `.envrc` is loaded (`direnv allow`)
2. **Verify VM binary**: Should be ~57MB and executable
3. **Clean plugins**: Remove any `supernet-vm*` files from `build/plugins/`
4. **Check commit**: subnet-evm should be at `a69af59e1`

## 📝 Notes

- This backup was created from the successful `fixit-augment-attempt` branch
- The VM binary includes the KV store precompile implementation
- All dependencies are pinned to working versions
- Environment variables are required for proper plugin loading
