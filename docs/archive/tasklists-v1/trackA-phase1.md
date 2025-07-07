# Track A · Phase 1 — Local Dev Bootstrap (A-α)

**Directions (read before execution)**
1. THIS IS GREENFIELD WORK — ABSOLUTELY **NO mocks, fallbacks, or temporary workarounds** in the codebase.
2. All development occurs **locally** using Docker containers + Avalanche-CLI until Phase 2 exit criteria are met.
3. Every task must be **automation-verifiable** (GitHub Actions, Make targets, scripted health-checks).
4. Follow Avalanche official docs and Docker best-practice guides (see inline references).

---

## 📚 Reference Docs & Best Practices
* Avalanche Builder Hub — Deploy on Local Network: <https://docs.avax.network/build/subnet/deploy/local-subnet>
* Avalanche-CLI Commands: <https://docs.avax.network/tooling/avalanche-cli>
* Docker Build Best Practices (multi-stage): <https://docs.docker.com/build/building/multi-stage/>
* Awesome Subnet resources: <https://github.com/itinance/avalanche-awesome-subnet>

---

## ✅ Tasklist (hierarchical)

### 1 · Workstation Prerequisites
- [ ] **Install Avalanche-CLI (latest release)**
  - [ ] Verify `avalanche --version` ≥ referenced in docs (pin commit hash).
- [ ] **Install Docker Desktop / Docker Engine**
  - [ ] Enable experimental BuildKit & IPv6 (per "Run with Docker" guide <https://docs.avax.network/tooling/guides/run-with-docker>).
- [ ] **Install Go 1.22** with `asdf` or `gvm`; add `$GOPATH/bin` to `PATH`.

### 2 · Repository Scaffolding
- [ ] **Create mono-repo** `github.com/supernet/supernet-chain`
  - [ ] Add `dirs`: `cmd/`, `scripts/`, `docker/`, `docs/`, `.github/workflows/`.
  - [ ] Commit Apache-2.0 licence.
- [ ] **Initialize Go module** (`go mod init github.com/supernet/supernet-chain`).
- [ ] **Add GitHub Issue templates** for feature/bug/security.

### 3 · Fork & Vendor Core Upstreams
- [ ] **Fork `ava-labs/avalanchego`** → `supernet/avalanchego`.
  - [ ] Tag baseline commit used (`AVALANCHEGO_VERSION`) in `scripts/versions.sh`.
- [ ] **Fork `ava-labs/subnet-evm`** → `supernet/subnet-evm`; point `go.mod` to local AvalancheGo fork.
- [ ] **Add GitHub Actions matrix** (`lint-test.yml`) running:
  - [ ] `go vet`, `golangci-lint`, `go test ./...` on linux/amd64 & linux/arm64.

### 4 · Local Subnet Creation (Avalanche-CLI)
- [ ] **Define Subnet spec YAML** (`config/supernet-subnet.yaml`) with:
  - [ ] VM type: `Subnet-EVM`
  - [ ] Gas token: `SUPER` (18 decimals).
  - [ ] Precompiles disabled for Phase 1.
- [ ] **Automate subnet creation**: `make subnet-create` running:
  - [ ] `avalanche subnet create --file config/supernet-subnet.yaml --force`.
- [ ] **Automate local network start**: `make localnet-start` runs `avalanche devnet start --subnet supernet`.
- [ ] **Health-check script** `scripts/check_local.sh`:
  - [ ] Wait for API port 9650; assert `/ext/info` returns 200 within 30 s.

### 5 · Containerisation
- [ ] **Write multi-stage Dockerfile** (`docker/Dockerfile.supernetgo`):
  - [ ] Stage 1 builder `golang:1.22-alpine` compiles with `-ldflags "-w -s"`.
  - [ ] Stage 2 scratch image; copy binary + CA certs (per Docker docs).
  - [ ] Image size ≤ 60 MB.
- [ ] **Compose file** `docker-compose.yml` with services:
  - [ ] `supernet-node-1`, `supernet-node-2`, … `supernet-node-5`  (each mapping 9650, 9651).
  - [ ] Mount `./state/<node>` volumes for chain data persistence.
- [ ] **Make target `docker-build`** builds and tags `supernetgo:local`.

### 6 · Developer Tooling & DX
- [ ] **Enable Hot-Reload**: integrate `air` for live reload of Go when running unit tests.
- [ ] **Pre-commit hooks** via `lefthook` running `go fmt` & `staticcheck`.
- [ ] **VSCode Devcontainer** (`.devcontainer.json`) including Go extensions + Docker.

### 7 · Unit & Integration Tests
- [ ] **Write unit tests** for Snowman++ params config diff (coverage ≥ 80 %).
- [ ] **Integration test** (`internal/tests/local_network_test.go`) that:
  - [ ] Spins up Docker Compose network.
  - [ ] Deploys ERC-20 contract via Hardhat (local RPC).
  - [ ] Executes 100 parallel token transfers; assert all succeed & final balances.

### 8 · Observability (Local)
- [ ] **Add Prometheus service** in `docker-compose` scraping all nodes.
- [ ] Grafana dashboard JSON `docs/metrics/localnet_dashboard.json`; import automatically on container boot.
- [ ] Record Rule: alert if block height stalled > 15 s.

### 9 · Documentation
- [ ] Author `docs/local-dev-setup.md` including:
  - [ ] Avalanche-CLI install steps.
  - [ ] Docker prerequisites.
  - [ ] `make localnet-start` workflow.
- [ ] Embed Mermaid sequence diagram of local workflow.

---

### Exit Criteria (Phase 1)
- Local Docker Compose network with 5 validators reaches height > 1 000 in < 5 min.
- `make test` passes with ≥ 80 % unit coverage; integration test green.
- Prometheus + Grafana containers running; health alert triggers by pausing a node.
- Docker image size ≤ 60 MB and scan via `trivy` reports 0 High/Critical CVEs.
