# SuperNet Genesis Configuration

This directory contains genesis configuration files for the SuperNet blockchain across different environments. The configuration system supports automated generation, validation, and testing of genesis parameters.

## 🏗️ Architecture

### Configuration Files

```
genesis/
├── README.md                    # This documentation
├── c_chain_genesis.json        # Main C-Chain genesis (localnet)
├── network_config.json         # Network configuration
├── validators.json             # Validator configuration
├── localnet/                   # Generated localnet configs
├── testnet/                    # Generated testnet configs
└── mainnet/                    # Generated mainnet configs
```

### Environment Support

| Environment | Chain ID | Purpose | Pre-funding |
|-------------|----------|---------|-------------|
| **localnet** | 99999 | Local development | 5 accounts × 10,000 AVAX |
| **testnet** | 100000 | Public testing | None |
| **mainnet** | 100001 | Production | None |

## 🔑 KV Precompile Configuration

All environments include the KV precompile with the following configuration:

```json
{
  "0x0300000000000000000000000000000000000001": {
    "blockTimestamp": 0,
    "disable": false,
    "gasSchedule": {
      "set": 20000,
      "get": 5000,
      "delete": 15000,
      "exists": 3000,
      "keys": 10000
    }
  }
}
```

### Gas Schedule Rationale

- **set**: 20,000 gas - Most expensive as it modifies state
- **get**: 5,000 gas - Cheapest as it only reads state
- **delete**: 15,000 gas - Moderate cost for state cleanup
- **exists**: 3,000 gas - Very cheap boolean check
- **keys**: 10,000 gas - Moderate cost for enumeration

## 🛠️ Usage

### Generate Genesis for Environment

```bash
# Generate localnet configuration (default)
npm run generate:genesis

# Generate testnet configuration
npm run generate:genesis testnet

# Generate mainnet configuration
npm run generate:genesis mainnet

# Generate to custom directory
node scripts/generate_genesis.js localnet /path/to/output
```

### Validate Existing Configuration

```bash
# Validate current genesis files
npm run validate:genesis

# Validate specific environment
node scripts/validate_genesis.js
```

### Complete Testing Suite

```bash
# Run all validations and tests
npm test
```

## 📋 Configuration Details

### C-Chain Genesis Structure

```json
{
  "config": {
    "chainId": 99999,
    "homesteadBlock": 0,
    "eip150Block": 0,
    "eip155Block": 0,
    "eip158Block": 0,
    "byzantiumBlock": 0,
    "constantinopleBlock": 0,
    "petersburgBlock": 0,
    "istanbulBlock": 0,
    "muirGlacierBlock": 0,
    "subnetEVMTimestamp": 0,
    "feeConfig": {
      "gasLimit": 15000000,
      "targetBlockRate": 2,
      "minBaseFee": 25000000000,
      "targetGas": 15000000,
      "baseFeeChangeDenominator": 36,
      "minBlockGasCost": 0,
      "maxBlockGasCost": 1000000,
      "blockGasCostStep": 200000
    },
    "genesisPrecompiles": {
      // KV Precompile configuration
    }
  },
  "alloc": {
    // Pre-funded accounts (localnet only)
  }
}
```

### Fee Configuration

| Parameter | Localnet | Testnet | Mainnet | Description |
|-----------|----------|---------|---------|-------------|
| `gasLimit` | 15M | 12M | 10M | Maximum gas per block |
| `targetBlockRate` | 2s | 2s | 2s | Target time between blocks |
| `minBaseFee` | 25 gwei | 50 gwei | 100 gwei | Minimum base fee |
| `baseFeeChangeDenominator` | 36 | 36 | 36 | Fee adjustment rate |

### Pre-funded Accounts (Localnet Only)

