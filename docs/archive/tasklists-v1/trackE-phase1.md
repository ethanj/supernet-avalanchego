# Track E · Phase 1 — CI Smoke Tests & Observability Bootstrap (E-α)

**Directions (read before execution)**
1. GREENFIELD: absolutely **NO mocks, fallbacks, or temporary workarounds** anywhere.
2. All work runs **locally** in Docker / Kind until exit criteria pass.
3. Every checkbox must be CI-verifiable via GitHub Actions.
4. Extensively reference Avalanche docs @Avalanche and leverage open-source DevOps stacks.

---

## 📚 Reference Docs & Best Practices
* Avalanche Network Runner CI examples: <https://github.com/ava-labs/avalanche-network-runner/actions>
* Prometheus Operator docs: <https://github.com/prometheus-operator/prometheus-operator>
* Grafana Loki & Tempo stack: <https://grafana.com/oss/>
* GitHub Actions cache & matrix best practices

---

## ✅ Tasklist (hierarchical)

### 1 · CI Pipeline Foundation
- [ ] **Create `ci/` directory** housing workflow templates.
- [ ] **GitHub Action `localnet-smoke.yml`**
  - [ ] Spin up LocalNet via `make localnet-start`.
  - [ ] Run `scripts/smoke_health.sh` polling `/ext/health` until `healthy: true`.
  - [ ] Execute 10 sample transactions using `cast send`.
  - [ ] Teardown network.
- [ ] Add status badge to repo `README.md`.

### 2 · Observability Stack (Local)
- [ ] **Prometheus Operator on Kind** via Helm chart `kube-prometheus-stack`.
- [ ] Scrape SupernetGo `/metrics`; include `knn_queries_total`, `pox_receipts_total`.
- [ ] **Grafana** provision dashboard `dashboards/localnet_overview.json` with CPU, mem, block height, tx throughput panels.
- [ ] **Loki** for structured logs; integrate with Promtail sidecars in validator pods.

### 3 · Alerting Basics
- [ ] Alert rules:
  - [ ] `BlockHeightStall`: no new blocks 30 s.
  - [ ] `HighP95Latency`: P95 tx > 1 s for 5 m.
- [ ] Alertmanager config routing to Slack channel `#alerts-localnet` via webhook.

### 4 · Documentation & Runbooks
- [ ] Write `docs/ops/localnet-runbook.md` covering alert playbooks.
- [ ] Add diagram of metrics pipeline (Mermaid).

### 5 · Security & Quality Gates
- [ ] Enable Dependabot security updates for GitHub Actions & Dockerfiles.
- [ ] Configure CodeQL workflow for Go, Node, Rust.

---

### Exit Criteria (Phase 1)
- GitHub Action `localnet-smoke.yml` green on `main`.
- Prometheus & Grafana dashboards render locally with live metrics.
- Slack alerts fire when pausing validator container and auto-resolve on resume.
