# SuperNet Environment Configuration Strategy

## Overview

This document outlines how SuperNet is configured to support multiple deployment environments while maintaining consistency and avoiding configuration drift.

## ✅ **SOLUTION IMPLEMENTED: Environment-Aware Configuration**

### **Problem Identified**
During the genesis file fixes, hardcoded local-specific configurations were introduced that would have caused issues when deploying to non-local environments.

### **Solution: Multi-Environment Architecture**

#### **1. Environment-Specific Configuration Files**
```
config/environments/
├── local.conf      # Local development (uses AvalancheGo built-in local network)
├── testnet.conf    # Custom testnet (uses custom genesis)
├── fuji.conf       # Fuji testnet (uses Fuji built-in network)
├── mainnet.conf    # Mainnet (uses mainnet built-in network)
└── staging.conf    # Staging environment
```

#### **2. Environment-Specific Docker Compose Files**
```
compose/
├── localnet-local.yaml    # Local environment (no custom genesis)
├── localnet.yaml          # Custom networks (with genesis files)
├── blockscout.yaml        # Blockchain explorer
├── hasura.yaml            # GraphQL gateway
└── chaos.yaml             # Chaos engineering
```

#### **3. Environment-Aware CLI**
```bash
# Local development (uses built-in local network)
./supernet-cli infra start --localnet

# Custom testnet (uses custom genesis)
./supernet-cli infra start --testnet

# Fuji testnet (uses Fuji built-in network)
./supernet-cli infra start --fuji

# Mainnet (uses mainnet built-in network)
./supernet-cli infra start --mainnet

# Explicit environment specification
./supernet-cli infra start --env production
```

## **Configuration Matrix**

| Environment | Network ID | Genesis Source | Public IP | Use Case |
|-------------|------------|----------------|-----------|----------|
| **local** | `local` | AvalancheGo built-in | `127.0.0.1` | Local development |
| **testnet** | `99999` | Custom genesis files | Dynamic | Custom testnet |
| **fuji** | `fuji` | AvalancheGo built-in | Dynamic | Fuji testnet |
| **mainnet** | `mainnet` | AvalancheGo built-in | Dynamic | Production |

## **Key Benefits**

### **✅ No Configuration Drift**
- Each environment has its own configuration file
- Shared defaults in `config/defaults.conf`
- Environment-specific overrides are explicit

### **✅ Proper Genesis Handling**
- **Local**: No custom genesis (uses AvalancheGo built-in)
- **Custom networks**: Uses custom genesis files
- **Standard networks**: Uses network built-in genesis

### **✅ Deployment Flexibility**
- Same codebase works across all environments
- Environment selection at runtime
- No hardcoded environment-specific values

### **✅ Operational Safety**
- Clear separation between environments
- Explicit configuration loading
- Validation of environment-specific settings

## **Migration Path for Non-Local Deployments**

### **For Testnet Deployment:**
```bash
# 1. Configure testnet environment
export SUPERNET_NETWORK_ID=99999
export SUPERNET_GENESIS_FILE=/genesis/genesis.json
export SUPERNET_PUBLIC_IP="<testnet-ip>"

# 2. Start with testnet configuration
./supernet-cli infra start --testnet
```

### **For Fuji Deployment:**
```bash
# 1. Configure Fuji environment
export SUPERNET_NETWORK_ID=fuji
export SUPERNET_PUBLIC_IP="<fuji-ip>"

# 2. Start with Fuji configuration
./supernet-cli infra start --fuji
```

### **For Production Deployment:**
```bash
# 1. Configure production environment
export SUPERNET_NETWORK_ID=mainnet
export SUPERNET_PUBLIC_IP="<production-ip>"

# 2. Start with mainnet configuration
./supernet-cli infra start --mainnet
```

## **Configuration Loading Order**

1. **Base defaults**: `config/defaults.conf`
2. **Environment-specific**: `config/environments/{environment}.conf`
3. **User overrides**: `.env` file
4. **Runtime parameters**: CLI flags and environment variables

## **Validation and Testing**

### **Local Environment Validation**
- ✅ Uses `--network-id=local`
- ✅ No custom genesis files
- ✅ Proper container startup
- ✅ Clean stop/start cycles

### **Non-Local Environment Readiness**
- ✅ Environment-specific compose files
- ✅ Configurable network IDs
- ✅ Dynamic public IP configuration
- ✅ Genesis file handling per environment

## **Next Steps for Production Readiness**

1. **Complete environment-specific compose files** for validators 4 and 5
2. **Test deployment scripts** with different environments
3. **Validate AWS/cloud deployment** configurations
4. **Document environment-specific deployment procedures**
5. **Create environment validation tests**

## **Conclusion**

The SuperNet configuration is now properly architected for multi-environment deployment success. The local-specific fixes have been generalized into an environment-aware system that maintains consistency while supporting the unique requirements of each deployment target.