```json
{
  "0xa8f596963196dc5ce5b570db1ede72b9b8e8a8fd": {"balance": "0x21e19e0c9bab2400000"},
  "0x7d44d0da5c738f17185d9df267fba8ad761e4ee0": {"balance": "0x21e19e0c9bab2400000"},
  "0x1dafb7f256bb162e156637ee3e41f1330257781e": {"balance": "0x21e19e0c9bab2400000"},
  "0x2a99532de4e067a9442cc30f38f9c0cf8f599e7d": {"balance": "0x21e19e0c9bab2400000"},
  "0x5caeacbf8fb05ed8a8809691985867e917470687": {"balance": "0x21e19e0c9bab2400000"}
}
```

Each account receives 10,000 AVAX (0x21e19e0c9bab2400000 wei).

## 🔍 Validation Rules

The validation system checks for:

### ✅ Required Validations

- **JSON Syntax**: All files must be valid JSON
- **Chain ID**: Must match environment expectations
- **EIP Blocks**: Should be 0 for immediate activation
- **Fee Configuration**: All required fields present and reasonable
- **KV Precompile**: Properly configured and enabled
- **Address Format**: All addresses must be valid Ethereum addresses
- **Balance Format**: All balances must be valid hex strings

### ⚠️ Warning Conditions

- Gas limits below 8M (may limit complex transactions)
- Block rates outside 1-10 seconds
- Get operations costing more than set operations
- Non-zero activation timestamps (delays feature activation)

### ❌ Error Conditions

- Missing required configuration fields
- Invalid JSON structure
- Malformed addresses or balances
- Disabled KV precompile
- Invalid gas costs (zero or negative)

## 🧪 Testing Integration

### Automated Testing

The genesis configuration integrates with the broader testing framework:

```bash
# Full test suite including genesis validation
npm test

# Individual test components
npm run validate:genesis      # Genesis validation only
npm run test:precompile      # KV precompile functionality
npm run test:explorer        # Explorer integration
```

### Manual Testing

```bash
# Start localnet with current genesis
./supernet-cli infra start --localnet

# Verify precompile activation
node scripts/test_precompile_integration.js

# Check explorer integration
node scripts/test_explorer_integration.js
```

## 🔧 Customization

### Adding New Precompiles

1. Update the precompile configuration in `scripts/generate_genesis.js`:

```javascript
const CUSTOM_PRECOMPILE_CONFIG = {
  address: '0x0300000000000000000000000000000000000002',
  blockTimestamp: 0,
  disable: false,
  gasSchedule: {
    customFunction: 15000
  }
};
```

2. Add validation rules in `scripts/validate_genesis.js`
3. Update documentation and tests

### Environment-Specific Customization

Modify the `ENVIRONMENTS` object in `scripts/generate_genesis.js`:

```javascript
const ENVIRONMENTS = {
  custom: {
    chainId: 200000,
    targetBlockRate: 1,
    gasLimit: 20000000,
    minBaseFee: 10000000000,
    preFundedAccounts: ['0x...'],
    preFundAmount: '0x...'
  }
};
```

## 🚨 Security Considerations

### Production Deployment

- **Never** use pre-funded accounts in production
- **Always** validate genesis files before deployment
- **Ensure** proper chain ID to prevent replay attacks
- **Verify** all precompile configurations are intentional

### Key Management

- Pre-funded account private keys are **publicly known**
- Only use for local development and testing
- Generate new accounts for any public networks

## 📚 References

- [Avalanche Subnet-EVM Documentation](https://docs.avax.network/subnets)
- [Ethereum Genesis Format](https://ethereum.org/en/developers/docs/genesis/)
- [EIP Standards](https://eips.ethereum.org/)
- [SuperNet Architecture Documentation](../docs/architecture/)

## 🤝 Contributing

When modifying genesis configurations:

1. **Test thoroughly** with validation scripts
2. **Document changes** in this README
3. **Update validation rules** if adding new fields
4. **Test across all environments**
5. **Verify backward compatibility**

## 📞 Support

For genesis configuration issues:

- Check validation output for specific errors
- Review this documentation for configuration details
- Test with the provided scripts
- Create an issue with validation logs if problems persist
