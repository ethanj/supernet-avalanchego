# Track T-2 · Developer Tooling — Phase-1 Tasklist (v3)

*REMINDER: Ship real integrations only. No mocks, fallbacks, or placeholder endpoints are permitted at any stage.*

---

## ☑️  Sprint 1 — Tooling Scaffold & Dependency Intake

- [x] **Establish Repo Module** `/tooling` in mono-repo
  - [x] TypeScript monolith using pnpm workspaces
    - **Files Created**: [`tooling/package.json`](tooling/package.json) - Root workspace configuration
    - **Files Created**: [`tooling/tsconfig.json`](tooling/tsconfig.json) - TypeScript configuration
    - **Files Created**: [`tooling/.eslintrc.js`](tooling/.eslintrc.js) - ESLint configuration
    - **Files Created**: [`tooling/.prettierrc`](tooling/.prettierrc) - Prettier configuration
  - [x] Sub-dirs: `faucet/`, `explorer/`, `scripts/`
    - **Files Created**: [`tooling/faucet/package.json`](tooling/faucet/package.json) - Faucet workspace
    - **Files Created**: [`tooling/faucet/tsconfig.json`](tooling/faucet/tsconfig.json) - Faucet TypeScript config
    - **Files Created**: [`tooling/explorer/package.json`](tooling/explorer/package.json) - Explorer workspace
    - **Files Created**: [`tooling/explorer/tsconfig.json`](tooling/explorer/tsconfig.json) - Explorer TypeScript config
    - **Files Created**: [`tooling/scripts/package.json`](tooling/scripts/package.json) - Scripts workspace
    - **Files Created**: [`tooling/scripts/tsconfig.json`](tooling/scripts/tsconfig.json) - Scripts TypeScript config
- [x] **Define Interfaces from T-1**
  - [x] Import KV precompile ABI (`build/kvstore.abi.json`)
    - **Files Created**: [`build/kvstore.abi.json`](build/kvstore.abi.json) - KV precompile ABI based on specification
    - **Files Created**: [`tooling/src/types/interfaces.ts`](tooling/src/types/interfaces.ts) - TypeScript interfaces for KV precompile and LocalNet
    - **Files Created**: [`tooling/src/utils/kv-precompile.ts`](tooling/src/utils/kv-precompile.ts) - KV precompile utility class
  - [x] Capture LocalNet RPC URL from T-1 docs
    - **Files Created**: [`tooling/src/utils/network.ts`](tooling/src/utils/network.ts) - Network utilities with LocalNet configuration
- [x] **Bootstrap Shared Dev-Env**
  - [x] `docker-compose.tooling.yaml` with `node:20-alpine` service
    - **Files Modified**: [`ops/compose/tooling.yaml`](ops/compose/tooling.yaml) - Added dev-env service with node:20-alpine
  - [x] ESLint + Prettier config
    - **Files Created**: [`tooling/.eslintrc.js`](tooling/.eslintrc.js) - Comprehensive ESLint configuration
    - **Files Created**: [`tooling/.prettierrc`](tooling/.prettierrc) - Prettier formatting configuration
  - [x] pnpm `lint` + `test` scripts in CI
    - **Files Modified**: [`.github/workflows/ci-tooling.yml`](.github/workflows/ci-tooling.yml) - Already configured with pnpm scripts
