# Git Fork Remediation Tasklist - Critical Priority

## Overview
**Critical Issue:** The `avalanchego` and `subnet-evm` directories contain copied source code rather than proper git forks, preventing upstream tracking, security updates, and proper version control.

**Priority:** URGENT - Must be completed before Sprint 2 core implementation
**Risk Level:** HIGH - Affects long-term maintainability and security
**Impact:** Prevents merging upstream security fixes and feature updates

---

## 1. Current State Assessment

### 1.1 Analyze Current Repository Structure
- [ ] **Document current state of copied repositories**
  - [ ] Audit `core/avalanchego/` directory structure and contents
  - [ ] Audit `core/subnet-evm/` directory structure and contents
  - [ ] Identify any custom modifications made to copied source code
  - [ ] Document current commit history and any local changes
  - [ ] Assess impact of replacing copied directories with proper forks
  - [ ] Create backup of current modifications for migration

- [ ] **Identify dependencies and integration points**
  - [ ] Document how current build scripts reference the copied directories
  - [ ] Identify CI/CD pipelines that depend on current structure
  - [ ] Audit any custom scripts or configurations that reference local paths
  - [ ] Document integration with other monorepo components
  - [ ] Identify any hard-coded paths or assumptions about directory structure

---

## 2. GitHub Fork Creation

### 2.1 Create Proper GitHub Forks
- [ ] **Fork upstream repositories to organization**
  - [ ] Fork `https://github.com/ava-labs/avalanchego` to `ethanj/avalanchego`
  - [ ] Fork `https://github.com/ava-labs/subnet-evm` to `ethanj/subnet-evm`
  - [ ] Configure fork settings (issues, wikis, security alerts)
  - [ ] Set up branch protection rules on main/master branches
  - [ ] Configure GitHub Actions permissions for forks
  - [ ] Document fork relationships and upstream tracking procedures

- [ ] **Verify fork integrity and access**
  - [ ] Verify fork has complete commit history from upstream
  - [ ] Test clone access with proper SSH/HTTPS credentials
  - [ ] Verify GitHub Actions workflows are functional in forks
  - [ ] Test branch creation and push permissions
  - [ ] Validate that fork can receive upstream updates
  - [ ] Document fork management procedures and access controls

---

## 3. Repository Structure Migration

### 3.1 Choose Integration Strategy
- [ ] **Evaluate integration approaches**
  - [ ] **Option A: Git Subtrees** (Recommended)
    - Maintains single repository while tracking upstream
    - Allows easy merging of upstream changes
    - Preserves monorepo structure for build systems
    - Supports selective integration of upstream updates
  - [ ] **Option B: Git Submodules**
    - Separate repositories with pointer references
    - More complex for developers to work with
    - Requires careful coordination of updates
  - [ ] **Option C: Separate Repositories**
    - Completely separate from monorepo
    - Breaks current integration patterns
    - Requires significant build system changes

### 3.2 Implement Git Subtree Integration (Recommended)
- [ ] **Prepare for subtree integration**
  - [ ] Create feature branch for subtree integration work
  - [ ] Backup current `core/avalanchego` and `core/subnet-evm` directories
  - [ ] Document current custom modifications for reapplication
  - [ ] Test subtree commands in separate test repository
  - [ ] Prepare rollback procedures in case of issues
  - [ ] Coordinate with team on integration timeline

- [ ] **Execute subtree integration**
  - [ ] Remove current copied `core/avalanchego` directory
  - [ ] Add avalanchego as git subtree:
    ```bash
    git subtree add --prefix=core/avalanchego git@github.com:ethanj/avalanchego.git main --squash
    ```
  - [ ] Remove current copied `core/subnet-evm` directory
  - [ ] Add subnet-evm as git subtree:
    ```bash
    git subtree add --prefix=core/subnet-evm git@github.com:ethanj/subnet-evm.git main --squash
    ```
  - [ ] Verify subtree integration maintains directory structure
  - [ ] Test that build processes still function correctly

### 3.3 Reapply Custom Modifications
- [ ] **Migrate custom modifications to subtree branches**
  - [ ] Create custom branches in forked repositories
  - [ ] Reapply any custom modifications made to avalanchego
  - [ ] Reapply any custom modifications made to subnet-evm
  - [ ] Test that custom modifications work correctly
  - [ ] Document custom modification procedures for future updates
  - [ ] Create merge procedures for combining upstream and custom changes

---

## 4. Upstream Tracking and Update Procedures

### 4.1 Configure Upstream Tracking
- [ ] **Set up upstream remote tracking**
  - [ ] Configure upstream remotes in forked repositories:
    ```bash
    git remote add upstream https://github.com/ava-labs/avalanchego.git
    git remote add upstream https://github.com/ava-labs/subnet-evm.git
    ```
  - [ ] Test fetching from upstream repositories
  - [ ] Create automated scripts for upstream synchronization
  - [ ] Document procedures for manual upstream updates
  - [ ] Set up monitoring for upstream changes and security updates

