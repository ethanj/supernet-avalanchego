# Dual Repository Strategy: Monorepo + Supernet Node

## Overview

We've implemented a dual-repository strategy that leverages both the monorepo structure for development efficiency and a separate `supernet-node` repository for focused distribution. This approach gives us the best of both worlds.

## Repository Roles

### `supernet-monorepo` (Development Hub) 🏗️

**Purpose**: Coordinated development, infrastructure automation, comprehensive tooling

**Audience**:
- Internal development team
- DevOps engineers
- Product teams
- QA and testing teams

**Contains**:
- Complete Supernet project ecosystem
- Advanced CLI framework (`supernet-cli`)
- Infrastructure automation and orchestration
- Faucet and Explorer applications
- Comprehensive documentation and analysis
- Development tooling and testing frameworks
- Configuration management system
- Monitoring and observability stack

**Access**: Private - core development team

### `supernet-node` (Distribution Focus) 📦

**Purpose**: Clean node software distribution, simplified setup, professional presentation

**Audience**:
- Node operators and validators
- External developers and integrators
- Partners and stakeholders
- Community members

**Contains**:
- Core node software (avalanchego + subnet-evm + precompiles)
- Focused documentation for node operators
- Build and deployment scripts
- Network configuration files
- Validator setup guides

**Access**: Private initially, potentially public for community validators

## Development Workflow

### Primary Development (Monorepo)

1. **Feature Development**
   ```bash
   # Work in the monorepo as usual
   cd supernet-monorepo
   git checkout -b feature/new-precompile

   # Develop using our excellent CLI tools
   ./supernet-cli infra start --localnet
   ./supernet-cli infra status
   ```

2. **Testing & Integration**
   ```bash
   # Use comprehensive testing framework
   ./supernet-cli test run --suite integration

   # Monitor with observability stack
   ./supernet-cli infra logs --service validator-1
   ```

3. **Documentation & Analysis**
   ```bash
   # Update implementation documentation
   vim docs/dev/implementation/phase1/

   # Run analysis and validation
   ./scripts/validate-implementation.sh
   ```

### Sync to Supernet Node Repository

#### Manual Sync (Development)

```bash
# Run the setup script to create initial structure
./scripts/setup-supernet-node-repo.sh

# Move to the created repository
cd /tmp/supernet-node

# Initial sync from monorepo
./scripts/sync-from-monorepo.sh ../supernet-monorepo

# Build and test
./scripts/build.sh
./scripts/start-local-network.sh
```

#### Automated Sync (Production)

The GitHub Actions workflow automatically:
1. Syncs core components when `main` branch is updated (when development branches are merged)
2. Also runs daily at 2 AM UTC as a backup
3. Creates pull requests for review
4. Maintains clean commit history
5. Updates build information and metadata

**Workflow:**
- When code is merged to `main` in the monorepo, a repository dispatch event triggers the sync
- The distribution repository syncs from the stable `main` branch (not development branches)
- This ensures the distribution repository always contains production-ready code

### Release Process

1. **Develop in Monorepo**
   ```bash
   # Complete feature development
   git add .
   git commit -m "feat: implement vector precompile"
   git push origin feature/vector-precompile

   # Merge to main after review
   ```

2. **Automated Sync Triggers**
   ```bash
   # When merging to main:
   git checkout main
   git merge feature/vector-precompile
   git push origin main

   # GitHub Actions automatically:
   # - Detects push to main branch
   # - Triggers sync in distribution repository
   # - Syncs stable code from main branch
   # - Creates PR with changes
   # - Updates documentation and build info
   ```

3. **Release in Supernet Node**
   ```bash
   # Review and merge sync PR
   # Tag release in supernet-node repository
   git tag v1.0.0-phase1
   git push origin v1.0.0-phase1

   # GitHub Actions builds and publishes release artifacts
   ```

## Directory Mapping

### From Monorepo to Supernet Node

