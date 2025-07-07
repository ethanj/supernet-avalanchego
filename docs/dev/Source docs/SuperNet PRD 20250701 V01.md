---

# SuperNet L1 – Portable-Context

**Product Requirements Document (PRD)** *Revision v01 — 1 Jul 2025*

---

## 0\. Vision & Scope

SuperNet turns **private context**—chat history, embeddings, agent-state—into a fee-bearing on-chain asset. A **Context Passport** (ERC-721) anchors an **encrypted Merkle root**; reads are licensed through **AccessCaps** (ERC-1155) and metered by a **Proof-of-Context (PoX)** receipt that auto-splits fees between users (45 %), validators (50 %) and protocol burn (5-20 %). Avalanche Snowman++ consensus (\< 1 s deterministic finality) guarantees atomic settlement of licence → proof → payment.

---

## 1\. Product Goals

| ID | Goal | Why it matters |
| :---- | :---- | :---- |
| **G1** | One-click mint & restore of Passports | Consumer-grade UX drives opt-in |
| **G2** | Fee-metered reads with automatic PoX split & burn | Aligns incentives |
| **G3** | SDKs (TS / Rust / Python) to embed Passport reads | Developer adoption |
| **G4** | Sub-second deterministic finality | Conversational agents need read-after-write |
| **G5** | Fault-tolerant RS-sharded storage with on-chain vector pre-compiles | Differentiates from generic DA |
| **G6** | Fork-less upgrades orchestrated by Avalanche P-Chain | Evolve without forks |

---

## 2\. Out-of-Scope (2025-26)

* Roll-up settlement or bridging beyond Avalanche Warp  
* L2 message passing other than AccessCap proofs  
* Native payments layer (agent payments are future roadmap)  
* Building the GO To Market applications. (They will be developed separately)

---

## 3\. Functional Requirements

| ID | Requirement | Narrative | Release |
| :---- | :---- | :---- | :---- |
| **FR-1** | Passport lifecycle — mint / burn / rotate (ERC-721 root) | Enables restore; thwarts key compromise | v1 |
| **FR-2** | AccessCap management — issue / top-up / expire / revoke (ERC-1155) | Predictable cost per user | v1 |
| **FR-3** | PoX read path — `proveRead()` verifies cap, emits PoX, fee-splits | Collapses auth \+ payment \+ proof | v1 |
| **FR-4** | Browser plug-in & mobile wallet | Crypto-savvy growth wedge | v1 |
| **FR-5** | Developer SDK & CLI | Prevents bespoke signing bugs | v1 |
| **FR-6** | On-chain vector & graph syscalls | Keeps data within trust boundary | v2 |
| **FR-7** | Governance & upgrades | Time-locked VM swaps on P-Chain | v2 |

---

## 4\. Assumptions & External Dependencies

| Dependency | Owner | Risk | Fallback |
| :---- | :---- | :---- | :---- |
| Avalanche P-Chain upgrade cadence | Ava Labs | Schedule slippage | Freeze fork-less upgrades |
| EigenDA availability \> 99 % | EigenLayer | Congestion / outage | Automatic Celestia spill |
| CUDA-based GPU prover library | ZPrize | Missed perf target | Stay on bulk lane |

---

## 5\. Non-Functional Requirements

| Category | Requirement | Why |
| :---- | :---- | :---- |
| **Performance** | \< 1 s block finality; \< 300 ms PoX verify | Agents stall otherwise |
| **Scalability** | γ \= 0.125 RS shards; target 18 k PoX/s at 10 M users | RS overhead accepted |
| **Reliability** | ≥ 99.9 % read availability; dual-DA spill | Guarantees uptime |
| **Security** | AES-256-GCM E2E; stake-weighted slashing; STRIDE mitigations | Protects data & stake |
| **Privacy** | zk-Access hides keys; minimal audit trail | Prevents deanonymisation |
| **Upgradeability** | Fork-less VM swaps; ≥ 95 % validators auto-migrate in \< 5 s | Zero-downtime upgrades |
| **Economics** | Margin-keeper locks ≥ 40 % gross margin | Secures $1 B stake |
| **Testing & QA** | Unit ≥ 80 %, integration ≥ 70 %, fuzzing on critical paths | Prevent regressions |
| **Instrumentation** | OpenTelemetry hooks; page if P95 read latency \> 500 ms for 5 min | Error-budget-driven ops |

---

## 6\. Acceptance Criteria (excerpt)

### Expand / Collapse FR-1 Passport lifecycle

*Given* a Passport (n) → *when* `rotate()` → *then* Merkle-root updates & counter \= n \+ 1 within one block.

### FR-2 AccessCap management

*Given* 10 MB AccessCap → *when* 10 MB consumed → *then* further reads revert `ERR_CAP_EMPTY`.

### FR-3 PoX read path

