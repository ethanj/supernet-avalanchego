### 

### SuperNet ContextNet — Updated Investor Narrative

**Version v07 • June 2025**

---

## Short Blurb

**SuperNet – The Portable‑Context Layer‑1 for AI.** SuperNet turns private context into a first‑class, revenue‑sharing on‑chain asset. Each Context Passport mints an encrypted memory root; AI applications pay per‑byte to read it; users and validators split the fees while a portion is burned. A dynamic economic governor keeps the network profitable from its first byte, and a staged roadmap—portable memory today, verifiable compute, agent identity and agent‑to‑agent payments tomorrow—positions SuperNet to become the default Layer‑1 for autonomous AI.

---

## Long Blurb

Modern AI systems awaken each request with amnesia. ChatGPT, Claude, and corporate copilots rebuild context from brittle, private silos that neither users nor smart contracts can audit, transfer, nor monetise. a16z identifies this missing substrate as one of the most important development areas for crypto x AI and calls it [**portable context**](https://a16zcrypto.com/posts/article/ai-crypto-crossovers/)—identity, provenance, and payments cannot interoperate until *memory itself* is composable.

SuperNet promotes memory to a first‑class, fee‑bearing asset via **Proof‑of‑Context (PoX)** and the performance of Avalanche’s consensus:

* **Context Passports** — encrypted Merkle roots anchoring user or agent memory.  
* **Read Monetization** — byte‑metered read licences of encrypted context payable in ETH.  
* **Proof‑of‑Context (PoX)** — ZK‑verified receipts that trigger automatic fee‑split & SUPER burn.

Pilot programmes lock ARR through *pay‑or‑burn* credits before main‑launch, validating a model where **applications (not end‑users)** fund context.

---

# 1 Lite Paper

### 1.1 Introduction — Why Memory Must Become an Asset

While AI models inflate into billions of parameters, their ability to **retain context** stands still: every chat session, API call, or agent run begins tabula rasa, wasting compute, eroding trust, and siloing insight. SuperNet turns context into a crypto‑native asset—portable, metered, and financially aligned with all stakeholders.

### 1.2 Solution Overview

SuperNet is a sovereign, EVM‑compatible Layer‑1 (Avalanche fork) that transforms private data into an on‑chain, revenue‑sharing asset via three core abstractions:

1. **Context Passports** — encrypted Merkle roots anchoring user or agent memory.  
2. **Read Monetization** — byte‑metered read licences of encrypted context payable in ETH.  
3. **Proof‑of‑Context (PoX)** — ZK‑verified receipts that trigger automatic fee‑split & SUPER burn.

This triad forms a self‑reinforcing marketplace:

* **Users** earn a fee split whenever their Passport is recalled;  
* **Applications & agents** pay only for bytes consumed, with predictable economics via a margin‑keeper oracle;  
* **Validators** collect SUPER rewards while compounding burn tightens token supply.

### 1.3 Competitive Positioning — Beyond Generic Data Availability

Generic DA networks (Celestia, Avail, EigenDA) solved *broadcast availability* for roll‑ups but stop there. SuperNet’s mandate is **selective, monetisable recall**—a qualitatively different surface that fuses storage, search, and compute. Avalanche’s sub‑second finality cements a determinism that DA blobs cannot match.

| Vector | Generic DA Chains | SuperNet (Avalanche fork) |
| :---- | :---- | :---- |
| **Data Objective** | *Availability* — prove blobs are published | *Recallability & Monetisation* — gate, meter, and revenue‑share byte reads (PoX) |
| **Query Capability** | Blind download; indexing off‑chain | **Distributed vector search** (ANN on RS‑sharded storage) \+ **Context Graph syscall** for constant‑time relationship queries |
| **On‑Chain Compute** | Minimal | **HyperSDK VM** embeds WASM / CUDA kernels for vector scoring & delta compression |
| **Economic Model** | One‑off write fees | **Recurring per‑read fees** → 45 % users · 50 % validators · 5‑20 % burn |
| **Finality** | Seconds‑minutes (roll‑up latency) | **\<1 s deterministic** (Snowman++ β = 15) |
| **User Incentives** | None | Users *earn* on every read |

### 1.4 Why Portable Context Demands a Layer‑1

1. **Atomic Trust Boundary** — Passports, PoX receipts, and fee‑splits settle atomically under Avalanche’s deterministic finality.  
2. **Economic Harmonisation** — Margin‑keeper enforces ≥ 40 % gross margin chain‑wide; impossible across scattershot roll‑ups.  
3. **Programmable Syscalls** — HyperSDK VMs expose vector kernels, Context Graph, zkTLS, FHE hooks.  
4. **Stake‑Backed Security** — PoX receipts only matter if SUPER stake can be slashed without cross‑chain slippage.  
5. **Road‑Map Extensibility** — Identity and payments build directly on Passport keys; compute proofs reference stored context.

### 1.5 System Architecture & Sharding Strategy

#### 1.5.1 High‑Level Component Stack

| Layer | Core Design | Safeguard |
| :---- | :---- | :---- |
| **Consensus** | **Snowman++ (Avalanche)**; stake in SUPER; β = 15 yields \< 1 s deterministic finality | Oracle‑pause on 6 % SUPER/USDC deviation; 500 M SUPER stake cap pre‑KPI |
| **Data Availability** | EigenDA baseline, Celestia spill | Spill 2× fee maintains UX |
| **Sharded Storage** | RS‑encoded shards, stake‑weighted dispersion | 0.1 SUPER bounty; 1 SUPER slash |
| **Proofs** | Aligned → zkVerify → GPU → Groth16 | Verifiers bond 0.01 SUPER; slash 2× |
| **Vector Compute** | **HyperSDK VM** kernels (cosine, dot‑product, ANN) | Whitelist \+ gas floor |
| **Context Graph Syscall** | O(1) relationship queries over Bloom‑roots | Built‑in gas metering & input‑size caps |
| Passports / AccessCaps | ERC‑721 \+ ERC‑1155 | Hourly nets; monthly pruning |
| Revenue Split | 50 / 45 / 5→20 % | Margin‑keeper ≥ 40 % GM |

*(Full diagrams in appendix.)*

#### 1.5.2 Fault‑Tolerant Sharding

* γ = 0.125 Reed–Solomon (8× overhead) tolerates 87.5 % loss.  
* KZG commits for each row & column; roots aggregated in block header.  
* Stake‑weighted dispersion prevents predictive self‑sharding.  
* ≥ β‑confidence voting power attest receipt; failures rollback or slash.  
* Light clients sample 16‑32 shards; any miss proves withholding.  
* Retrieval nodes decode ≥ k shards and stream to agents.  
* Shard assignments rotate each epoch; churn alarms trigger fast‑rotate.

### 1.6 Core Mechanisms & Economic Flywheel

| Mechanism | Function | Flywheel Effect |
| :---- | :---- | :---- |
| **Fee‑Metered Reads (PoX)** | Each AccessCap burns per‑byte SUPER; PoX receipt auto‑splits & burns. | Reads ↑ → APR ↑ & supply ↓ → attract stake & apps |
| **Margin‑Keeper** | Floats price $0.05‑0.08 / kB (premium) to lock ≥ 40 % GM. | Predictable validator economics |
| **Reward Escrow** | 225 M SUPER vest; unvested burns on slash. | Bootstraps stake \+ deflation |
| **Dual‑Lane Market** | Premium (ZK‑verified) & bulk lanes capture enterprise \+ mass. | Broadens TAM |
| **SUPER Burn** | 5‑20 % of every fee buys & burns SUPER, rising with stake saturation. | Supply contraction tied to usage |

### 1.7 Data Privacy & Key Management

* End‑to‑End AES‑256‑GCM encryption per chunk.  
* Decentralised Key Vault (Shamir shards across wallets & guardians).  
* zk‑Access proofs verify AccessCap without revealing keys.  
* Per‑cap revocation with instant proof failure.  
* Non‑linkable audit trail: cap‑ID, passport‑ID, byte‑count only.

### 1.8 SDK & Developer Experience

* TypeScript, Rust, Python bindings; MIT licence.  
* One‑binary DevNet with light‑client.  
* Circuit templates for chat, vectors, CRM record.  
* Meta‑tx relayer → fiat UX; SUPER settled on‑chain.  
* GraphQL explorer for PoX receipts, burns, splits.

### 1.9 Validator Yield & Unit Economics

At **0.8 M premium reads ⁄ day** @ $0.06 • proof cost $0.04 ⁄ kB:

* Gross revenue $48 k ⁄ day  
* Proof OPEX $32 k ⁄ day  
* GM 40 %  
* Validator share $24 k ⁄ day ⇒ ≈ 5 % APR on **100 M SUPER** staked (assuming $5/SUPER)  
* Burn $2.4 k ⁄ day ≈ 3.7 M SUPER ⁄ yr

Validator cut tapers post‑100 M SUPER stake, boosting burn while maintaining APR through traffic growth.

### 1.10 Governance & Risk Controls

SUPER stakers propose; **β‑weighted** veto within 7 days. Upgrades are time‑locked; SLAs for proof quality & latency are slash‑backed. Cross‑chain proposals can transit via **Avalanche Warp Messaging** if bridged ETH or other assets are later added.

### 1.11 Road‑Map & Milestones

| Phase | KPI Gate | Contingency |
| :---- | :---- | :---- |
| Portable context (H1 2026) | 3 M Passports • ≥ 100 M SUPER stake | Slot auction & bulk marketing |
| Verifiable compute (2027) | Proof cost ≤ $0.012 ⁄ call | De‑scope if \> $0.025 ⁄ call |
| Agent identity (2027‑28) | ≥ 500 paid apps depend on Passports | Defer if \< 250 apps |
| Agent payments (2028‑29) | ≥ $10 M protocol fees | Roll‑up mode if unmet |

### 1.12 Go‑to‑Market

* Free trial 5 GB ⁄ 60 days; 25 % gas subsidy.  
* Pay‑or‑burn credits ($25 k) auto‑burn after 60 days idle.  
* Sprint‑Fund grants post‑conversion, cap $250 k.  
* Ex‑Binance growth; ex‑Google Cloud APAC enterprise.

### 1.13 Funding Plan

| Round | Capital | KPI Gate | Post‑money |
| :---- | :---- | :---- | :---- |
| Angel (soft closed) | $5 M | DevNet \+ 3 pilots | $30 M |
| Seed Q4 2025 | $15‑40 M | Mainnet \+ 100 M SUPER stake | $90‑160 M |
| Series A H1 2026 | $60‑100 M \+ token sale | 1 M Passports • GM ≥ 40 % | TBD |

### 1.14 Conclusion

SuperNet marries **Proof‑of‑Context** with Avalanche’s blazing finality to create the first chain where *reads* fuel a deflationary flywheel. By unifying sharded storage, distributed vector search, and Context Graph syscalls under a single, deterministic Layer‑1, it delivers capabilities no generic DA chain can match. Disciplined economics, slash‑backed governance, and a stepwise roadmap position SuperNet to capture the $2–5 B upside of becoming the AI stack’s default memory layer.

---

*Diagrams, code samples, and technical appendix follow in supplementary materials.*

