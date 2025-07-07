# Track A · Phase 1 — Local Dev Bootstrap (A-α) v2.0

**Coordination Reference**: Phase 1 Sub-Phases 1.1, 1.2, 1.3
**Critical Dependencies**: Provides I-VM spec to Track B, LocalNet to all tracks
**Integration Points**: Week 3 (LocalNet), Week 6 (I-VM spec), Week 9 (Full stack)

**Directions (read before execution)**
1. THIS IS GREENFIELD WORK — ABSOLUTELY **NO mocks, fallbacks, or temporary workarounds** in the codebase.
2. All development occurs **locally** using Docker containers + Avalanche-CLI until Phase 1 exit criteria are met.
3. Every task must be **automation-verifiable** (GitHub Actions, Make targets, scripted health-checks).
4. **COORDINATION CRITICAL**: I-VM spec must be delivered by Week 6 to unblock Track B.

---

## 📚 Reference Docs & Best Practices
* Avalanche Builder Hub — Deploy on Local Network: <https://docs.avax.network/build/subnet/deploy/local-subnet>
* Avalanche-CLI Commands: <https://docs.avax.network/tooling/avalanche-cli>
* Docker Build Best Practices (multi-stage): <https://docs.docker.com/build/building/multi-stage/>
* Awesome Subnet resources: <https://github.com/itinance/avalanche-awesome-subnet>

---

## ✅ Sub-Phase 1.1: Infrastructure Bootstrap (Weeks 1-3)
**Autonomous Work - No Dependencies**

### 1 · Workstation Prerequisites
- [ ] **Install Avalanche-CLI (latest release)**
  - [ ] Verify `avalanche --version` ≥ referenced in docs (pin commit hash in `scripts/versions.sh`).
  - [ ] Create automated version verification script `scripts/check_versions.sh`.
- [ ] **Install Docker Desktop / Docker Engine**
  - [ ] Enable experimental BuildKit & IPv6 (per "Run with Docker" guide).
  - [ ] Verify multi-platform build support (linux/amd64, linux/arm64).
- [ ] **Install Go 1.22** with `asdf` or `gvm`; add `$GOPATH/bin` to `PATH`.
  - [ ] Create `.tool-versions` file for asdf compatibility.

### 2 · Repository Scaffolding
- [ ] **Create mono-repo** `github.com/supernet/supernet-chain`
  - [ ] Add `dirs`: `cmd/`, `scripts/`, `docker/`, `docs/`, `.github/workflows/`, `specs/`.
  - [ ] Commit Apache-2.0 licence with copyright headers template.
  - [ ] Create `CONTRIBUTING.md` with development workflow.
- [ ] **Initialize Go module** (`go mod init github.com/supernet/supernet-chain`).
- [ ] **Add GitHub Issue templates** for feature/bug/security with proper labels.
- [ ] **Create development environment**: Docker Compose with hot-reload support.

### 3 · Fork Strategy & Upstream Management
**DECOMPOSED from original "Fork & Vendor Core Upstreams"**

- [ ] **Research upstream dependency strategy**
  - [ ] Analyze AvalancheGo versioning and release cadence.
  - [ ] Document subnet-evm compatibility matrix.
  - [ ] Create upstream tracking spreadsheet with commit SHAs.
- [ ] **Fork `ava-labs/avalanchego`** → `supernet/avalanchego`
  - [ ] Create `supernet-main` branch for our modifications.
  - [ ] Tag baseline commit used (`AVALANCHEGO_VERSION`) in `scripts/versions.sh`.
  - [ ] Set up automated upstream sync workflow.
- [ ] **Fork `ava-labs/subnet-evm`** → `supernet/subnet-evm`
  - [ ] Point `go.mod` to local AvalancheGo fork.
  - [ ] Create `supernet-main` branch for precompile additions.
  - [ ] Document modification strategy for precompile integration.
- [ ] **Create version synchronization automation**
  - [ ] Script to update all version references consistently.
  - [ ] Validation script to ensure version compatibility.
  - [ ] Document merge strategy for upstream changes.

