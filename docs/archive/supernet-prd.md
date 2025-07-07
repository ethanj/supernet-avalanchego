# SuperNet – Unified Product Requirements Document (PRD)

*Revision v0.1 — 2 July 2025*

---

## 0 · Vision & Scope
SuperNet transforms **private context** into a first-class, revenue-sharing on-chain asset.
This unified PRD aligns the **Application Layer (Passports, PoX, SDKs)** with the **Layer-1 Infrastructure (Avalanche-based subnet-EVM)** so that both can be built **in parallel** yet **interface-compatible**.

* **Vision** – Become the default memory substrate for AI by monetising byte-level reads of encrypted context under sub-second deterministic finality.
* **Scope** – Everything required to ship **Portable-Context Mainnet v1**:
  * L1 consensus, VM, validator lifecycle, and fork-less upgrades.
  * Precompile kernel for vector search & context graph.
  * ERC-721 **Context Passports**, ERC-1155 **AccessCaps**, PoX fee-split.
  * SDKs, wallets, DevOps & observability.
  * Governance, economics, and security controls.
* **Out-of-Scope** – Roll-ups, cross-chain bridges (beyond AWM), agent payments, non-core dApps.

---

## 1 · Guiding Product Principles
1. **Parallel Tracks, Single Interface Contract** – Clear abstraction boundaries (see Section 3) allow five work-streams to progress concurrently.
2. **Deterministic Finality < 1 s** – Conversational agents require read-after-write loops within human latency budgets.
3. **Economic Flywheel @ ≥ 40 % Gross Margin** – A margin-keeper oracle maintains sustainable validator APR & deflationary burn from genesis.
4. **Developer-First** – TS / Rust / Python SDK parity and one-binary LocalNet lower integration friction.
5. **Zero-Downtime Upgrades** – All major components (VM, precompiles, contracts) must be hot-swappable via Avalanche P-Chain governance.

---

## 2 · Unified Product Goals
| ID | Goal | Metric | Source Docs |
| :- | :- | :- | :- |
| **G1** | Sub-second deterministic finality | \< 1 s P99 | L1 PRD §1 G1 |
| **G2** | Passport mint → PoX read UX ≤ 3 clicks | User journey tests | App PRD §1 G1-G4 |
| **G3** | SDK parity (TS / Rust / Python) | GA release v1 | App PRD §1 G3 |
| **G4** | Fork-less upgrades with ≥ 95 % stake migr. in &lt;1 h | Upgrade drills | L1 PRD §1 G3 |
| **G5** | ≥ 40 % gross margin at 0.8 M reads ⁄ day | Margin-keeper oracle | Narrative §1.9 |
| **G6** | Vector search k-NN ≤ 50 ms (P95) for 1 k results | Load tests | App PRD §5 Perf |

---

## 3 · Architecture & Abstraction Interfaces
To enable parallel execution we define **four canonical interfaces**:

1. **VM API (I-VM)** – gRPC layer exposed by subnet-EVM for precompile registration, versioning, and gas metering.
2. **Precompile ABI (I-PC)** – Solidity-addressable façade that maps EVM calls to native Go kernels (`vectorKNN(bytes)` & `graphQuery(bytes)`).
3. **Passport & AccessCap Contracts (I-PA)** – ERC-721 & ERC-1155 spec defining mint, rotate, debit, and PoX receipt emissions.
4. **SDK Client API (I-SDK)** – Language-agnostic spec (OpenAPI + Protobuf) used by browser plug-in, CLI, and external dApps.

```mermaid
flowchart LR
    subgraph L1
        VM["I-VM<br/>subnet-EVM"] --> PC["I-PC<br/>Precompiles"]
    end
    PC -->|PoX receipt| PA["I-PA<br/>Passports & AccessCaps"]
    PA -->|JSON-RPC| SDK["I-SDK<br/>TS/Rust/Py"]
    SDK --> DApp["External dApps & Agents"]
```

---

## 4 · Parallel Development Tracks
The programme is decomposed into **five concurrent tracks**.
Each track ships an **MVP milestone (α)**, a **Beta**, and **GA** deliverable aligned to the Portable-Context Mainnet launch.

### Track A · L1 Core & Consensus
* **Scope** – AvalancheGo fork, Snowman++, subnet-EVM instantiation, validator lifecycle, staking & slashing.
* **Interfaces** – I-VM to expose precompile registry; JSON-RPC for node ops.
* **Milestones**
  * A-α: LocalNet with 5 validators, 250 TPS bench (Sep 2025)
  * A-β: Public testnet, fork-less VM upgrade drill (Dec 2025)
  * A-GA: Mainnet launch ≤ 1 s finality, 2 k validators (Apr 2026)