- [ ] **Create update procedures and automation**
  - [ ] Create scripts for pulling upstream changes into forks
  - [ ] Create procedures for merging upstream changes with custom modifications
  - [ ] Implement automated testing for upstream integration
  - [ ] Create rollback procedures for problematic upstream updates
  - [ ] Document conflict resolution procedures
  - [ ] Set up notifications for critical upstream security updates

### 4.2 Establish Ongoing Maintenance Procedures
- [ ] **Create maintenance workflows**
  - [ ] Define regular schedule for checking upstream updates (weekly/bi-weekly)
  - [ ] Create testing procedures for validating upstream updates
  - [ ] Implement automated testing of custom modifications against upstream changes
  - [ ] Create documentation for resolving merge conflicts
  - [ ] Define criteria for accepting or rejecting upstream changes
  - [ ] Create escalation procedures for breaking upstream changes

---

## 5. Build System and Integration Updates

### 5.1 Update Build Scripts and Documentation
- [ ] **Verify and update build processes**
  - [ ] Test that all existing build scripts work with subtree structure
  - [ ] Update any hardcoded paths or assumptions about directory structure
  - [ ] Verify Docker builds work correctly with new structure
  - [ ] Test CI/CD pipelines with subtree integration
  - [ ] Update documentation references to reflect new structure
  - [ ] Create new developer onboarding procedures

- [ ] **Update development workflows**
  - [ ] Document procedures for working with subtrees in development
  - [ ] Create guidelines for making changes to subtree code
  - [ ] Update branching strategies to account for subtree management
  - [ ] Create procedures for testing changes before subtree integration
  - [ ] Document collaboration workflows for team development
  - [ ] Update IDE configuration guides for subtree development

### 5.2 Validation and Testing
- [ ] **Comprehensive testing of new structure**
  - [ ] Test complete build process from clean checkout
  - [ ] Verify all existing functionality works with subtree structure
  - [ ] Test local development environment setup procedures
  - [ ] Validate CI/CD pipeline functionality with new structure
  - [ ] Test deployment procedures with subtree-based builds
  - [ ] Verify no functionality has been lost in migration

---

## 6. Documentation and Knowledge Transfer

### 6.1 Update Project Documentation
- [ ] **Update all relevant documentation**
  - [ ] Update README.md with new repository structure explanation
  - [ ] Update developer setup guides with subtree procedures
  - [ ] Document subtree management procedures and best practices
  - [ ] Update troubleshooting guides with subtree-specific issues
  - [ ] Create FAQ section for common subtree questions
  - [ ] Update contributing guidelines for subtree development

- [ ] **Create training materials**
  - [ ] Create video or written tutorials for subtree workflow
  - [ ] Document common subtree commands and procedures
  - [ ] Create troubleshooting guide for subtree issues
  - [ ] Document best practices for maintaining custom modifications
  - [ ] Create escalation procedures for complex upstream conflicts
  - [ ] Add subtree management to onboarding checklist

---

## Critical Success Criteria

### Must-Have Outcomes
- [ ] Proper git forks created and accessible
- [ ] Subtree integration maintains all current functionality
- [ ] Build processes work without modification
- [ ] Development workflow is documented and understood
- [ ] Upstream tracking is functional and tested

### Quality Gates
- [ ] All existing tests pass with new structure
- [ ] Complete build process works from clean checkout
- [ ] Documentation is updated and comprehensive
- [ ] Team understands new workflow procedures
- [ ] Rollback procedures are tested and documented

### Risk Mitigation
- [ ] Backup procedures are in place and tested
- [ ] Rollback procedures are documented and validated
- [ ] Alternative approaches are identified if subtrees fail
- [ ] Team training is complete before full migration
- [ ] Minimal disruption to ongoing development work

---

## Timeline and Dependencies

**Estimated Effort:** 3-5 days (24-40 hours)
**Priority:** URGENT - Blocks Sprint 2 implementation
**Dependencies:**
- Access to create GitHub forks
- Team coordination for migration timing
- Understanding of current custom modifications

**Critical Path:**
1. Day 1: Assessment and fork creation
2. Day 2: Subtree integration and testing
3. Day 3: Custom modification migration
4. Day 4: Documentation and validation
5. Day 5: Team training and handoff

**Blocking Items for Sprint 2:**
- Cannot safely implement custom precompiles without proper upstream tracking
- Security updates and bug fixes from Avalanche Labs cannot be integrated
- Long-term maintainability is severely compromised

---

**Note:** This remediation MUST be completed before proceeding with Sprint 2 precompile implementation to ensure long-term project sustainability and security.
