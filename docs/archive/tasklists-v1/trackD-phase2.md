# Track D · Phase 2 — Rust & Python SDK Parity + Browser Wallet Beta (D-β)

**Directions (read before execution)**
1. Work continues LOCAL (Docker, Kind) until Phase 2 exit criteria.
2. **NO mocks, fallbacks, or temporary workarounds**.
3. Every task CI-verifiable.

---

## 📚 Reference Docs & Best Practices
* Avalanche Rust SDK (avalabs/avalanche-rs) <https://github.com/ava-labs/avalanche-rs>
* ethers-rs guide: <https://docs.rs/ethers/latest/ethers/>
* avalanche.py community lib: <https://github.com/ava Labs/avalanche-python>
* Tauri for secure cross-platform wallet <https://github.com/tauri-apps/tauri>
* MetaMask Snap developer docs (signing)

---

## ✅ Tasklist (hierarchical)

### 1 · Rust SDK (`sdk-rs`)
- [ ] Scaffold crate `supernet-sdk` under `sdk-rs/`.
- [ ] Implement gRPC codegen for PoX receipts; use tonic.
- [ ] Provide async `PassportClient`, `PoXClient`; publish docs.rs docs.
- [ ] Unit tests with `tokio::test`; coverage ≥ 80 %.

### 2 · Python SDK (`sdk-py`)
- [ ] Create Poetry project; dependency `web3.py>=6`.
- [ ] Implement synchronous & async client classes; attach type hints.
- [ ] Publish pre-release `0.1.0a1` to TestPyPI via GitHub Action.

### 3 · Cross-Language Feature Parity Matrix
- [ ] Markdown table mapping methods TS vs Rust vs Python; CI fails if new TS API lacks parity implementation ticket.

### 4 · Browser Wallet Beta
- [ ] Choose **Tauri** + Svelte for desktop; **Vite** for in-page provider.
- [ ] Expose `window.supernet` with EIP-1193 provider; support `passport.mint` flow.
- [ ] Integrate Ledger via WebHID, inject Supernet derivation path.
- [ ] Cypress smoke tests against LocalNet.

### 5 · Security & Audits
- [ ] Static scan Rust with `cargo audit`; Python with `bandit`.
- [ ] Wallet CSP headers enforced; electrum-style signing domain separation audit.

### 6 · CI/CD
- [ ] Matrix build (ubuntu-latest, macos-latest) compiling Rust crate with `musl` for alpine compat.
- [ ] Publish wallet binaries via Tauri GitHub Action draft release.

### 7 · Docs & Examples
- [ ] Jupyter notebook demo for Python SDK reading Passport vectors.
- [ ] Rust `examples/` folder running read flow.
- [ ] Update docs site with multi-language quick-starts.

---

### Exit Criteria (Phase 2)
- Rust & Python SDKs published pre-release on crates.io / TestPyPI.
- Feature parity matrix 100 %.
- Browser wallet beta signs PoX proof, tested via Cypress suite.
- Static analysis 0 High issues.
