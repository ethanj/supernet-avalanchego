# SuperNet Phase Coordination Matrix v2.0

## Executive Summary

This document provides a comprehensive coordination framework for SuperNet's 27-week development program, mapping **all inter-track dependencies** across three phases. While Phase 1 focuses on parallel bootstrapping with key handoffs, **Phases 2 and 3 have significant integration cascades** that require careful coordination.

## Key Coordination Patterns

- **Phase 1 (α)**: Bootstrap dependencies - I-VM spec, LocalNet, foundational precompiles
- **Phase 2 (β)**: Integration cascades - contract-precompile integration, SDK-contract binding
- **Phase 3 (γ/GA)**: Convergence dependencies - all tracks funnel into Fuji deployment

---

## Phase 1 (α) - Weeks 1-9: Foundation Bootstrap

### Sub-Phase 1.1 (Weeks 1-3): Infrastructure Bootstrap
**Autonomous Work - No Inter-Track Dependencies**

| Track | Focus | Key Deliverables |
|-------|-------|------------------|
| **A** | LocalNet Setup | Kind cluster, AvalancheGo fork, basic CI |
| **B** | Development Environment | GPU setup, faiss integration, basic k-NN |
| **C** | Contract Framework | Foundry setup, ERC templates, basic testing |
| **D** | SDK Architecture | TypeScript scaffolding, web3 integration |
| **E** | DevOps Foundation | Docker setup, monitoring stack, basic CI |

### Sub-Phase 1.2 (Weeks 4-6): Core Implementation
**Critical Dependency: Track A → Track B (I-VM Specification)**

| Track | Dependencies | Deliverables | Coordination Points |
|-------|-------------|--------------|-------------------|
| **A** | None | **I-VM Specification** → Track B | Week 4: I-VM spec delivery |
| **B** | ← Track A (I-VM) | Native precompile integration | Week 5: I-VM implementation review |
| **C** | None | AccessCap contracts, basic PoX | None |
| **D** | None | TypeScript SDK core | None |
| **E** | None | Testcontainers framework | None |

**Integration Checkpoints:**
- Week 4 End: I-VM specification handoff (Track A → Track B)
- Week 5 Mid: I-VM implementation review (Joint A-B meeting)
- Week 6 End: LocalNet validation (All tracks test against Track A)

### Sub-Phase 1.3 (Weeks 7-9): Integration & Testing
**Soft Dependencies: All Tracks → Track A (LocalNet)**

| Track | Dependencies | Focus | Integration Testing |
|-------|-------------|-------|-------------------|
| **A** | None | LocalNet stabilization | Provides test environment |
| **B** | Track A LocalNet | Precompile validation | Tests against LocalNet |
| **C** | Track A LocalNet | Contract deployment | Tests against LocalNet |
| **D** | Track A LocalNet | SDK integration testing | Tests against LocalNet |
| **E** | Track A LocalNet | CI/CD pipeline completion | Tests against LocalNet |

---

## Phase 2 (β) - Weeks 10-18: Integration Cascades

### Sub-Phase 2.1 (Weeks 10-12): Independent Development
**Autonomous Work - Minimal Dependencies**

| Track | Focus | Key Deliverables |
|-------|-------|------------------|
| **A** | Genesis & Fork Management | Genesis configuration, fork detection |
| **B** | Bulk Lane Implementation | Dual-lane architecture, fee benchmarking |
| **C** | PoX Architecture | PoX router design, fee split contracts |
| **D** | Multi-Language SDKs | Rust and Python SDK development |
| **E** | Advanced DevOps | Load testing, chaos engineering setup |

### Sub-Phase 2.2 (Weeks 13-15): Contract-Precompile Integration
**Critical Dependency: Track C → Track B (PoX-kNN Integration)**

| Track | Dependencies | Deliverables | Coordination Points |
|-------|-------------|--------------|-------------------|
| **A** | None | Network stability improvements | None |
| **B** | None | Bulk lane precompile ready | Week 13: Precompile API finalization |
| **C** | ← Track B (k-NN API) | **PoX-kNN Integration** | Week 14: Integration testing |
| **D** | None | Cross-language parity matrix | None |
| **E** | None | Performance benchmarking | None |

**Integration Checkpoints:**
- Week 13 End: k-NN precompile API finalization (Track B → Track C)
- Week 14 Mid: PoX-kNN integration testing (Joint B-C session)
- Week 15 End: Contract-precompile validation (B-C integration complete)

### Sub-Phase 2.3 (Weeks 16-18): SDK Integration & Phase 2 Convergence
**Soft Dependencies: Track D → Track C (Contract Integration)**

| Track | Dependencies | Focus | Integration Testing |
|-------|-------------|-------|-------------------|
| **A** | None | Phase 2 preparation | Provides Phase 2 environment |
| **B** | None | Load testing completion | Performance validation |
| **C** | Track B integration | Contract optimization | Provides APIs to Track D |
| **D** | Track C contracts | **SDK-Contract Integration** | Tests against Track C contracts |
| **E** | All tracks | **Cross-Track Testing Framework** | Tests integration points |

---

## Phase 3 (γ/GA) - Weeks 19-27: Fuji Convergence

