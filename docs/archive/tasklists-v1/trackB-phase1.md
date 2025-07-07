# Track B · Phase 1 — k-NN Precompile on LocalNet (B-α)

**Directions (read before execution)**
1. GREENFIELD: absolutely **NO mocks, fallbacks, or temporary workarounds** may be committed.
2. Development stays 100 % local (Docker / Kind) until Phase 1 exit criteria are met.
3. Every checkbox must be machine-verifiable (GitHub Actions, scripts, tests).
4. Follow Avalanche docs and upstream code references explicitly; see links.

---

## 📚 Reference Docs & Best Practices
* Avalanche Subnet-EVM Precompiles: <https://docs.avax.network/build/subnet/customize-evm-powered-avalanche-l1s#add-precompiles>
* Deploy Avalanche L1 Locally: <https://docs.avax.network/build/subnet/deploy/local-subnet>
* Avalanche-CLI Commands: <https://docs.avax.network/tooling/avalanche-cli>
* subnet-evm source: <https://github.com/ava-labs/subnet-evm>
* Example stateful precompile (Hasher): <https://github.com/ava-labs/subnet-evm/tree/master/examples/stateful_precompile>
* Awesome Subnet resources: <https://github.com/itinance/avalanche-awesome-subnet>

---

## ✅ Tasklist (hierarchical)

### 1 · Precompile Design & Spec
- [ ] **Define k-NN syscall interface**
  - [ ] Specify Solidity-callable stub `vectorKNN(bytes query, uint256 k) returns (bytes result)`.
  - [ ] Draft gas cost model based on vector length (commit `docs/specs/knn_precompile.md`).
- [ ] **Security threat analysis**: misuse, DoS vectors, gas griefing; record mitigations in spec.

### 2 · Fork subnet-evm with Precompile Slot
- [ ] **Create branch `feat/knn-precompile`** in `supernet/subnet-evm` fork.
- [ ] **Add constant address** `0x000...0201` reserved for k-NN precompile (update `params/precompile_addrs.go`).
- [ ] Scaffold Go interface implementing `Precompile` from `github.com/ethereum/go-ethereum/core/vm`.

### 3 · Native Library Integration
- [ ] **Select ANN lib**: use **faiss-go** bindings <https://github.com/DataIntelligenceCrew/go-faiss> (Apache-2.0).
- [ ] Vendor version tag in `go.mod`; run `go vet` pass.
- [ ] Write glue converting calldata → `[]float32`; query faiss index in memory.

### 4 · Index Bootstrapping & Persistence (MVP)
- [ ] **On-Chain Storage**: use LevelDB under node data dir (`avalanchego/db`); key = `vec:<id>`.
- [ ] **Admin CLI** (`cmd/knn-indexer`) to bulk-load 1k vectors (float32[768]).
- [ ] Document how to regenerate index deterministically.

### 5 · Unit & Integration Tests
- [ ] **Unit tests** for Go precompile handler (`precompile/knn_test.go`) achieving ≥ 85 % coverage.
- [ ] **Integration test** using Avalanche-Network-Runner local 5-node cluster:
  - [ ] Deploy contract that calls precompile.
  - [ ] Assert gas charged < 2 M per query and result length = k.

### 6 · Docker & CI Pipeline
- [ ] **Extend Dockerfile.supernetgo** to include faiss dynamic lib via apk add.
- [ ] **GitHub Action `knn-precompile.yml`**: build, run unit + integration tests on ubuntu-latest.
- [ ] Cache faiss build using `actions/cache` to speed CI.

### 7 · Observability
- [ ] **Expose Prometheus metrics**: `knn_queries_total`, `knn_query_latency_ms` (histogram).
- [ ] Grafana panel `localnet_knn.json`; auto-import on startup.

### 8 · Documentation & DX
- [ ] Update `docs/localnet-precompile.md` with setup and sample Hardhat script (no inline code).
- [ ] Mermaid sequence diagram of transaction → precompile execution path.

---

### Exit Criteria (Phase 1)
- LocalNet 5-node cluster executes 1 000 k-NN queries @ P95 latency < 80 ms.
- Gas per query measured and fixed in cost model doc.
- CI workflow green; Docker image size increase < 15 MB.
- Prometheus metric `knn_queries_total` increments and Grafana panel shows live latency histogram.
