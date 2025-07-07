# Track B · Phase 2 — Bulk-Lane Fallback & Fee Benchmarking (B-β)

**Directions (read before execution)**
1. STILL LOCAL: Kind cluster used for load + chaos; no public cloud yet.
2. **NO mocks, fallbacks, or temporary workarounds** other than the explicit bulk lane design.
3. All tasks must be CI-automated.

---

## 📚 Reference Docs & Best Practices
* Avalanche Fee Calculations: <https://docs.avax.network/quick-start/transaction-fees>
* Avalanche Network Runner examples: <https://github.com/ava-labs/avalanche-network-runner/tree/main/examples/local>
* Blog ― Designing Dual-Lane Markets on Subnet-EVM (Medium)
* faiss benchmarking tips: <https://github.com/facebookresearch/faiss/wiki/Performance-tips>

---

## ✅ Tasklist (hierarchical)

### 1 · Bulk Lane Design
- [ ] **Specification doc** `docs/specs/bulk_lane.md`:
  - [ ] Define opcode switch to bypass zk verification (trusted mode).
  - [ ] Gas discount schedule vs premium lane.
  - [ ] Fee multiplier controlled by Margin-Keeper Oracle contract.
- [ ] **Update k-NN precompile** to accept `mode` flag (premium / bulk).

### 2 · Benchmark Harness
- [ ] **Extend Locust suite** to tag queries as premium or bulk; TPS env var.
- [ ] **Implement Latency collector** pushing to InfluxDB.

### 3 · Fee Accounting Contracts
- [ ] **Modify AccessCap contract** to include lane bit in receipt.
- [ ] **Unit tests** (Foundry) ensuring correct burn % for each lane.

### 4 · Load Tests on Kind
- [ ] Ramp Bulk lane to 2 000 QPS with synthetic 384-dim vectors.
- [ ] Record: average gas, P95 latency, CPU/GPU usage.
- [ ] SLO: Bulk lane P95 ≤ 120 ms on Kind.

### 5 · Cost Model Calibration
- [ ] **Python notebook** `benchmark/fee_model.ipynb` ingesting metrics & fitting regression.
- [ ] Update `docs/specs/gas_cost_table.md` with calibrated numbers.

### 6 · Observability Enhancements
- [ ] Add Prometheus counters `bulk_queries_total`, `premium_queries_total`.
- [ ] Grafana dashboard `knn_lane_split.json` pie + latency histograms.

### 7 · CI & Automation
- [ ] GitHub Action `bulk-bench.yml` spinning Kind, running 30-min stress, uploading metrics artifact.
- [ ] Fail job if SLO not met.

---

### Exit Criteria (Phase 2)
- Bulk lane sustains 2 000 QPS; P95 latency ≤ 120 ms.
- Fee model doc updated and approved.
- CI Kind benchmark job passes on `main` for 3 consecutive days.
