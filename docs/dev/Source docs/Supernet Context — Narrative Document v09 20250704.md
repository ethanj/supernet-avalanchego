# SuperNet Narrative Document v09 • 4 July 2025

## SuperNet Short Blurb

**SuperNet – The L1 for Portable AI Context and Selective, Monetizable Recall.** a16z identifies [**portable context**](https://a16zcrypto.com/posts/article/ai-crypto-crossovers/) as one of the most important development areas for the intersection of crypto and AI. SuperNet fuses on‑chain storage, search and compute so that personal context becomes a portable revenue‑sharing digital asset. Proof‑of‑Context meters every *read* of encrypted data, while Proof of Compute‑of‑Work‑for‑AI rewards validators for verifiable context comptute—not wasteful hashing. A hot‑swappable, modular design lets the chain upgrade at the speed of AI, making SuperNet the natural substrate for autonomous agents and their memories. A dynamic economic governor keeps the network profitable from its first byte, and a staged roadmap—portable context today, verifiable compute, agent identity and agent‑to‑agent payments tomorrow—positions SuperNet to become the leading L1 for autonomous AI.

## 

## SuperNet Long Blurb

Today’s AI agents and systems are often missing valuable user data that could significantly improve their performance and personalization. AI context is scattered across opaque silos that neither users, applications, nor smart contracts can access, audit or monetise. a16z identifies [**portable context**](https://a16zcrypto.com/posts/article/ai-crypto-crossovers/) as one of the most important development areas for crypto and AI today. **SuperNet’s mission is selective, monetizable context recall**—a qualitatively new surface where storage, vector search and compute are fused into a single, programmable primitive.

**Built as a modular blockchain**, SuperNet separates consensus, storage, vector‑search and proof layers so each can be upgraded without a hard fork. Validators run SIMD‑accelerated kernels that index encrypted *Context Vectors* per user, while hash‑linked references point to richer data off‑chain. The result is a sub‑second recall of context that no single dApp or Web2 AI system holds hostage.

**AI Context is the new oil** and economically, SuperNet flips the script to serve the emerging AI data market. In most chains reads are free; on SuperNet **reads are valuable events**. When an agent unlocks context, **Proof‑of‑Context (PoX)** burns SUPER per byte; fees flow 45 % to the user, 50 % to the validator and 5–20 % to a protocol burn, embedding deflation at the heart of adoption. Compute is secured by **Proof-of-Compute**, where validators are paid for real AI computation.

**AI is evolving faster** than any technology we have witnessed and it needs a chain capable of keeping up with this change. A pointer‑based upgrade system, versioned syscalls and feature flags let the network evolve without forks, at the speed of the AI industry, in weeks, not years. 

**Low friction** is needed if we want blockchain AI solutions to be adopted in mass. **SuperNet has an easy and efficient SDK** that enables web3 and web2 developers to integrate in current wallets, browser plugins, websites, applications, marketing and adtech. Applications can collect, access and monetize context data for users in a frictionless way that puts the user in control, enabling rapid adoption.

With selective recall, deflationary economics and a future‑proof architecture, SuperNet is positioned to become the default context layer where agents think, users earn and capital compounds on every byte of remembered experience.

## 

## SuperNet Light Paper

### 1 Introduction — Context as Capital

Today’s AI agents and systems are often missing valuable user data that could significantly improve their performance and personalization. AI context is scattered across opaque silos that neither users, applications, nor smart contracts can access, audit or monetise. a16z identifies [**portable context**](https://a16zcrypto.com/posts/article/ai-crypto-crossovers/) as one of the most important development areas for crypto and AI today. **SuperNet’s mission is selective, monetizable context recall**—a qualitatively new surface where storage, vector search and compute are fused into a single, programmable primitive.

SuperNet elevates Context to an *asset class*: encrypted context roots live on‑chain; applications pay to read them; validators and users split the fees while a mandatory burn compounds scarcity. This paper lays out how a modular L1—purpose‑built for AI context—makes that flywheel inevitable.

### 2 Mission — Selective, Monetizable Recall

**Mission Statement** To give every user and agent sovereign control over their context data while turning *recall itself* into a revenue‑sharing economic primitive.

Where generic data‑availability chains stop at proving *publication*, SuperNet guarantees *recallability*: low‑latency search, audited access caps and per‑byte metering so that valuable memories can be exchanged like liquidity.

### 3 Design Principle — A Truly Modular Blockchain

SuperNet is architected as a constellation of replaceable units:

* **Consensus Layer (Snowman++ fork).** Stake‑weighted BFT finality in \<1 s.  
* **Storage Shards.** Reed–Solomon‑encoded blobs dispersed by stake weight.  
* **Vector‑Search Kernel.** Pluggable ANN engines (IVF‑PQ → HNSW → FAISS‑GPU) compiled to WASM/CUDA and sandboxed in HyperSDK.  
* **Proof Layer.** Multiple back‑ends share an ABI‑stable `verify()`—TEEs today; ZK‑STARKs or FHE tomorrow.  
* **Economic Governor.** On‑chain controller that can raise gas floors, adjust PoX splits or plug‑in new reward formulas *without a hard fork*.

Because each module is gate‑kept by a hash‑map in governance, upgrading any single part requires only a majority‑vote pointer change—not a protocol split—making SuperNet uniquely future‑proof in a field where AI primitives iterate quarterly.

### 4 Optimised for AI Context

**4.1 Vector‑Native Compute.** Every validator exposes SIMD kernels for cosine and dot‑product—turning 256‑dimensional embeddings into constant‑time queries.

**4.2 Compact On‑Chain Footprint.** A user’s *Context Vector*—encrypted, Δ‑compressed and chunked—fits in **2–3 KB**. Hot state stays on‑chain; cold worksheets and raw media remain off‑chain but are hash‑linked for auditability.

**4.3 Indexing & Graph Links.** A *Context Graph* syscall provides O(1) edge look‑ups between addresses, embeddings and off‑chain CIDs. Agents can therefore jump from “user → preference → merchant inventory” without pagination.

**4.4 Secure Encryption.** Vectors are AES‑256‑GCM‑encrypted; access caps are proven with zk‑Access receipts so validators meter bytes without ever seeing plaintext.

### 5 Economic Model — PoX Reads \+ PoC

| Event | Mechanism | Reward Flow |
| :---- | :---- | :---- |
| **Read Context** | **Proof‑of‑Context (PoX)** burns SUPER per byte; ZK‑receipt auto‑splits fees | 45 % user · 50 % validator · 5–20 % burn |
| **Compute** | **Proof‑of‑Compute (PoC)**  rewards validators for verifiable compute on AI tasks such as vectorization, vector search, graph search and future AI related tasks around identity and payments | Supernet Token for Context Indexing |

### 6 Upgradability Without Forking

* **Pointer‑Based Modules.** Critical contracts (Verify, Governor, Kernel Registry) are referenced by address, letting governance swap implementations in one tx.  
* **Versioned Syscalls.** The HyperSDK VM dispatches on `syscall_id‖version`, so new opcodes coexist with legacy ones.  
* **Graceful Feature Flags.** Apps can opt‑in to fresh modules block‑by‑block, enabling A/B testing before canonicalisation.

Net result: the chain can adopt a next‑gen prove‑system or embedding format in weeks—not years—without fragmenting liquidity.

### 7 Competitive Positioning

Celestia, Avail and EigenDA made *publish‑once* cheap. SuperNet monetises the *recall* that follows. By fusing vector search, Access Caps and PoX metering under sub‑second finality, it owns the high‑margin slice where data turns into insight.

### 8 System Architecture

SuperNet weaves three layers into one deterministic pipeline:

1. **Execution — HyperSDK VM.** Runs WASM/CUDA kernels deterministically; every cycle is metered.  
2. **Consensus — Snowman++ β = 15.** Finality in \<1 s across 1 k validators.  
3. **Proof Layer — Multi‑Modal.** Re‑exec (cheap), TEE (low‑latency) or zk‑STARK (maximum integrity) selectable per block.

Below this sits the **Sharded Storage Mesh** (RS 8, k = 16) and an **Index Relay Network** for low‑latency vector recall.

### 9 Core Mechanisms & Economic Flywheel

1. **Fee‑Metered Reads → Burn → Scarcity.** Higher recall drives validator APR *and* token deflation.  
2. **PoCPoI → AI ComputeVector Index**High quality pre-processing vector data structure for data read and query  
3. **Margin‑Keeper.** An on‑chain oracle raises per‑byte prices to lock ≥ 40 % gross margin network‑wide.

The tighter the loop, the more stake, the lower the cost of capital for apps—and the faster SuperNet becomes default Context infra.

### 10 SDK & Developer Experience

`The SuperNet SDKsupernet‑sdk v0.1` abstracts compile, encrypt, sign, submit for both PoX reads and PoCW‑AI tasks. The SDK is intended to allow web3 and web2 developers to easily integrate SuperNet context collection and reading with minimal new code and effort.

### 101 Road Map

* **Portable Context GA – H1 2026.** 3 M Passports; ≥ 100 M SUPER staked.  
* **Agent Identity & Payments – 2027+.** DID registry and micropayment rails.

### 112 Conclusion

SuperNet transforms AI context into hard digital collateral. Its fusion of **PoX‑metered recall** and **PoCPoW‑AI compute**, wrapped in a modular, fork‑less architecture, positions it as *the* Layer‑1 where Context earns, agents think and builders iterate at the speed of AI. With a roadmap starting with context and adding verifiable compute, agent identity and agent‑to‑agent payments tomorrow, SuperNet is positioned to become the default L1 for autonomous AI.

### 

