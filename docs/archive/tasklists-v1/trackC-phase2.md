# Track C · Phase 2 — PoX Read Path & Fee Split on LocalNet (C-β)

**Directions (read before execution)**
1. Work remains LOCAL (Kind cluster) until criteria met; then integrate with Track A Phase 2.
2. **NO mocks, fallbacks, or temporary workarounds**; all contracts production-grade.
3. Every checkbox is CI-verifiable.

---

## 📚 Reference Docs & Best Practices
* Avalanche Subnet gas & fee docs: <https://docs.avax.network/quick-start/transaction-fees>
* Solidity security checklist: <https://consensys.github.io/smart-contract-best-practices/>
* EIP-2981 (royalty) as pattern for fee split events
* Foundry cheatcodes for fuzzing: <https://book.getfoundry.sh/forge/cheatcodes/>

---

## ✅ Tasklist (hierarchical)

### 1 · PoX Read Path Contract
- [ ] **Create `PoXRouter.sol`**
  - [ ] Function `proveRead(bytes proof, uint256 capId, uint256 bytesUsed)`
  - [ ] Verify ECDSA signature & AccessCap balance.
  - [ ] Emit `PoXReceipt(capId, bytesUsed, feeSplit)` event.
- [ ] **Integrate with Track B k-NN precompile**: require precompile call hash inside proof.

### 2 · Fee Split Implementation
- [ ] **Implement `FeeVent.sol`** handling 50 % validator, 45 % user, 5-20 % burn.
- [ ] Pull burn % from Margin-Keeper Oracle stub.
- [ ] Add `withdraw()` for validator & user; re-entrancy guard.

### 3 · Margin-Keeper Oracle (Stub)
- [ ] Deploy `MarginKeeper.sol` tracking moving average proof cost; returns burn %.
- [ ] Script to update via Chainlink OCR later (placeholder but functional logic, no mocks).

### 4 · Tests & Coverage
- [ ] Foundry fuzz tests: random fee amounts, ensure splits sum to total.
- [ ] Invariant: AccessCap bytesRemaining always monotonic.
- [ ] Coverage ≥ 90 %.

### 5 · Gas & Performance Benchmarks
- [ ] Snapshot gas for `proveRead` path (< 350 k).
- [ ] Run Locust 1 k QPS PoX calls on Kind; record P95 latency.

### 6 · Static Analysis & Audit Prep
- [ ] Run Slither, MythX; zero High issues.
- [ ] Generate NatSpec docs for all public interfaces.

### 7 · CI & DevX
- [ ] Update `contracts-ci.yml` to include PoX tests & gas snapshot diff check.
- [ ] Version bump contracts package to `v0.2.0-beta` and publish to private NPM registry.

### 8 · Documentation
- [ ] Add sequence diagram: AccessCap → PoXRouter → FeeVent → burn.
- [ ] Update tokenomics sheet with real gas fee numbers and resulting GM.

---

### Exit Criteria (Phase 2)
- proveRead() passes fuzz suite; gas < 350 k
- Locust test 1 k QPS P95 < 300 ms
- Contracts package `v0.2.0-beta` released; CI green.