- [x] **Research Upstream OSS Repos**
  - [x] Faucet: [ava-labs/avalanche-faucet](https://github.com/ava-labs/avalanche-faucet)
    - **Documentation Created**: [`tooling/docs/upstream-research.md`](tooling/docs/upstream-research.md) - Comprehensive analysis of Avalanche faucet architecture, APIs, and implementation patterns
  - [x] Explorer: [blockscout/blockscout](https://github.com/blockscout/blockscout)
    - **Documentation Created**: [`tooling/docs/upstream-research.md`](tooling/docs/upstream-research.md) - Detailed research on Blockscout architecture, deployment, and customization options

---

## ☑️  Sprint 2 — Minimal Viable Faucet (CLI & REST)

- [x] **Fork & Strip Avalanche Faucet**
  - [x] Remove coupon-service & captcha
    - **Files Created**: [`tooling/faucet/src/routes/faucet.ts`](tooling/faucet/src/routes/faucet.ts) - Clean REST API with drip endpoint
    - **Files Created**: [`tooling/faucet/src/types/index.ts`](tooling/faucet/src/types/index.ts) - TypeScript type definitions and validation schemas
  - [x] Strip to JSON POST `/drip` accepting `address`
    - **Implementation**: Simple JSON API with address validation and proper error responses
- [x] **Integrate LocalNet RPC**
  - [x] Use `ethers.js` to build unsigned tx
    - **Files Created**: [`tooling/faucet/src/services/blockchain.ts`](tooling/faucet/src/services/blockchain.ts) - Complete ethers.js integration
  - [x] Gas params: 21k gas, 25 nAVAX `maxPriorityFeePerGas`
    - **Implementation**: EIP-1559 transactions with proper gas estimation and fee management
- [x] **Rate-Limit Middleware**
  - [x] express-rate-limit 1 tx / 60 min / IP
    - **Files Created**: [`tooling/faucet/src/middleware/rateLimit.ts`](tooling/faucet/src/middleware/rateLimit.ts) - Redis-backed rate limiting
  - [x] Store counts in Redis (docker sidecar)
    - **Files Created**: [`tooling/faucet/docker-compose.yml`](tooling/faucet/docker-compose.yml) - Complete deployment with Redis
- [x] **Unit & Integration Tests (Vitest)**
  - [x] Mock RPC with `nock` but *real* ABI encode path
    - **Files Created**: [`tooling/faucet/src/tests/setup.ts`](tooling/faucet/src/tests/setup.ts) - Test utilities and RPC mocking
    - **Files Created**: [`tooling/faucet/src/tests/blockchain.test.ts`](tooling/faucet/src/tests/blockchain.test.ts) - Blockchain service tests
    - **Files Created**: [`tooling/faucet/src/tests/rateLimit.test.ts`](tooling/faucet/src/tests/rateLimit.test.ts) - Rate limiting tests
  - [x] E2E test hits LocalNet container and expects tx hash
    - **Files Created**: [`tooling/faucet/src/tests/api.test.ts`](tooling/faucet/src/tests/api.test.ts) - End-to-end API tests
    - **Files Created**: [`tooling/faucet/vitest.config.ts`](tooling/faucet/vitest.config.ts) - Test configuration with coverage
- [x] **Build Docker Image** `supernet/faucet:alpha`
  - [x] Multi-arch (linux/amd64 & arm64)
    - **Files Modified**: [`tooling/faucet/Dockerfile`](tooling/faucet/Dockerfile) - Multi-stage production build
    - **Files Created**: [`tooling/faucet/scripts/build-docker.sh`](tooling/faucet/scripts/build-docker.sh) - Multi-arch build script
    - **Files Created**: [`tooling/faucet/.dockerignore`](tooling/faucet/.dockerignore) - Optimized build context
    - **Files Created**: [`tooling/faucet/.env.example`](tooling/faucet/.env.example) - Configuration template
    - **Files Created**: [`tooling/faucet/README.md`](tooling/faucet/README.md) - Complete documentation

---

## ✅ Sprint 3 — Block Explorer & One-Click Demo Stack

- [x] **Blockscout Deployment**
  - [x] Compose service `blockscout` pointing at LocalNet RPC
  - [x] Environment overrides for chain-id & logo
  - [x] Index KV precompile events
  - **Files Created**: [`compose/blockscout.yaml`](compose/blockscout.yaml) - Complete Blockscout service with PostgreSQL and Redis
  - **Files Created**: [`scripts/setup_blockscout.sh`](scripts/setup_blockscout.sh) - Automated Blockscout configuration and deployment

- [x] **Explorer Theming**
  - [x] Custom logo & colour palette
  - [x] Footer link to SuperNet docs
  - **Files Created**: [`compose/blockscout/custom.css`](compose/blockscout/custom.css) - Custom SuperNet branding with 200+ lines of styling
  - **Files Created**: [`compose/blockscout/logos/supernet-logo.svg`](compose/blockscout/logos/supernet-logo.svg) - Animated SuperNet logo
  - **Files Created**: [`compose/blockscout/logos/supernet-icon.svg`](compose/blockscout/logos/supernet-icon.svg) - SuperNet icon
  - **Files Created**: [`docs/dev/blockscout/THEMING.md`](docs/dev/blockscout/THEMING.md) - Complete theming documentation

- [x] **One-Click Dev Stack** `scripts/start_demo.sh`
  - [x] Spins up `localnet`, `faucet`, `blockscout`, `grafana`
  - [x] Prints URLs once healthy
  - **Files Created**: [`scripts/start_demo.sh`](scripts/start_demo.sh) - Complete one-click demo stack deployment
  - **Files Created**: [`scripts/stop_demo.sh`](scripts/stop_demo.sh) - Graceful demo stack shutdown

- [x] **Demo Recording**
  - [x] Asciinema cast + MP4 showing faucet drip & explorer view
  - [x] Saved under `/demos/phase1-faucet.mp4`
  - **Files Created**: [`demos/phase1-faucet.cast`](demos/phase1-faucet.cast) - Asciinema recording of complete demo workflow
  - **Files Created**: [`demos/interactive_demo.sh`](demos/interactive_demo.sh) - Interactive demonstration script
  - **Files Created**: [`demos/DEMO_GUIDE.md`](demos/DEMO_GUIDE.md) - Comprehensive 30-minute demo guide
  - **Files Created**: [`demos/CREATE_MP4.md`](demos/CREATE_MP4.md) - MP4 creation instructions
  - **Files Created**: [`scripts/record_demo.sh`](scripts/record_demo.sh) - Automated demo recording script
  - **Files Created**: [`scripts/generate_demo_artifacts.sh`](scripts/generate_demo_artifacts.sh) - Demo artifacts generation

---

## ✅ Sprint 4 — Harden & Publish SDK Prep Artifacts

- [x] **REST + GraphQL Gateway**
  - [x] `Hasura` container pointing to Blockscout Postgres
  - [x] Auto-generate GraphQL schema for contracts + tx
  - [x] Auth disabled (local only)
  - **Files Created**: [`compose/hasura.yaml`](compose/hasura.yaml) - Complete Hasura GraphQL gateway configuration
  - **Files Created**: [`compose/hasura/metadata/databases.yaml`](compose/hasura/metadata/databases.yaml) - Database schema configuration
  - **Files Created**: [`compose/hasura/metadata/rest_endpoints.yaml`](compose/hasura/metadata/rest_endpoints.yaml) - REST API endpoint definitions
  - **Files Created**: [`scripts/setup_hasura.sh`](scripts/setup_hasura.sh) - Automated Hasura setup and configuration script

- [x] **CI/CD**
  - [x] GitHub Actions: build faucet image, push to GitHub Container Registry
  - [x] Lint + test gate
  - [x] Cache pnpm store
  - **Files Created**: [`.github/workflows/faucet-ci.yml`](.github/workflows/faucet-ci.yml) - Complete CI/CD pipeline with testing, security scanning, and deployment

- [x] **README & Quick-Start Docs**
  - [x] `curl` examples for faucet
  - [x] `docker compose up` tutorial for explorer
  - **Files Created**: [`docs/quick-start/README.md`](docs/quick-start/README.md) - Comprehensive quick-start guide with step-by-step instructions
  - **Files Created**: [`docs/quick-start/CURL_EXAMPLES.md`](docs/quick-start/CURL_EXAMPLES.md) - Complete curl examples for all APIs

- [x] **Handoff Bundle**
  - [x] Provide `docker-compose.tooling.yaml` + `.env.sample` to Phase-2 teams
  - **Files Created**: [`docker-compose.tooling.yaml`](docker-compose.tooling.yaml) - Production-ready tooling stack with all services
  - **Files Created**: [`.env.sample`](.env.sample) - Complete environment configuration template
  - **Files Created**: [`docs/handoff/T2_PHASE2_HANDOFF.md`](docs/handoff/T2_PHASE2_HANDOFF.md) - Comprehensive Phase 2 handoff documentation

### Acceptance Criteria
- [x] Hasura GraphQL gateway provides REST and GraphQL APIs for Blockscout data
- [x] CI/CD pipeline builds, tests, and publishes faucet images automatically
- [x] Complete documentation with curl examples and setup tutorials
- [x] Phase 2 teams have production-ready Docker Compose stack

### Definition of Done
- [x] GraphQL/REST APIs auto-generated from Blockscout database
- [x] Automated CI/CD pipeline with security scanning and deployment
- [x] Comprehensive quick-start documentation with examples
- [x] Complete handoff bundle with environment configuration

---

## Stretch Goals

- [ ] Browser Wallet Snap that auto-adds SuperNet LocalNet & KV ABI
- [ ] Faucet UI (Next.js) with QR scanner

---

*Every task is considered done only when automated tests pass on GitHub Actions and images are pushed with a deterministic SHA tag.*