| Monorepo Path | Supernet Node Path | Purpose |
|---------------|-------------------|---------|
| `core/avalanchego/` | `avalanchego/` | Core Avalanche node software |
| `core/subnet-evm/` | `subnet-evm/` | Custom EVM subnet implementation |
| `core/precompiles/` | `precompiles/` | AI-focused precompile implementations |
| `genesis/` | `configs/genesis/` | Network genesis configurations |
| `config/environments/` | `configs/environments/` | Environment-specific settings |
| `scripts/build_local.sh` | `scripts/build.sh` | Build automation (adapted) |
| Documentation (selected) | `docs/` | Node operator focused docs |

### What Stays in Monorepo Only

- Faucet and Explorer applications (`tooling/`)
- Advanced CLI framework (`lib/cli/`)
- Infrastructure orchestration (`ops/`)
- Development analysis (`docs/dev/implementation/`)
- Chaos engineering (`chaos/`)
- Benchmarking framework (`bench/`)
- Terraform infrastructure (`infra/`)

## Access Control Strategy

### Monorepo Access
```yaml
Teams:
  core-developers: admin
  devops-team: maintain
  qa-team: write
  product-team: read
```

### Supernet Node Access
```yaml
Teams:
  core-developers: admin
  node-operators: read
  partners: read
  community: read (when public)
```

## Benefits of This Approach

### Development Efficiency ✅
- Maintain coordinated development in monorepo
- Preserve excellent CLI and automation tools
- Keep comprehensive testing and analysis framework
- Enable rapid iteration and integration testing

### Clean Distribution ✅
- Professional external presentation
- Focused documentation for node operators
- Simplified setup and deployment
- Clear separation of concerns

### Automated Synchronization ✅
- No manual maintenance overhead
- Consistent versioning and release process
- Automated testing and validation
- Clean commit history in both repositories

### Flexible Access Control ✅
- Different audiences for different purposes
- Controlled external visibility
- Professional stakeholder presentation
- Community-ready when appropriate

## Implementation Timeline

### Phase 1: Setup (Week 1)
- [x] Create repository structure script
- [x] Design automated sync workflows
- [ ] Set up separate GitHub repository
- [ ] Configure initial sync automation

### Phase 2: Validation (Week 2)
- [ ] Test manual sync process
- [ ] Validate build and deployment in separate repo
- [ ] Test automated sync workflows
- [ ] Document any edge cases or issues

### Phase 3: Production (Week 3)
- [ ] Enable automated daily sync
- [ ] Set up release process integration
- [ ] Configure proper access controls
- [ ] Train team on dual-repository workflow

## Usage Examples

### Daily Development
```bash
# Developer works in monorepo as usual
cd supernet-monorepo
./supernet-cli infra start --localnet
# ... develop features ...
git commit -m "feat: add new precompile"
git push
```

### Node Operator Setup
```bash
# External user uses clean supernet-node repository
git clone https://github.com/supernet/supernet-node.git
cd supernet-node
./scripts/start-local-network.sh
# ... clean, focused experience ...
```

### Release Management
```bash
# Releases happen in monorepo, sync automatically
cd supernet-monorepo
git tag v1.0.0-phase1
git push origin v1.0.0-phase1

# GitHub Actions automatically:
# 1. Syncs to supernet-node
# 2. Creates release PR
# 3. Builds release artifacts
# 4. Updates documentation
```

## Monitoring & Maintenance

### Sync Health Monitoring
- GitHub Actions status dashboard
- Automated sync success/failure notifications
- Regular audit of repository consistency
- Performance monitoring of sync operations

### Documentation Synchronization
- Automated updates to node operator documentation
- Version consistency checking
- Link validation between repositories
- Release notes generation

## Troubleshooting

### Common Issues

**Sync Failures**
```bash
# Check GitHub Actions logs
# Review conflicting file changes
# Manual resolution and re-sync
```

**Build Failures in Supernet Node**
```bash
# Validate dependencies in monorepo first
# Check for missing sync mappings
# Test build process locally
```

**Version Inconsistencies**
```bash
# Verify tag synchronization
# Check automated version updates
# Manual version reconciliation if needed
```

This dual-repository strategy addresses the original Phase 1 requirement for a separate `supernet-node` repository while preserving all the excellent development infrastructure we've built in the monorepo. It provides the perfect balance of development efficiency and professional external distribution.
