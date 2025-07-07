# Track B · Phase 3 — Full ANN + Context Graph & zk-Access (B-GA)

**Directions (read before execution)**
1. Only progress after Phase 2 exit criteria.
2. **NO mocks, fallbacks, or temporary workarounds**; production-ready code.
3. This phase prepares components for Fuji & Mainnet hand-off.

---

## 📚 Reference Docs & Best Practices
* HyperSDK VM guide (precompile kernels): <https://docs.avax.network/build/subnet/custom-vms/hypersdk>
* Avalanche Warp Messaging Relayer: <https://docs.avax.network/docs/cross-chain/avalanche-warp-messaging/run-relayer>
* Graph indexing pattern (EIP-3091): <https://eips.ethereum.org/EIPS/eip-3091>
* ZK-Access research (blog): "zk-SNARKs for Data Access Control" Vitalik.ca

---

## ✅ Tasklist (hierarchical)

### 1 · Approximate Nearest Neighbour (ANN) Engine
- [ ] Evaluate **hnswlib-go** <https://github.com/DataIntelligenceCrew/go-hnswlib> vs faiss IVF-HNSW; pick library.
- [ ] Implement dynamic index growth with epoch checkpointing every 10 k vectors.
- [ ] Benchmark 10 M vectors on workstation GPU; document memory/GPU footprint.

### 2 · Context Graph Precompile
- [ ] Define edge add/query ABI (`graphAddEdge(bytes parent, bytes child)` etc.).
- [ ] Implement adjacency list storage using BadgerDB column family.
- [ ] Add Bloom-filter acceleration for existence check.

### 3 · zk-Access Proof Integration
- [ ] Fork **gnark** circuits repo <https://github.com/ConsenSys/gnark/tree/master/examples/merkle> as baseline.
- [ ] Circuit: prove AccessCap token ownership + byte allowance ≥ query size.
- [ ] CI: Groth16 proof generation < 250 ms for 4 kB claim.

### 4 · Solidity Contracts Upgrade
- [ ] Deploy new AccessCap version supporting zk-Access proof calldata.
- [ ] Governance proposal contract to migrate caps; write Foundry tests.

### 5 · Fuji Testnet Validation
- [ ] Integrate into Track A Phase 3 Fuji pipeline.
- [ ] Run 24 h soak test: 5 M ANN queries, 2 M graph edge adds, 1 M zk-Access proofs.
- [ ] Collect metrics; ensure P95 ANN latency ≤ 60 ms, Graph query ≤ 20 ms, proof verify gas ≤ 1.5 M.

### 6 · Security Audits
- [ ] Commission Trail of Bits audit on precompile code.
- [ ] Run zk-proof constraint fuzzing with **zkrust**.

### 7 · Documentation & Developer SDK
- [ ] Update SDK with `passport.vectorKNN()` & `passport.graphQuery()` wrappers.
- [ ] Add docs & code-less usage snippets in `docs/sdk/advanced.md`.

---

### Exit Criteria (Phase 3)
- ANN + Graph precompiles deployed on Fuji, meet performance SLOs.
- zk-Access proofs verified on-chain with gas ≤ 1.5 M.
- All audit issues fixed; SDK published v1.0.0.
