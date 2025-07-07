# Track T-1 · Core Chain ✚ Stateful Precompile — Phase-1 Tasklist (v3)

*Everything in this list **MUST** be production-grade — no mocks, fallbacks or temporary work-arounds are allowed at any stage.*

---

## ☑️  Sprint 1 — Project Bootstrap & Fork Alignment

- [ ] **Clone & Fork Upstreams**
  - [ ] Fork `ava-labs/avalanchego` ➜ `supernet-avalanchego` (private)
  - [ ] Fork `ava-labs/subnet-evm` ➜ `supernet-subnet-evm` (private)
- [ ] **Create Mono-repo Skeleton** (`/core`, `/ops`, `/tooling`)
  - [ ] Import Git history as subtree in `/core/avalanchego`
  - [ ] Enable GitHub Actions lint + unit matrix (Go 1.23)
- [ ] **Define Branch Strategy**
  - [ ] Protect `main`; create `t1-core` branch
  - [ ] Require status checks: `lint`, `unit`, `bench`
- [ ] **Set up Local Dev Environment**
  - [ ] Dockerfile for Go 1.23 + `build-base`
  - [ ] VS Code `devcontainer.json`
  - [ ] Pre-commit hooks: `golangci-lint`, `go vet`
- [ ] **Read Upstream Docs**
  - [ ] AvalancheGo README, build-scripts
  - [ ] subnet-evm `PRECOMPILES.md`
  - [ ] @Avalanche CLI quick-start — local L1 deploy

---

## ☑️  Sprint 2 — KV Stateful Precompile Implementation

- [ ] **Draft Precompile Spec** (`specs/kv_precompile.md`)
  - [ ] Function list: `put(bytes key, bytes val)`, `get(bytes key)`, `delete(bytes key)`
  - [ ] Gas schedule (@Avalanche EVM spec §Precompiles)
  - [ ] Re-entrancy & storage collision analysis
- [ ] **Code Implementation** (inside `subnet-evm/precompiles/kvstore`)
  - [ ] Scaffold Go module & wire into precompile registry
  - [ ] Implement opcode handlers
  - [ ] Add replay-protection & input size guards
- [ ] **Unit Tests (>= 95 % coverage)**
  - [ ] Golden-path CRUD
  - [ ] Overflow / bad input fuzz
  - [ ] Re-entrancy denial
- [ ] **Build ABI & Go bindings** via `abigen` ➜ publish `build/kvstore.abi.json`
- [ ] **Smoke-deploy**: single-node local `avalanchego` w/ new precompile; call through Hardhat script

---

## ☑️  Sprint 3 — LocalNet (5 Validators) & Performance Bench

- [ ] **Genesis Generator Script** (`scripts/genesis_kv.py`)
  - [ ] Embed precompile address + gas schedule
  - [ ] Allocate 5 funded validator keys
- [ ] **Docker-Compose Environment** (`compose/localnet.yaml`)
  - [ ] 5 `avalanchego` containers + one Prometheus sidecar
  - [ ] Health-check endpoints exposed
- [ ] **Avalanche-CLI Integration**
  - [ ] `avalanche network start --config compose`
  - [ ] Document start/stop commands in `README.md`
- [ ] **Load-Test Harness** (`bench/kv_benchmark`)
  - [ ] Use [ava-labs/ava-bench](https://github.com/ava-labs/ava-bench) or k6
  - [ ] Target ≥ 250 TPS sustained for 2 min
  - [ ] Capture latency p95, p99
- [ ] **Expose Metrics**
  - [ ] Enable `--http-prometheus-enabled` flag
  - [ ] Add custom histogram for precompile gas used

---

## ☑️  Sprint 4 — Stability, Docs & Handoff

- [ ] **Integration Tests (CI pipeline)**
  - [ ] Spin up LocalNet inside GitHub Actions service-container
  - [ ] Run Hardhat script that completes 50 put/get/delete ops
  - [ ] Fail build if any RPC error code != 0
- [ ] **Prometheus → Grafana Dashboard JSON** committed under `/ops/grafana/kv_dashboard.json`
- [ ] **API/ABI Documentation**
  - [ ] Autogenerate `docs/abi/kvstore.md` from NatSpec comments
  - [ ] Link gas-cost table (@Avalanche docs)
  - [ ] Write migration notes for downstream SDK (T-2)
- [ ] **Release Tag** `v1.0.0-phase1-alpha`
  - [ ] GPG-signed tag
  - [ ] Attach binary artifacts (`avalanchego`, `genesis.json`, `docker-compose.yml`)
- [ ] **Handoff Package**
  - [ ] Share ABI + RPC endpoint with T-2 Tooling & T-3 Ops

---

## Stretch Goals (non-blocking)

- [ ] Multi-key partitioned namespace (`put(bytes32 keyspace, bytes key, bytes val)`)
- [ ] Enable EIP-1559 dynamic fees preview build

---

*All tasks above require deterministic CI and reproducible Docker builds. Any PR that introduces a failing linter, flaky test, or non-deterministic output **must be rejected**.*
