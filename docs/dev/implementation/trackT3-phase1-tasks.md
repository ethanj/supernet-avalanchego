# Track T-3 · DevOps ✚ I-VM Spec — Phase-1 Tasklist (v3)

*Reminder for every step: deliver production-ready assets only — **no mocks, fallbacks or shortcuts** allowed.*

---

## ☑️  Sprint 1 — CI Scaffold & Observability Baseline

- [ ] **GitHub Actions Workflows**
  - [ ] `ci-core.yml` — build T-1 avalanchego + run unit tests
  - [ ] `ci-tooling.yml` — run pnpm lint + vitest
  - [ ] Concurrency locks & job matrix (ubuntu-latest, macos-13)
- [ ] **Docker Registry Setup**
  - [ ] Enable GitHub Container Registry `ghcr.io/supernet/*`
  - [ ] Push nightly `avalanchego:nightly` and `faucet:nightly`
- [ ] **Prometheus Stack**
  - [ ] `prometheus.yml` scrape configs for 5 LocalNet validators
  - [ ] Exporters: node-exporter, process-exporter
  - [ ] Dashboards: CPU, mem, TPS, precompile gas
- [ ] **Grafana Provisioning**
  - [ ] `grafana/provisioning/datasources.yml`
  - [ ] `grafana/provisioning/dashboards/*.json` synced from T-1 & T-2

---

## ☑️  Sprint 2 — I-VM `proto` v0.9 Freeze & Linting

- [ ] **Draft `.proto` Files**
  - [ ] `ivm/v0.9/transactions.proto`
  - [ ] `ivm/v0.9/context.proto`
  - [ ] Follow @Avalanche [Contract ABI Spec] docs
- [ ] **Codegen Check** (`make proto-gen`)
  - [ ] buf lint, buf generate
  - [ ] Ensure Go, TS, and Rust stubs build without warnings
- [ ] **Compatibility Tests**
  - [ ] Validate new proto against sample KV tx from T-1
  - [ ] Round-trip encode/decode using `protoc-go-inject-tag`
- [ ] **Publish Artifact**
  - [ ] Signed release `ivm-v0.9.zip` attached to GitHub tag
  - [ ] Checksum (.sha256) committed to repo

---

## ☑️  Sprint 3 — Continuous Deployment & Chaos Testing

- [ ] **CD Pipeline** (`deploy-localnet.yml`)
  - [ ] On merge to `main`, build images, update `compose/stack.yaml`, run `docker compose up -d` on self-hosted runner
- [ ] **ChaosMesh Integration**
  - [ ] Inject 250 ms latency between validators for 2 min
  - [ ] Randomly kill 1 validator container every hour
  - [ ] Alert if TPS < 150 for > 30 s
- [ ] **Alertmanager Rules**
  - [ ] Slack webhook `#supernet-ops`
  - [ ] Page duty on high error-rate (≥ 5 %)
- [ ] **Benchmark Snapshot Artifact**
  - [ ] `benchmarks/phase1-chaos.json` with TPS, latency, error rate
  - [ ] Publish to GitHub Releases

---

## ☑️  Sprint 4 — Fuji (Testnet) Stretch & Final Release Tag

- [ ] **Terraform AWS DevNet**
  - [ ] `./infra/aws/localnet.tf` launches 5 t3.medium EC2 + EBS
  - [ ] UserData script pulls latest images
- [ ] **Static Genesis Upload** to S3 `s3://supernet-genesis/phase1.json`
- [ ] **Public RPC Endpoints** via AWS NLB + Route 53 `rpc-alpha.supernet.io`
- [ ] **Blue/Green Deployment Script** `scripts/deploy_fiji.sh`
- [ ] **Sign-off Checklist**
  - [ ] All dashboards green
  - [ ] KV precompile ABI unchanged since v1.0.0 tag
  - [ ] I-VM v0.9 proto referenced in README
- [ ] **Tag** `v1.0.0-phase1` across all repos

---

## Stretch Goals

- [ ] GitOps via ArgoCD for LocalNet manifests
- [ ] Loki + Tempo observability pipeline

---

*DOD for each bullet: automated check in CI or monitored metric proving completion. Manual verification is not accepted.*
