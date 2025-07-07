# Track A · Phase 2 — Advanced Local Cluster & Upgrade Drill (A-β)

**Directions (read before execution)**
1. Continue LOCAL-ONLY development; no cloud deployments yet.
2. **NO mocks, fallbacks, or temporary workarounds**.
3. All tasks must be automation-verifiable via CI, Kind, and GitHub Actions.
4. Follow Avalanche docs for Fuji/Testnet prep but remain in local Kind until Exit Criteria.

---

## 📚 Reference Docs & Best Practices
* Avalanche — Devnet with Custom VM: <https://docs.avax.network/tooling/create-avalanche-nodes/setup-devnet>
* Avalanche — Build First Avalanche L1 (local): <https://docs.avax.network/avalanche-l1s/build-first-avalanche-l1>
* Kubernetes-in-Docker (Kind) guide: <https://kind.sigs.k8s.io/>
* Docker Networking for Multi-Node setups: <https://docs.docker.com/config/containers/container-networking/>
* Chaos-Mesh best practices: <https://chaos-mesh.org/docs/introduction>

---

## ✅ Tasklist (hierarchical)

### 1 · Kind Cluster Orchestration
- [ ] **Provision Kind cluster** via `kind create cluster --config k8s/kind.yaml` (5 worker nodes).
- [ ] **Helm chart** `charts/supernetgo` deploying validator StatefulSet (replicas=5).
  - [ ] Each pod mounts PVC for chain data; hostPorts 9650/9651.
  - [ ] LivenessProbe: `/ext/health` every 10 s.
- [ ] **GitHub Action `kind-integration.yml`** spins Kind, installs Helm chart, runs smoke tests.

### 2 · Load & Stress Testing
- [ ] **Implement Locust load suite** `load/locustfile.py` generating tx flood (ERC-20 transfer).
  - [ ] Parameterise TPS via env `TARGET_TPS`.
- [ ] **Execute stress scenario** 50 → 250 → 500 TPS; ensure Kind nodes CPU < 80 % and mem < 75 %.
- [ ] Collect Prometheus metrics via kube-Prometheus-stack; Grafana dashboard `kind_perf.json`.

### 3 · Fork-less VM Upgrade Simulation
- [ ] **Implement VM v0.2** in subnet-evm fork (add dummy opcode `0x1fff`).
- [ ] **Kind Job `upgrade-orchestrator`** applies ConfigMap with new plugin; performs rolling restart of validators.<br/>&nbsp;&nbsp;- [ ] Expect block height continuity (no halt > 2 blocks).
- [ ] **E2E test** validates tx using opcode succeeds post-upgrade.

### 4 · Chaos Engineering
- [ ] Integrate **Chaos-Mesh** in Kind cluster.
  - [ ] Scenario `network-partition.yaml`: isolate 2 validators for 30 s; expect consensus health after 5 blocks.
  - [ ] Scenario `disk-fill.yaml`: fill /data to 90 %; confirm node gracefully panics and restarts.
- [ ] Gate in CI: chaos suite must pass to merge.

### 5 · Security Scanning & Static Analysis
- [ ] **Run Trivy** on Docker images in pipeline; fail on High/Critical.
- [ ] **Semgrep** ruleset for common Go vulns; coverage ≥ 90 % of repo.

### 6 · Documentation & DX
- [ ] Add `docs/kind-cluster.md` with step-by-step Kind setup and upgrade flow.
- [ ] Update `README.md` with badge for Kind CI status.
- [ ] Add Mermaid diagram illustrating rolling upgrade sequence.

---

### Exit Criteria (Phase 2)
- Kind cluster reaches height > 5 000 under 500 TPS sustained for 15 min.
- Rolling upgrade to VM v0.2 completes in < 5 min with zero consensus halts.
- Chaos-Mesh scenarios pass; metrics show recovery within SLO.
- CI pipeline (unit + integration + chaos) green on `main` branch.