### Sub-Phase 3.1 (Weeks 19-21): Pre-Fuji Preparation
**Autonomous Work - Final Development**

| Track | Focus | Key Deliverables |
|-------|-------|------------------|
| **A** | Fuji Deployment Preparation | Terraform modules, validator setup |
| **B** | Production Features | ANN engine, context graph, zk-Access |
| **C** | Governance Implementation | Governor contracts, Margin-Keeper oracle |
| **D** | Production SDKs | Browser wallet, final SDK releases |
| **E** | Production Monitoring | Observability stack, incident response |

### Sub-Phase 3.2 (Weeks 22-24): Fuji Integration Pipeline
**Critical Dependencies: All Tracks → Track A (Fuji Deployment)**

| Track | Dependencies | Deliverables | Coordination Points |
|-------|-------------|--------------|-------------------|
| **A** | None | **Fuji Subnet Deployment** | Week 22: Fuji infrastructure ready |
| **B** | ← Track A (Fuji) | **Fuji Precompile Integration** | Week 23: Precompile deployment |
| **C** | ← Track A (Fuji) | **Fuji Contract Deployment** | Week 23: Contract deployment |
| **D** | ← Track A (Fuji) | **Fuji SDK Integration** | Week 24: SDK Fuji configuration |
| **E** | ← Track A (Fuji) | **Fuji Monitoring Stack** | Week 24: Observability deployment |

**Integration Checkpoints:**
- Week 22 End: Fuji subnet operational (Track A foundation)
- Week 23 Mid: Precompile + Contract deployment (Joint A-B-C session)
- Week 24 End: Full stack integration (All tracks operational on Fuji)

### Sub-Phase 3.3 (Weeks 25-27): Validation & Handoff
**Convergence: All Tracks → Unified Fuji Validation**

| Track | Dependencies | Focus | Validation Activities |
|-------|-------------|-------|---------------------|
| **A** | All tracks | **Fuji Stability** | Network performance, validator health |
| **B** | Track A Fuji | **Performance Validation** | Load testing, SLO verification |
| **C** | Track A Fuji | **Governance Testing** | On-chain proposals, oracle validation |
| **D** | Track A Fuji | **SDK Validation** | End-to-end user workflows |
| **E** | Track A Fuji | **Production Readiness** | Incident response, monitoring validation |

---

## Cross-Phase Integration Patterns

### Phase 1 → Phase 2 Handoffs
1. **I-VM Specification** (Track A → Track B): Complete specification with implementation examples
2. **LocalNet Environment** (Track A → All): Stable test environment with CI integration
3. **Base Contracts** (Track C → Track D): Core contract interfaces for SDK development

### Phase 2 → Phase 3 Handoffs
1. **Contract-Precompile Integration** (Track B + Track C → Track A): Tested integration for Fuji deployment
2. **SDK-Contract Binding** (Track C + Track D → Track A): Complete SDK with contract integration
3. **Testing Framework** (Track E → All): Comprehensive test suite for Fuji validation

### Phase 3 Convergence Points
1. **Fuji Infrastructure** (Track A → All): Production-ready Fuji deployment
2. **Integrated Stack** (All Tracks → Track A): Full stack validation on Fuji
3. **Production Handoff** (All Tracks → Mainnet): Audit-ready, production-grade system

---

## Coordination Mechanisms

### Weekly Cross-Track Meetings
- **Monday**: Leadership sync (Track leads + Program Manager)
- **Wednesday**: Technical integration review (Active dependency pairs)
- **Friday**: Weekly retrospective and upcoming dependency planning

### Sub-Phase Integration Sessions
- **Week 4**: I-VM specification handoff (Track A → Track B)
- **Week 14**: PoX-kNN integration (Track B ↔ Track C)
- **Week 23**: Fuji deployment coordination (Track A → All)

### Dependency Management
- **Blocking Dependencies**: Formal handoff with acceptance criteria
- **Soft Dependencies**: Coordination checkpoints with fallback plans
- **Integration Dependencies**: Joint testing sessions with shared success criteria

### Risk Mitigation
- **20% Buffer Time**: Built into each sub-phase for dependency delays
- **Parallel Development**: Where possible, reduce sequential dependencies
- **Early Integration**: Test integration points before formal handoffs

---

## Success Metrics

### Phase 1 Success
- [ ] I-VM specification delivered and implemented
- [ ] LocalNet operational with all tracks integrated
- [ ] Base contracts and SDKs functional

### Phase 2 Success
- [ ] Contract-precompile integration complete
- [ ] SDK-contract binding operational
- [ ] Cross-track testing framework implemented

### Phase 3 Success
- [ ] Fuji deployment stable and performant
- [ ] All tracks validated on Fuji
- [ ] Production handoff criteria met

### Overall Program Success
- [ ] 27-week timeline maintained
- [ ] All inter-track dependencies resolved
- [ ] Production-ready system delivered
- [ ] Audit and security requirements met

---

## Document Version History

- **v1.0**: Initial Phase 1 dependency mapping
- **v2.0**: Comprehensive 3-phase dependency mapping with integration cascades and convergence patterns