### 4 · Local Development Infrastructure
- [ ] **Create unified Docker development environment**
  - [ ] Multi-stage Dockerfile for SupernetGo with hot-reload.
  - [ ] Docker Compose with services: node, monitoring, testing.
  - [ ] Volume mounts for live development with file watchers.
- [ ] **Developer tooling setup**
  - [ ] Pre-commit hooks via `lefthook` running `go fmt` & `staticcheck`.
  - [ ] VSCode Devcontainer with Go extensions + Docker.
  - [ ] Hot-reload with `air` for live development.

**Integration Point**: Development environment ready for all tracks

---

## ✅ Sub-Phase 1.2: Core Implementation (Weeks 4-6)
**Dependencies: None | Provides: I-VM spec to Track B, LocalNet to all**

### 5 · I-VM Specification & Interface Design
**CRITICAL NEW SECTION - Required for Track B**

- [ ] **Define I-VM v0.9 specification document**
  - [ ] gRPC interface for precompile registration (`RegisterPrecompile`, `UnregisterPrecompile`).
  - [ ] Gas metering abstraction layer for custom precompiles.
  - [ ] Precompile versioning and compatibility system.
  - [ ] Error handling and fallback mechanisms.
- [ ] **Implement I-VM gRPC interface**
  - [ ] Protocol buffer definitions for precompile management.
  - [ ] Go server implementation with proper validation.
  - [ ] Client library for precompile developers.
- [ ] **Create gas metering framework**
  - [ ] Abstract gas cost calculation interface.
  - [ ] Dynamic gas pricing based on execution complexity.
  - [ ] Integration with Avalanche fee mechanism.
- [ ] **Document upgrade and compatibility matrix**
  - [ ] Precompile API versioning strategy.
  - [ ] Backward compatibility guarantees.
  - [ ] Migration procedures for breaking changes.

### 6 · Local Subnet Creation & Configuration
- [ ] **Define comprehensive subnet specification**
  - [ ] Subnet spec YAML (`config/supernet-subnet.yaml`) with complete parameters.
  - [ ] VM type: `Subnet-EVM` with precompile slots reserved.
  - [ ] Gas token: `SUPER` (18 decimals) with proper genesis allocation.
  - [ ] Precompile address space allocation (0x200-0x2FF reserved).
- [ ] **Automate subnet lifecycle management**
  - [ ] `make subnet-create` with validation and error handling.
  - [ ] `make localnet-start` with health checks and retry logic.
  - [ ] `make localnet-stop` with graceful shutdown.
  - [ ] `make localnet-reset` for clean state development.
- [ ] **Implement comprehensive health checking**
  - [ ] `scripts/health_check.sh` with multi-endpoint validation.
  - [ ] API endpoint health (`/ext/info`, `/ext/health`).
  - [ ] Block production verification (height progression).
  - [ ] Network consensus health (validator participation).

### 7 · Integration Testing Framework
**NEW SECTION - Required for cross-track testing**

- [ ] **Create shared integration test framework**
  - [ ] Testcontainers-based testing infrastructure.
  - [ ] Shared test utilities for all tracks.
  - [ ] Common fixtures and test data management.
- [ ] **Implement cross-track test orchestration**
  - [ ] Test coordination between tracks.
  - [ ] Shared test state management.
  - [ ] Integration test reporting and metrics.

**Integration Point**: I-VM spec published, LocalNet operational for all tracks

---

## ✅ Sub-Phase 1.3: Integration & Testing (Weeks 7-9)
**Dependencies: Track B precompiles, Track C contracts, Track D SDK**

### 8 · Containerization & Production Readiness
- [ ] **Multi-stage Dockerfile optimization**
  - [ ] Stage 1: Builder with Go 1.22, multi-platform support.
  - [ ] Stage 2: Minimal runtime with scratch/distroless base.
  - [ ] Static linking verification and dependency audit.
  - [ ] Image size optimization (target ≤ 50 MB).
