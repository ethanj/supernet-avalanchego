# Track D · Phase 3 — One-Binary LocalNet Toolkit, Docs GA & Hackathon Launch (D-GA)

**Directions (read before execution)**
1. Proceed after D-β parity achieved and Track A LocalNet stable.
2. **NO mocks, fallbacks, or temporary workarounds**; deliver production-quality DX tooling.
3. Everything must be CI-validated and ready for external developers.

---

## 📚 Reference Docs & Best Practices
* Avalanche Foundry & Hardhat guides: <https://docs.avax.network/dapps/>
* Create Avalanche Node Devnet guide: <https://docs.avax.network/tooling/create-avalanche-nodes/setup-devnet>
* VSCode Extension examples (solidity, foundry)
* CLI UX best practices (spf13/cobra)

---

## ✅ Tasklist (hierarchical)

### 1 · One-Binary Toolkit (`supernet-cli`)
- [ ] Implement Go CLI using cobra; subcommands: `localnet start|stop`, `wallet`, `contract deploy`, `pox read`.
- [ ] Embed avalanche-network-runner as library; default config 5 validators.
- [ ] Cross-compile binaries (darwin, linux, win) with static linking.

### 2 · VSCode Devcontainer & Extension
- [ ] Publish `.devcontainer` with Node, Rust, Go, Foundry preinstalled.
- [ ] Implement VSCode extension: snippets for SDK usage, inline gas report panel.

### 3 · Docs GA
- [ ] Migrate markdown docs to Docusaurus v3 under `/docs`.
- [ ] Add live code sandboxes (StackBlitz) using TS SDK.
- [ ] Configure Algolia search.

### 4 · Developer On-Ramp Automation
- [ ] GitHub Template repo `supernet-starter` with GitHub Codespaces workflow launching LocalNet automatically.
- [ ] Add Gitpod config.
- [ ] Postman collection for RPC endpoints.

### 5 · Hackathon & Community
- [ ] Prepare example projects: chat-memory dApp, vector search notebook.
- [ ] Write blog "Building on Supernet in 15 Minutes" with step screenshots.
- [ ] Organise first online hackathon; prize pool & judging guidelines.

### 6 · Telemetry & Feedback
- [ ] Opt-in anonymous CLI telemetry (Amplitude) tracking commands used.
- [ ] Aggregate GitHub Discussions issues; weekly triage bot.

### 7 · Release Management
- [ ] GitHub Action `toolkit-release.yml` building binaries, creating Homebrew & Scoop tap PRs.
- [ ] Semantic-release publish `@supernet/sdk-core` v1.0.0, `sdk-react` v1.0.0, Rust/Python 1.0.0.

---

### Exit Criteria (Phase 3)
- `supernet-cli` binaries install via Homebrew, Scoop, npm.
- Docs site live at `docs.supernet.ai` with > 30 pages content.
- Hackathon launched; ≥ 50 external sign-ups.
- Community feedback issues triaged weekly; CLI telemetry shows 100+ unique users.
