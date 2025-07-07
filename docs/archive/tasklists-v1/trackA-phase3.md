# Track A · Phase 3 — Fuji Testnet Deployment & External Validation (A-γ)

**Directions (read before execution)**
1. Proceed BEYOND local only after Phase 2 exit criteria pass.
2. Still **NO mocks, fallbacks, or temporary workarounds**.
3. Cloud infra limited to Fuji Testnet; mainnet is separate Track A-GA (future).
4. Automate everything with Terraform, Helm, and GitHub Actions.

---

## 📚 Reference Docs & Best Practices
* Avalanche — Deploy Avalanche L1 to Fuji: <https://docs.avax.network/build/subnet/deploy/on-fuji-testnet>
* Avalanche Warp Messaging Relayer guide: <https://docs.avax.network/docs/cross-chain/avalanche-warp-messaging/run-relayer>
* Production Infra considerations: <https://docs.avax.network/build/subnet/deploy/on-prod-infra>
* GitHub Action examples from `ava-labs/subnet-evm` CI: <https://github.com/ava-labs/subnet-evm/actions>

---

## ✅ Tasklist (hierarchical)

### 1 · Fuji Testnet Subnet Registration
- [ ] **Register Subnet** with Avalanche-CLI:
  - [ ] `avalanche subnet register supernet --fuji`.
  - [ ] Record resulting `SubnetID` and `BlockchainID` in `config/ids.yaml`.
- [ ] **Generate Validator Whitelist** (10 nodes) using Cloudflare email-based KYC.

### 2 · Cloud Validator Provisioning (Terraform)
- [ ] **Terraform module `infra/terraform/fuji-validators`**:
  - [ ] Deploy 10 `t3.large` EC2 instances in `us-west-2`.
  - [ ] Install SupernetGo via Ansible playbook (`ansible/validator_fleet.yml`).
  - [ ] Configure systemd; expose RPC 443 via NLB with ACM cert `rpc.fuji.supernet.ai`.

### 3 · CI/CD Pipeline for Fuji
- [ ] **GitHub Actions `fuji-deploy.yml`**:
  - [ ] On tag `v0.*`, build docker image, push to ECR `supernet/fuji`.
  - [ ] Run `terraform apply -auto-approve`.
  - [ ] Post-deploy smoke tests: `/ext/health`, `/ext/bc/<BlockchainID>/rpc`.

### 4 · Warp Messaging Relayer Setup
- [ ] **Deploy Relayer** using `avalanche-warp-messaging` Docker image.
  - [ ] Configure `AVALANCHEGO_VERSION` & `SUBNET_EVM_VERSION` per upstream commit policy (see doc).
  - [ ] E2E test: send cross-chain ping tx; expect acknowledgement within 2 blocks.

### 5 · External Integration & Community Testing
- [ ] **Public Faucet**: self-hosted; limit 1 request / IP / 24 h.
- [ ] **Documentation Portal** `docs.fuji.supernet.ai` with quick-start tutorial:
  - [ ] MetaMask RPC config.
  - [ ] Hardhat network config snippet.
- [ ] **Bug Bounty Preview** announcement on Discord & Twitter; reward pool 5 000 SUPER test tokens.

### 6 · Observability & SLOs
- [ ] **Prometheus stack** scraping Fuji validators + relayer.
- [ ] **Grafana public dashboard** (read-only) at `status.fuji.supernet.ai`.
- [ ] SLO: P95 tx inclusion < 1.2 s; alert to PagerDuty on breach > 5 m.

### 7 · Security Hardening
- [ ] **Enable staking slash** on Fuji: slash 1 SUPER test token for equivocation.
- [ ] **Run external pen-test** (HackerOne private program).
- [ ] Apply remedial patches; re-tag image `v0.x+hotfix`.

---

### Exit Criteria (Phase 3)
- Fuji subnet produces blocks > 50 000 with P95 tx inclusion < 1.2 s.
- Warp Messaging relayer passes 100 cross-chain txs with 0 failures.
- No High/Critical issues from pen-test outstanding.
- Community bug bounty period (2 weeks) ends with ≤ 2 valid critical reports.