*Given* cap ≥ bytes → *when* `proveRead()` → *then* \< 1 s PoX, cap debited, fees split 50 / 45 / 5-20 %.

### FR-4 Browser plug-in

*Given* fresh browser → *when* plug-in installed → *then* `window.supernet` & dashboard live in \< 2 s.

### FR-5 SDK & CLI

*Given* `npm i @supernet/sdk` → *when* `passport.read()` → *then* client PoX verify & meta-tx relayed.

### FR-6 Vector syscalls

*Given* stored embeddings → *when* k-NN query → *then* ≤ 50 ms (P95) top-k IDs.

### FR-7 Governance

*Given* ≥ 60 % stake & 7-day timelock → *when* VM hash updated → *then* ≥ 95 % validators accept in \< 5 s.

---

## 7\. Capacity & Scaling Plan

| Phase | Users | Daily reads | Storage (10 MB / Passport) | Required PoX/s | Storage nodes (50 GB) |
| :---- | :---- | :---- | :---- | :---- | :---- |
| **Beta** | 0.1 M | 1 M | 1 TB | 150 | 20 |
| **Short-term** | 1 M | 10 M | 10 TB | 1.5 k | 200 |
| **Mid-term** | 5 M | 55 M | 50 TB | 8 k | 800 |
| **Long-term** | 10 M | 120 M | 100 TB | 18 k | 1 600 |

*Vector kernels benchmark at ≈ 25 k ops / GPU—≈ 1.3× headroom in Mid-term.*

---

## 8\. Security & Threat Model

| STRIDE | Threat | Mitigation |
| :---- | :---- | :---- |
| **Spoofing** | Fake PoX receipts | ZK proof of AccessCap; checksummed cap-ID |
| **Tampering** | Shard withholding | Stake-weighted slashing; RS redundancy |
| **Repudiation** | Validator denies fee split | On-chain deterministic split |
| **Information disclosure** | Link reads → users | zk-Access; capped audit trail |
| **DoS** | PoX proof inflation | Gas caps; bulk-lane escape hatch |
| **Elevation of privilege** | Governance hijack | β-weighted veto; 7-day timelock |

*External audits*: α (contracts) → β (zk circuits) – Immunefi bug bounty at mainnet.

---

## 9\. Testing & QA Plan

* **Unit tests** — ≥ 80 % coverage with branch gate  
* **Integration tests** — ≥ 70 % across Passport ↔ PoX ↔ fee-vent  
* **Fuzzing** — `go-fuzz` on PoX receipts; 48 h crash-free  
* **Load & latency** — canary build must keep P95 PoX latency within ± 10 % of baseline  
* **Staged rollout** — DevNet → public testnet → canary subnet → mainnet

---

## 10\. Instrumentation & Alerting

| Metric | SLO | Alert trigger |
| :---- | :---- | :---- |
| **M-1** Active Passports | N/A | — |
| **M-2** Daily PoX reads | N/A | — |
| **M-3** P95 read latency | \< 300 ms | \> 500 ms for 5 min |
| **M-4** SUPER burn % | 5-20 % | \< 5 % for \> 1 day |
| **M-5** Validator APR | \> 3 % | \< 3 % for \> 3 days |

---

## 11\. Road-map & Milestones

| Timeline | Deliverable | Why it unlocks next phase |
| :---- | :---- | :---- |
| **Q4 2025** — DevNet *“Portable Context”* | Browser plug-in α; `supernet-evm-v1` (cosine pre-compile) | Proves mint → read → pay loop |
| **H1 2026** — Mainnet & 1 M users | Fork-less upgrade demo (`v2` adds `vectorAdd`) | Shows revenue burns from block 1 |
| **H2 2026** — SDK GA & 5 M users | Full k-NN pre-compile; Governance V1 multisig | Enables retrieval-augmented AI apps |
| **2027-28** — Verifiable ML | GPU zk-PoX; agent identity layer | Expands fee TAM |

---

## 12\. Key Risks & Mitigations

| Risk | Why it matters | Mitigation |
| :---- | :---- | :---- |
| PoX proof cost spike | Breaks ≥ 40 % margin | Bulk lane; GPU prover roadmap |
| Shard rebuild storms | Hot-spot downtime | Staggered rotation; bounty \+ slash |
| Oracle-pause false positives | Halts chain | Redundant feeds; 2-of-3 quorum |
| Browser key loss / phishing | User loses asset | Social recovery; guardian vault |

---

## 13\. Open Questions

1. **Optimal default Passport size** per vertical (chat vs CRM)?  
2. **Can GPU-based zk-PoX reach \< 300 ms** at 18 k req/s by 2027?  
3. **Should burn % auto-scale** with stake saturation?

---

Diagrams & sequence charts referenced here are stored in Lucidchart → `/SuperNet/PRD/v2/`.