### Track B · Precompiles & PoX Kernel
* **Scope** – Native Go implementations: `vectorKNN`, `vectorAdd`, `graphLookup`; PoX fee-split logic; on-chain ZK verifier plumbing.
* **Interfaces** – I-PC & I-VM.
* **Milestones**
  * B-α: k-NN precompile (cosine) integrated on LocalNet (Oct 2025)
  * B-β: Bulk-lane fallback & fee benchmarking (Jan 2026)
  * B-GA: Full ANN + Context Graph, zk-Access proof (Apr 2026)

### Track C · Passport, AccessCap, & Core Contracts
* **Scope** – Solidity contracts for ERC-721 Passports & ERC-1155 AccessCaps, PoX receipt event, margin-keeper oracle, governance timelock.
* **Interfaces** – I-PA & I-PC (event coupling).
* **Milestones**
  * C-α: Contract audit-ready; mint → rotate flow (Oct 2025)
  * C-β: PoX read path with fee-split on testnet (Jan 2026)
  * C-GA: Governance v1, oracle online, Immunefi bounty (Apr 2026)

### Track D · SDKs, Wallets & Developer Experience
* **Scope** – TS / Rust / Python SDKs, browser plug-in, CLI, light-client, dev portal.
* **Interfaces** – I-SDK & I-PA.
* **Milestones**
  * D-α: TS SDK + React sample dApp (Nov 2025)
  * D-β: Rust & Python parity, wallet beta (Feb 2026)
  * D-GA: One-binary LocalNet, docs, hackathon launch (Apr 2026)

### Track E · DevOps, Observability & Governance
* **Scope** – CI/CD pipelines, OpenTelemetry dashboards, upgrade orchestrator, on-chain governance UI, security incident response.
* **Interfaces** – Node metrics (Prometheus), governance JSON-RPC, I-PA events.
* **Milestones**
  * E-α: CI smoke tests, Grafana dash for LocalNet (Sep 2025)
  * E-β: Upgrade rehearsal in staging, chaos tests (Jan 2026)
  * E-GA: 24×7 pager, stake dashboard, upgrade executor (Apr 2026)

---

## 5 · Cross-Track Dependencies & Scheduling
| Dependency | Blocks | Mitigation |
| :- | :- | :- |
| I-VM spec finalised | B, C | Freeze v0.9 API by Aug 2025 |
| Precompile gas cost model | C, D | Mock estimator until B-β |
| Governance upgrade path | A, C, E | Dry-run on testnet by Dec 2025 |
| SDK event schema | D | Lock ABI at C-β |

A **programme Gantt** (external) visualises these dependencies; critical-path tasks are front-loaded to avoid serialisation.

---

## 6 · Risk Register
| Risk | Impact | Owner | Mitigation |
| :- | :- | :- | :- |
| Precompile perf below target | Delays SDK adoption | Track B | GPU optimisation sponsor, bulk lane fallback |
| Validator stake centralisation | Security erosion | Track A | Stake cap, APR dampening |
| Proof cost &gt; $0.04/kB | Breaks GM &gt; 40 % | Track B/C | Dynamic burn % scaling |
| SDK fragmentation | DevX friction | Track D | Single canonical Proto spec, weekly SDK sync |
| Governance hijack | Protocol takeover | Track E | β-weighted veto, 7-day timelock |

---

## 7 · Acceptance Criteria (Unified)
1. **Passport Lifecycle** – Mint → rotate → burn completes within 1 block.
2. **PoX Read Path** – `proveRead()` settles fee-split & burn in &lt; 1 s, emitting receipt.
3. **Vector Search** – k-NN search of 1 k vectors returns &lt; 50 ms (P95).
4. **Fork-less Upgrade** – VM v1→v1.1 migration sees ≥ 95 % stake upgrade within 1 h.
5. **SDK One-Liner** – `passport.read()` example in TS, Rust, Python compiles & passes CI.
6. **Observability** – P95 read latency alert triggers Grafana panel & PagerDuty.

---

## 8 · Road-Map & Milestones (Roll-Up)
| Quarter | Major Deliverables (Tracks) |
| :- | :- |
| **Q3 2025** | A-α, E-α; I-VM spec v0.9 |
| **Q4 2025** | B-α, C-α, D-α; Public testnet |
| **Q1 2026** | A-β, B-β, C-β, E-β; SDK parity |
| **Q2 2026** | Portable-Context Mainnet GA (All tracks GA) |
| **2027-28** | Verifiable compute, agent identity, payments (future PRDs) |

---

## 9 · Appendices
* **A** – Detailed tokenomics & margin-keeper spec.
* **B** – Fault-tolerant sharding math (γ = 0.125 RS).
* **C** – Dataflow diagrams (see `Supernet L1 Infrastructure—Dataflow`).

---

*This document consolidates:*
* *SuperNet PRD 20250701 v01* (Application Layer)
* *Supernet L1 Infrastructure PRD 20250702 v01* (L1 Core)
* *Supernet Context — Narrative v08* (Investor & motivation)
* *Supernet L1 Infrastructure: High-Level Dataflow Perspective*

> **Next Step** – Generate detailed task lists for each development track using milestones A-α…E-GA as anchors.
