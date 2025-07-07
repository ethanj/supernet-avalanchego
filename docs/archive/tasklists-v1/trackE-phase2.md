# Track E · Phase 2 — Staging Upgrade Rehearsal & Chaos Testing (E-β)

**Directions (read before execution)**
1. Remain LOCAL (Kind) but simulate rolling upgrades & failures.
2. **NO mocks, fallbacks, or temporary workarounds**.
3. All tasks must be automated via CI.

---

## 📚 Reference Docs & Best Practices
* Avalanche VM upgrade procedure: <https://docs.avax.network/avalanche-l1s/upgrade-vms>
* Chaos Mesh docs: <https://chaos-mesh.org/docs/>
* Argo Rollouts strategy examples
* kube-prometheus-stack SLO dashboards

---

## ✅ Tasklist (hierarchical)

### 1 · Staging Environment
- [ ] Create Kind profile `kind-upgrade.yaml` with 7 validator nodes.
- [ ] Helm chart values `image.tag` paramised via `helm upgrade`.

### 2 · Rolling Upgrade Job
- [ ] Kubernetes Job `upgrade-orchestrator` pulling new SupernetGo image, updating validators one at a time.
- [ ] Use `kubectl rollout status` to verify each pod healthy.
- [ ] Post-upgrade, run `scripts/upgrade_validation.sh` ensuring block height continuity.

### 3 · Chaos Experiments
- [ ] Define Chaos Mesh `pod-kill.yaml` killing random validator every 2 m for 30 m.
- [ ] Define `network-delay.yaml` injecting 500 ms latency between two nodes.
- [ ] CI workflow `kind-chaos.yml` runs both experiments, asserts SLO: consensus throughput drop < 15 %.

### 4 · Alert Runbooks & Auto Remediation
- [ ] Implement Kubernetes `Keda` scaler to auto-add validator when quorum risk detected.
- [ ] Document runbook `docs/ops/upgrade_chaos_runbook.md`.

### 5 · Security Checks
- [ ] Enable Falco runtime security in Kind; alert on unexpected syscalls.
- [ ] Integrate Trivy image scan step in upgrade pipeline.

---

### Exit Criteria (Phase 2)
- Rolling upgrade completes < 10 min, zero consensus halt > 2 blocks.
- Chaos suite passes with throughput drop < 15 %.
- Falco & Trivy report 0 High issues.
