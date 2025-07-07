# Track D · Phase 1 — TypeScript SDK & React Sample dApp (D-α)

**Directions (read before execution)**
1. GREENFIELD: absolutely **NO mocks, fallbacks, or temporary workarounds** in any repo.
2. Development remains **local** using Docker containers (Node, PNPM, Playwright, Storybook) until exit criteria pass.
3. Every checkbox must be machine-verifiable through CI (GitHub Actions).
4. Follow Avalanche docs @Avalanche and leverage proven open-source libraries (avalanchejs, ethers.js, wagmi, wallet-connect, jest).

---

## 📚 Reference Docs & Best Practices
* Avalanche JSON-RPC API: <https://docs.avax.network/build/apis>
* avalanchejs SDK: <https://github.com/ava-labs/avalanchejs>
* Hardhat + Foundry local deployment guide: <https://docs.avax.network/dapps/toolchains/hardhat>
* wagmi React hooks: <https://github.com/wagmi-dev/wagmi>
* ts-doc-gen best practices: <https://typedoc.org/guides/doccomments/>
* Semantic Release automation: <https://github.com/semantic-release/semantic-release>

---

## ✅ Tasklist (hierarchical)

### 1 · Repo Scaffolding
- [ ] **Create mono-repo workspace** `sdk/` managed by PNPM workspaces.
- [ ] Packages: `@supernet/sdk-core`, `@supernet/sdk-react`, `playground-dapp`.
- [ ] Configure ESLint, Prettier, Husky pre-commit.

### 2 · Core SDK Implementation (`sdk-core`)
- [ ] **Type-safe RPC client** wrapping avalanchejs; expose `passport.mint`, `passport.read`, `pox.proveRead`.
- [ ] Add TypeChain types from compiled ABI (via `typechain --target ethers-v6`).
- [ ] Implement automatic fee estimator hitting `/ext/bc/X` price endpoint.
- [ ] Write JSDoc + Typedoc annotations for all publics.

### 3 · React Hooks Package (`sdk-react`)
- [ ] Build hooks `usePassport`, `usePoX`, `useBalance` built on wagmi v1 + viem.
- [ ] Storybook stories for each hook with mocked provider (but **functional network** via local node in Docker).

### 4 · Sample dApp (`playground-dapp`)
- [ ] Next.js app demonstrating mint, rotate, read flow on LocalNet.
- [ ] Integrate WalletConnect v2 + MetaMask snap config.
- [ ] Cypress e2e tests using LocalNet RPC.

### 5 · Testing & Coverage
- [ ] Unit tests in vitest; coverage ≥ 85 %.
- [ ] Playwright integration tests hitting dockerised LocalNet (reuse Track A `make localnet-start`).

### 6 · CI/CD & Packaging
- [ ] GitHub Action `sdk-ci.yml`: lint, type-check, test, publish coverage badge.
- [ ] GitHub Action `release.yml`: semantic-release to NPM `next` tag on push to `main` with commit semantics.
- [ ] Dockerfile for playground app; multi-stage Node18-alpine.

### 7 · Documentation & DX
- [ ] Generate API docs via Typedoc; host with GitHub Pages under `/docs/sdk`.
- [ ] Add markdown quick-start in `README.md`.
- [ ] Mermaid sequence for `passport.read()` path.

---

### Exit Criteria (Phase 1)
- `@supernet/sdk-core` & `@supernet/sdk-react` published with `0.1.0-alpha` tags.
- Playground dApp successfully mints & reads Passport on LocalNet in CI.
- Coverage ≥ 85 %, lint clean, semantic-release pipeline green.
