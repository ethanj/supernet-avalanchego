# Track E · Phase 3 — 24×7 Ops, Stake Dashboard & Upgrade Executor (E-GA)

**Directions (read before execution)**
1. Advance after Phase 2 chaos runs stable for 1 week.
2. **NO mocks, fallbacks, or temporary workarounds**; production ops.
3. Integrate with Fuji Testnet stack; prepare for mainnet.

---

## 📚 Reference Docs & Best Practices
* PagerDuty Terraform provider: <https://registry.terraform.io/providers/PagerDuty/pagerduty/latest>
* Grafana Stack dashboards JSON provisioning
* Avalanche P-Chain validator API docs: <https://docs.avax.network/build/apis/p-chain>
* Stake-weighted slashing monitoring (blog)

---

## ✅ Tasklist (hierarchical)

### 1 · PagerDuty & On-Call
- [ ] Terraform config `infra/terraform/pagerduty` creating service `Supernet-Prod`.
- [ ] Schedule rotation; import PagerDuty escalation policy into Alertmanager.

### 2 · Stake & Economics Dashboard
- [ ] Build Grafana dashboard `dashboards/stake_overview.json`: stake distribution, APR, burn %, GM.
- [ ] Backfill data via Prometheus exporter hitting P-Chain JSON-RPC `platform.getCurrentValidators`.
- [ ] Add BigQuery sink for long-term analytics.

### 3 · Upgrade Executor Automation
- [ ] GitHub Action `upgrade-executor.yml` triggered by Governance proposal merge:
  - [ ] Builds new SupernetGo/subnet-evm binaries.
  - [ ] Generates P-Chain VM upgrade tx JSON and posts to Slack for multisig sign-off.
- [ ] Store artifacts in S3 versioned bucket.

### 4 · Incident Management Playbooks
- [ ] Write `docs/ops/incident_playbooks.md` covering: consensus stall, validator outage, burn % drift.
- [ ] Automation: create Jira ticket via webhook for sev-1 alerts.

### 5 · Compliance & Auditing
- [ ] Enable Loki log retention 30 days, S3 archive 12 months.
- [ ] Daily backup of validator snapshots to encrypted S3; verify restore monthly.

---

### Exit Criteria (Phase 3)
- PagerDuty rota active; test alert ACKed within 5 m.
- Stake dashboard live, refresh ≤ 60 s.
- Upgrade executor performs dry-run on Fuji without manual steps.
- Playbooks reviewed by SRE lead; compliance backups passing restore test.
