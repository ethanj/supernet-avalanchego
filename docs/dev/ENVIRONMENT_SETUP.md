# Environment Setup Guide

This guide explains how to configure your development environment for SuperNet.

## Prerequisites

### Install Foundry (Required for KV Precompile Testing)

Foundry provides essential tools for blockchain testing:

```bash
# Install foundryup
curl -L https://foundry.paradigm.xyz | bash

# Source your shell environment
source ~/.zshenv  # or ~/.bashrc

# Install Foundry tools (cast, forge, anvil, chisel)
foundryup

# Verify installation
cast --version
```

For detailed Foundry usage, see [FOUNDRY_SETUP.md](FOUNDRY_SETUP.md).

### Install Avalanche CLI (Required for Custom Blockchain)

```bash
# Install Avalanche CLI
curl -sSfL https://raw.githubusercontent.com/ava-labs/avalanche-cli/main/scripts/install.sh | sh -s

# Add to PATH (add to ~/.zshrc or ~/.bashrc)
export PATH=$PATH:~/bin

# Verify installation
avalanche --version
```

## Quick Start

1. **Automated Setup** (Recommended):
   ```bash
   ./scripts/setup_env.sh
   ```

2. **Manual Setup**:
   ```bash
   # Copy environment template
   cp .env.local .env

   # Start LocalStack
   docker-compose -f docker-compose.localstack.yml up -d

   # Deploy infrastructure
   cd infra/localstack && terraform apply -auto-approve
   ```

## Environment Files

| File | Purpose |
|------|---------|
| `.env.example` | Template showing required variables |
| `.env.local` | LocalStack configuration (pre-configured) |
| `.env` | Active environment (created from templates) |

## Environment Modes

### Local Development (Default)
```bash
./scripts/setup_env.sh
# or
cp .env.local .env
```

**Features:**
- ✅ LocalStack instead of AWS ($0 cost)
- ✅ All services mocked locally
- ✅ Debug mode enabled
- ✅ Hot reload enabled

### Staging Environment
```bash
./scripts/setup_env.sh --staging
```

**Requirements:**
- Create `.env.staging` with staging AWS credentials
- Configure staging RDS/Redis instances

### Production Environment
```bash
./scripts/setup_env.sh --production
```

**Requirements:**
- Create `.env.production` with production AWS credentials
- Configure production RDS/Redis instances
- SSL certificates configured

## Key Configuration Variables

### AWS Services
```bash
# LocalStack (Local Development)
AWS_ENDPOINT_URL=http://localhost:4566
AWS_ACCESS_KEY_ID=test
AWS_SECRET_ACCESS_KEY=test

# Real AWS (Staging/Production)
AWS_ACCESS_KEY_ID=your-actual-key
AWS_SECRET_ACCESS_KEY=your-actual-secret
# AWS_ENDPOINT_URL not set (uses real AWS)
```

### Network Configuration
```bash
NETWORK_ID=99999          # LocalNet ID
CHAIN_ID=99999            # EVM Chain ID
RPC_ENDPOINT=http://localhost:9650/ext/bc/C/rpc
```

### Database
```bash
# Local PostgreSQL
DATABASE_URL=postgresql://postgres:password@localhost:5432/supernet_local

# Production
DATABASE_URL=postgresql://user:pass@prod-db:5432/supernet
```

## Validation

Check your environment setup:
```bash
# Quick health check
curl http://localhost:4566/_localstack/health

# Full validation
uv run scripts/validate_sprint4.py --environment localstack
```

## Troubleshooting

### LocalStack Not Starting
```bash
# Check Docker
docker ps | grep localstack

# Restart LocalStack
docker-compose -f docker-compose.localstack.yml restart

# Check logs
docker logs supernet-localstack
```

### Environment Variables Not Loading
```bash
# Check .env file exists
ls -la .env

# Verify syntax (no spaces around =)
cat .env | grep -E "^\s*[A-Z_]+=.*$"

# Test loading
source .env && echo $AWS_ENDPOINT_URL
```

### Infrastructure Deployment Issues
```bash
# Check Terraform state
cd infra/localstack && terraform show

# Redeploy
terraform destroy -auto-approve && terraform apply -auto-approve
```

## Best Practices

1. **Never commit `.env` files** - Use templates instead
2. **Use different AWS accounts** for staging/production
3. **Rotate secrets regularly** in production
4. **Test locally first** before deploying to staging
5. **Use infrastructure as code** (Terraform) for consistency

## Security Notes

- Local development uses mock credentials (`test`/`test`)
- Staging/production require real AWS IAM users with minimal permissions
- Store production secrets in AWS Secrets Manager or similar
- Use different RDS instances for each environment
- Enable VPC and security groups in production

## Cost Optimization

| Environment | Monthly Cost |
|-------------|--------------|
| **Local** | **$0** (LocalStack) |
| **Staging** | ~$50 (smaller instances) |
| **Production** | ~$327 (full infrastructure) |

**Tip**: Use local development for most work, staging for integration testing, production for demos/launches.
