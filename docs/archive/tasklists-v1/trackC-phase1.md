# Track C · Phase 1 — Passport & AccessCap Core Contracts (C-α)

**Directions (read before execution)**
1. GREENFIELD project — absolutely **NO mocks, fallbacks, or temporary workarounds** permitted anywhere in the codebase.
2. All work occurs **locally** using Docker + Foundry/Hardhat containers until exit criteria pass.
3. Every checkbox must be machine-verifiable through CI (GitHub Actions) or scripted tests.
4. Extensively follow Avalanche docs @Avalanche and leverage open-source tooling (OpenZeppelin, Foundry, MythX, Slither).

---

## 📚 Reference Docs & Best Practices
* Avalanche Local Network guide: <https://docs.avax.network/build/subnet/deploy/local-subnet>
* Avalanche Fee Model: <https://docs.avax.network/quick-start/transaction-fees>
* OpenZeppelin Contracts v5: <https://github.com/OpenZeppelin/openzeppelin-contracts>
* Foundry book (forge & cast): <https://book.getfoundry.sh>
* Slither static analysis: <https://github.com/crytic/slither>
* ERC-721 & ERC-1155 specs (EIPs 721, 1155)
* Blog — Gas-optimised ERC-721 implementation (Solmate)

---

## ✅ Tasklist (hierarchical)

### 1 · Specification & Tokenomics Deep Dive
- [ ] **Draft Spec `docs/specs/passport_accesscap.md`**
  - [ ] Describe Passport (ERC-721) metadata: encrypted Merkle root, counter, createdAt.
  - [ ] Describe AccessCap (ERC-1155) fields: capSize, bytesRemaining, expiry.
  - [ ] Formal state-transition table for `mint`, `rotate`, `burn`, `topUp`, `revoke`.
- [ ] **Tokenomics worksheet** (`analysis/tokenomics.xlsx`): simulate cap pricing, projected burn %, validator split; verify ≥ 40 % gross margin across usage tiers.
- [ ] **Proof-of-Work (research)** — evaluate if lightweight PoW gating for cap issuance can mitigate Sybil in early beta; record findings appendix.

### 2 · Contract Scaffolding
- [ ] **Set up Foundry** in Docker image `foundry:nightly`; pin version in `toolchain.toml`.
- [ ] **Import OpenZeppelin** via `forge install` (ERC-721, 1155).
- [ ] **Implement `Passport.sol`** extending `ERC721URIStorage`, disable transfer except `rotate`/`burn`.
- [ ] **Implement `AccessCap.sol`** extending `ERC1155Supply`; include `bytesRemaining` mapping.

### 3 · Rotate Logic & Events
- [ ] Add `rotate(bytes32 newRoot)` that burns gas proportionate to root size.
- [ ] Emit `PassportRotated(id, newRoot, counter)` event; document ABI.

### 4 · Unit Tests (Foundry)
- [ ] Achieve ≥ 90 % branch coverage with `forge coverage`.
- [ ] Fuzz tests for rotate counter monotonicity; invariant no bypass of transfer restriction.

### 5 · Static & Differential Analysis
- [ ] **Slither** run in CI; fail on High vulnerabilities.
- [ ] **MythX** analysis via API; store SARIF report artifact.

### 6 · Gas Benchmarking
- [ ] Use `forge snapshot` to capture gas for `mint`, `rotate(1 kB)`, `topUp`.
- [ ] Ensure single rotate ≤ 150 k gas on LocalNet; if higher, optimise storage packing.

### 7 · Docker & CI
- [ ] Extend `docker-compose` with `foundry` service for tests.
- [ ] **GitHub Action `contracts-ci.yml`**: lint (solhint), test, coverage, slither, publish coverage badge.

### 8 · Documentation
- [ ] Update `docs/localnet-contracts.md` with deployment steps via `cast` (no inline code).
- [ ] Mermaid class diagram of contract relationships.

---

### Exit Criteria (Phase 1)
- All unit + fuzz tests pass; coverage ≥ 90 %.
- Gas snapshot committed and within target.
- Slither/MythX report 0 High/Critical issues.
- Tokenomics worksheet approved by economics lead demonstrating ≥ 40 % GM.