- [ ] **Production Docker Compose configuration**
  - [ ] Services: 5 validators with persistent storage.
  - [ ] Network configuration with proper service discovery.
  - [ ] Resource limits and health checks.
  - [ ] Log aggregation and rotation.
- [ ] **Cross-platform build system**
  - [ ] Make target `docker-build` with multi-arch support.
  - [ ] Automated tagging and versioning.
  - [ ] Registry push automation for CI/CD.

### 9 · Comprehensive Testing Suite
- [ ] **Unit testing with high coverage**
  - [ ] Snowman++ configuration testing (≥ 90% coverage).
  - [ ] I-VM interface testing with mocks.
  - [ ] Gas metering logic validation.
  - [ ] Error handling and edge cases.
- [ ] **Integration testing with real components**
  - [ ] LocalNet deployment and validation.
  - [ ] Cross-track integration with Track B precompiles.
  - [ ] Full-stack testing with Track C contracts and Track D SDK.
- [ ] **Performance and load testing**
  - [ ] Block production under load (target 250 TPS).
  - [ ] Memory usage and resource consumption.
  - [ ] Network partition recovery testing.

### 10 · Observability & Monitoring
- [ ] **Comprehensive metrics collection**
  - [ ] Prometheus metrics for all core components.
  - [ ] Custom metrics for I-VM and precompile usage.
  - [ ] Performance metrics (latency, throughput, errors).
- [ ] **Grafana dashboard and alerting**
  - [ ] LocalNet overview dashboard with key metrics.
  - [ ] Alert rules for consensus health and performance.
  - [ ] Automated alert testing and validation.
- [ ] **Logging and tracing**
  - [ ] Structured logging with consistent format.
  - [ ] Distributed tracing for cross-component requests.
  - [ ] Log aggregation and searchability.

### 11 · Documentation & Developer Experience
- [ ] **Comprehensive developer documentation**
  - [ ] Step-by-step setup guide with troubleshooting.
  - [ ] I-VM specification with examples and best practices.
  - [ ] API documentation with OpenAPI/Swagger specs.
- [ ] **Developer tooling and automation**
  - [ ] Code generation for I-VM interfaces.
  - [ ] Testing utilities and helper scripts.
  - [ ] Development workflow automation.
- [ ] **Cross-track coordination documentation**
  - [ ] Integration guides for other tracks.
  - [ ] Shared resource usage guidelines.
  - [ ] Troubleshooting common integration issues.

**Integration Point**: Full-stack demo operational with all tracks

---

## Exit Criteria (Phase 1)
- [ ] **Technical Deliverables**
  - [ ] Local Docker Compose network with 5 validators reaches height > 1,000 in < 5 min.
  - [ ] I-VM v0.9 specification complete and validated by Track B integration.
  - [ ] Integration testing framework operational with >95% test pass rate.
  - [ ] `make test` passes with ≥ 90% unit coverage; integration tests green.
- [ ] **Operational Readiness**
  - [ ] Prometheus + Grafana containers running; alerts trigger properly.
  - [ ] Docker image size ≤ 50 MB and Trivy scan reports 0 High/Critical CVEs.
  - [ ] Cross-track integration successful with Tracks B, C, D.
- [ ] **Documentation & Coordination**
  - [ ] All developer documentation complete and validated.
  - [ ] Cross-track handoff procedures documented and tested.
  - [ ] Performance benchmarks established and documented.

---

## Coordination Checkpoints

### Week 3 Checkpoint: Infrastructure Ready
- [ ] LocalNet operational and accessible to all tracks
- [ ] Development environment documentation complete
- [ ] Cross-track development support available

### Week 6 Checkpoint: I-VM Specification Complete
- [ ] I-VM v0.9 specification published and reviewed
- [ ] Track B can begin precompile implementation
- [ ] Integration testing framework ready

### Week 9 Checkpoint: Full Integration
- [ ] All tracks integrated on LocalNet
- [ ] Cross-track testing complete
- [ ] Performance benchmarks met
- [ ] Ready for Phase 2 progression

---

*This document aligns with the Phase Coordination Matrix and provides autonomous implementation guidance for Track A while supporting cross-track dependencies.*
