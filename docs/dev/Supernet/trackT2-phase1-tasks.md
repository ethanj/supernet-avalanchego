# Track T-2 · Developer Tooling — Phase-1 Tasklist (v3)

*REMINDER: Ship real integrations only. No mocks, fallbacks, or placeholder endpoints are permitted at any stage.*

---

## ☑️  Sprint 1 — Tooling Scaffold & Dependency Intake

- [ ] **Establish Repo Module** `/tooling` in mono-repo
  - [ ] TypeScript monolith using pnpm workspaces
  - [ ] Sub-dirs: `faucet/`, `explorer/`, `scripts/`
- [ ] **Define Interfaces from T-1**
  - [ ] Import KV precompile ABI (`build/kvstore.abi.json`)
  - [ ] Capture LocalNet RPC URL from T-1 docs
- [ ] **Bootstrap Shared Dev-Env**
  - [ ] `docker-compose.tooling.yaml` with `node:20-alpine` service
  - [ ] ESLint + Prettier config
  - [ ] pnpm `lint` + `test` scripts in CI
- [ ] **Research Upstream OSS Repos**
  - [ ] Faucet: [ava-labs/avalanche-faucet](https://github.com/ava-labs/avalanche-faucet)
  - [ ] Explorer: [blockscout/blockscout](https://github.com/blockscout/blockscout)

---

## ☑️  Sprint 2 — Minimal Viable Faucet (CLI & REST)

- [ ] **Fork & Strip Avalanche Faucet**
  - [ ] Remove coupon-service & captcha
  - [ ] Strip to JSON POST `/drip` accepting `address`
- [ ] **Integrate LocalNet RPC**
  - [ ] Use `ethers.js` to build unsigned tx
  - [ ] Gas params: 21k gas, 25 nAVAX `maxPriorityFeePerGas`
- [ ] **Rate-Limit Middleware**
  - [ ] express-rate-limit 1 tx / 60 min / IP
  - [ ] Store counts in Redis (docker sidecar)
- [ ] **Unit & Integration Tests (Vitest)**
  - [ ] Mock RPC with `nock` but *real* ABI encode path
  - [ ] E2E test hits LocalNet container and expects tx hash
- [ ] **Build Docker Image** `supernet/faucet:alpha`
  - [ ] Multi-arch (linux/amd64 & arm64)

---

## ☑️  Sprint 3 — Block Explorer & One-Click Demo Stack

- [ ] **Blockscout Deployment**
  - [ ] Compose service `blockscout` pointing at LocalNet RPC
  - [ ] Environment overrides for chain-id & logo
  - [ ] Index KV precompile events
- [ ] **Explorer Theming**
  - [ ] Custom logo & colour palette
  - [ ] Footer link to SuperNet docs
- [ ] **One-Click Dev Stack** `scripts/start_demo.sh`
  - [ ] Spins up `localnet`, `faucet`, `blockscout`, `grafana`
  - [ ] Prints URLs once healthy
- [ ] **Demo Recording**
  - [ ] Asciinema cast + MP4 showing faucet drip & explorer view
  - [ ] Saved under `/demos/phase1-faucet.mp4`

---

## ☑️  Sprint 4 — Harden & Publish SDK Prep Artifacts

- [ ] **REST + GraphQL Gateway**
  - [ ] `Hasura` container pointing to Blockscout Postgres
  - [ ] Auto-generate GraphQL schema for contracts + tx
  - [ ] Auth disabled (local only)
- [ ] **CI/CD**
  - [ ] GitHub Actions: build faucet image, push to GitHub Container Registry
  - [ ] Lint + test gate
  - [ ] Cache pnpm store
- [ ] **README & Quick-Start Docs**
  - [ ] `curl` examples for faucet
  - [ ] `docker compose up` tutorial for explorer
- [ ] **Handoff Bundle**
  - [ ] Provide `docker-compose.tooling.yaml` + `.env.sample` to Phase-2 teams

---

## Stretch Goals

- [ ] Browser Wallet Snap that auto-adds SuperNet LocalNet & KV ABI
- [ ] Faucet UI (Next.js) with QR scanner

---

*Every task is considered done only when automated tests pass on GitHub Actions and images are pushed with a deterministic SHA tag.*
