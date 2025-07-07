# Track C · Phase 3 — Governance V1, Margin Keeper & Bug Bounty (C-GA)

**Directions (read before execution)**
1. Advance only after C-β exit criteria and Track A Fuji readiness.
2. **NO mocks, fallbacks, or temporary workarounds**; code deployable to Fuji/mainnet.
3. Must pass external audit & Immunefi triage.

---

## 📚 Reference Docs & Best Practices
* Avalanche Governance (Snapshot / timelock) patterns
* Gnosis Safe Multisig: <https://github.com/safe-global/safe-contracts>
* OpenZeppelin TimelockController: <https://docs.openzeppelin.com/contracts/5.x/api/governance#TimelockController>
* Immunefi best practices for bounty programs: <https://immunefi.com/guide/>
* Chainlink OCR for on-chain oracles: <https://docs.chain.link/ocr/introduction>

---

## ✅ Tasklist (hierarchical)

### 1 · Governance Framework
- [ ] **Deploy `SupernetGovernor.sol`** extending OpenZeppelin Governor, quorum via SUPER stake.
- [ ] Integrate `TimelockController` with 7-day delay; proposer = Governor, canceller = β-weighted veto contract.
- [ ] Set proposal threshold 1 % stake; store in governance params JSON.

### 2 · Margin-Keeper Oracle
- [ ] Implement Chainlink OCR job returning moving average proof cost & GM %.
- [ ] Oracle parameters adjustable only via Governance.
- [ ] Fuzz tests ensuring burn % stays within 5-20 % bounds.

### 3 · Economic Safety Nets
- [ ] Add Circuit Breaker contract halting PoXRouter if GM < 25 % for 24 h.
- [ ] Governance can reset via emergency vote (quorum 20 %, timelock 1 h).

### 4 · Auditor & Bounty Workflow
- [ ] Prepare audit package for Trail of Bits: Slither reports, design docs.
- [ ] Address findings; tag contracts `v1.0.0-rc`.
- [ ] Launch Immunefi program: scope docs, severity payouts, triage SLA.

### 5 · Fuji Deployment & Smoke Tests
- [ ] Include contracts in Track A Fuji pipeline.
- [ ] Governance proposal on Fuji to change burn %; verify executes after timelock.
- [ ] Monitor Margin-Keeper on Fuji for 1 week; record GM stability.

### 6 · Documentation & Community Comms
- [ ] Update `docs/governance.md` with proposal process, thresholds, revoker power.
- [ ] Publish blog on tokenomics & burn mechanism viability (link tokenomics sheet).
- [ ] Record YouTube demo of on-chain vote.

---

### Exit Criteria (Phase 3)
- Governance proposal flow demonstrably works on Fuji.
- Margin-Keeper oracle live; burn % auto-adjusts over 1 week.
- Immunefi program live; ≥ 2 external reports resolved.
- All audits passed; contracts tagged `v1.0.0` for mainnet hand-off.
