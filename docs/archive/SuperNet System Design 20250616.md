## **1 Overview, Vision, Requirements**

### **1.0 Introduction**

Supernet is a layer‑1 blockchain purpose‑built for *autonomous AI agents*.  It couples a deterministic RISC‑V execution environment with flexible proof paths—re‑execution, TEE attestation, or zk‑STARKs—so every task can trade latency for assurance without leaving a single trust domain.

### **1.1 Vision & Mission**

• **Vision**  Unlock a global economy where agents transact, reason, and learn on an open, verifiable compute layer.

• **Mission**  Provide developers a modular tool‑chain (LLVM→RISC‑V), a fair validator market, and cryptographic guarantees that scale from hobby inference to regulated enterprise workloads.

### **1.2 Functional Requirements**

* Deterministic 64‑bit RISC‑V VM with gas‑metered syscalls  
* Native deferred‑transaction primitive for long‑running AI jobs  
* Agent & DID registry for on‑chain service discovery and calls  
* Triple proof modes: re‑exec (dev), TEE quote (\< 200 ms), zk‑STARK (\< 10 s)  
* Governance rail enabling binary hot‑upgrades without chain forks

### **1.3 Non‑Functional Requirements**

* Block time 2‑3 s, ≥ 1 000 TPS simple transfers  
* P99 RPC read latency ≤ 200 ms from tier‑1 regions  
* ≥ 99.5 % node uptime; fresh validator state‑sync in \< 12 h  
* Tolerate up to ⅓ Byzantine stake; slash on double‑sign, invalid proof  
* Developer tool‑chain: CLI, VS Code plugin, mock‑prover (CI in \< 2 min)

## **2 Interfaces**

### **2.1 Protocol‑Level Interfaces**

#### **2.1.1 Application-Consensus Interface (CometBFT ABCI++)**

CometBFT communicates with the Supernet application state machine via ABCI++ protocol:

| ABCI Method | Purpose | Supernet-Specific Logic |
| :---- | :---- | :---- |
| CheckTx | Pre-validate transactions before mempool | Signature, nonce, gas limit checks |
| PrepareProposal | Block proposer modifies transaction list | **Intra-block ordering logic** \- orders deferred transactions after their condition-satisfying transactions |
| ProcessProposal | Other validators verify proposed block | Validates transaction ordering satisfies deferred-tx dependencies |
| DeliverTx | Execute transaction in committed block | RISC-V VM execution with state updates |
| Commit | Finalize new state root | Persist SMT root to database |

**Key Enhancement**: PrepareProposal enables intelligent intra-block transaction ordering. A proposer can scan the mempool for condition-satisfying transactions (e.g., oracle updates) and place them before dependent deferred transactions, allowing both to execute in a single block, removing the "wait one block" UX tax.

#### **2.1.2 Transport**

* Port 7000/TCP – multiplexes all binary messages.  
* Fixed 16‑byte header: MAGIC(4) · vMaj(1) · type(1) · flags(2) · len(8)  
* Compression flag bit‑0 (gzip); stream‑end bit‑1.  
* Idle timeout 45 s → peers send Ping.

#### **2.1.3 Peer‑to‑Peer (P2P) Network Layer**

| MsgType | Purpose | Notes |
| :---- | :---- | :---- |
| 0x01 Hello | handshake, nonce exchange | carries node pubkey, chain‑id |
| 0x03 Ping / 0x04 Pong | liveness every 20 s | epoch echoed |
| 0x0A AddrList | advertise up to 32 peers | gossip fan‑out \= 2 |
| 0x0B SnapshotReq / 0x0C Chunk | state‑sync chunks (16 MiB) | supports bzip2 |

#### **2.1.4 Consensus Wire**

* BlockProposal 0x20 – contains Tx hashes \+ proof‑hint bitmap.  
* Vote 0x21 – prevote/precommit bit \+ sig; deterministic 2‑step BFT.  
* FinalityTarget 2–3 s at ≤ 1 000 TPS baseline.

### **2.2 Client‑Facing Interfaces**

#### **2.2.1 JSON‑RPC 2.0 (port 8545 HTTPS)**

eth\_sendRawTx(txBytes)      → {hash}

eth\_getTx(hash)             → {status, height, proofType}

state\_get(key,height?)      → {value, proof}

Auth: JWT header for \>10 r/s; free tier 5 r/s IP‑quota.

#### **2.2.2 gRPC Gateway (port 8443\)**

BroadcastTx, SimulateTx, SubscribeEvents; protobuf schema v1.

#### **2.2.3 WebSocket Event Feed (/events/ws)**

Stream objects: NewBlock, TxResult, ProofFail, Slash.

### **2.3 Proof‑Layer Interfaces**

**Attestation & stateRoot binding:** For both TEE and ZKP paths the proof payload must commit to the block-hash *and* the resulting state-root. In the TEE quote we embed SHA-256(block || stateRoot) in the REPORT\_DATA field; in the STARK manifest the same digest sits under `publicInputsHash`. This prevents a producer from swapping proofs between blocks.

#### **2.3.1 TEE Quote Envelope**

struct QuoteMsg {

u8   quoteType;   // 0=SGX-DCAP,1=SEV-SNP

vec  quoteBytes;  // vendor binary

byte measurement\[32\];

**byte stateRootBinding\[32\];  // TEE quote MUST embed sha256(block‖stateRoot)**

}

**Critical Enhancement**: TEE quotes must cryptographically bind the computed stateRoot via the REPORT\_DATA field to prevent state-proof forgery.

#### **2.3.2 ZK‑Proof Manifest (JSON side‑car)**

{

"type":"stark",

"field":"BN254",

"traceRows":3891203,

"friSteps":5,

**"publicInputsHash":"0xa3f...bc7"  // SHA-256(block‖stateRoot)**

}

Submitted via BlobPush. Proof chunk ≤ 64 KiB; full blob ≤ 400 KiB.

#### **2.3.3 Verifier ABI (precompile 0x000…05)**

verify(bytes manifest, bytes proof) returns (bool)

gasCost \= 500k \+ 3·traceRows/1024

#### **2.3.4 Timeout / Slashing**

* PROOF\_TTL default 900 s.  
* If BlobStatus ≠ "complete" or verifier returns false ⇒ broadcast ProofFail; proposer stake slashed 0.5 %.  
* **Graceful degradation**: If TEE attestation service offline \> 300s, automatically switch to re-execution mode

### **2.4 Deferred‑Transaction Workflow**

| Step | MsgType | Key fields |
| :---- | :---- | :---- |
| Commit | 0x20 Commit | hash, ttl |
| Fulfil | 0x21 Fulfil | commitHash, output, proofHint |
| Reveal | 0x22 Reveal | commitHash |
| Timeout | 0x23 RevertNotice | auto by validators |

TTL range 30–3 600 s; auto‑refund gas on revert.

**Event-Driven Workflows**: Agents post deferred Tx with `condition = {type:"STATE", target:addr, key:bytes, value:bytes}`. Condition-Monitor service moves transactions on-chain once conditions are satisfied, enabling *IF-THIS-THEN-THAT* multi-agent DAGs without off-chain cron jobs.

**Condition Monitor Service**: Background service on each node continuously monitors blockchain state and external events to detect when deferred transaction conditions are satisfied, automatically moving them from DeferredMempool to main Mempool.

### **2.5 Agent and DID Registry**

* 0x50 AgentRegister(pubKey,didUrl,meta) → returns agentId.  
* 0x51 AgentCall(senderId,destId,method,payload,capSig) → routed tx.  
* 0x52 AgentKeyRotate(agentId,newPubKey).

Lookup complexity O(log N); DID fetch hard‑timeout 500 ms.

#### **2.5.1 Agent Interaction Protocol (AIP) Schema**

**JSON Schema for Agent Communication:**

{

  "version": "1.0",

  "messageTypes": {

    "request": {

      "agentId": "string",

      "method": "string",

      "params": "object",

      "nonce": "uint64",

      "signature": "bytes"

    },

    "response": {

      "requestId": "string",

      "result": "object",

      "error": "string?",

      "signature": "bytes"

    }

  }

}

**Protobuf Definitions for Binary Efficiency:**

syntax \= "proto3";

message AgentRequest {

  string agent\_id \= 1;

  string method \= 2;

  bytes params \= 3;

  uint64 nonce \= 4;

  bytes signature \= 5;

}

message AgentResponse {

  string request\_id \= 1;

  bytes result \= 2;

  string error \= 3;

  bytes signature \= 4;

}

### **2.6 Spam‑control & Reputation**

* **10 SPN stake‑to‑register** prevents Sybil spam attacks  
* Agents may attach W3C Verifiable Credentials (audit badge, KYC tag) discoverable via the registry  
* **Dormant DIDs pay \~300 gas/month rent**; non‑paying entries expire, capping trie growth  
* **Monthly DID rent burn** contributes to token deflation

### **2.7 Model‑Marketplace Channel**

* 0x60 ModelMint(sha256,licenseUri) → ERC‑4519 tokenId.  
* 0x61 LotCreate(tokenId,startPrice,endPrice,duration) → lotId.  
* 0x62 Bid(lotId,amount); 0x63 Settle(lotId). Fees: 2 % maker / 0.5 % taker auto‑split.

Encrypted weight blob stored in DAS; availability proof required at mint.

### **2.8 Encrypted Weight Escrow**

* ModelMint stores model weights AES‑256‑GCM‑encrypted; the symmetric key is sharded (Shamir 5‑of‑7) among DAS providers  
* Key‑shares unlock only after Settle, guaranteeing licence transfer before decryption  
* **Escrow-release call** triggers automatic key reconstruction and weight decryption

### **2.9 Governance and Upgrade Rail**

* 0x70 Proposal(type,binaryCID,jsonMeta)  
* 0x71 Vote(proposalId,vote) – uint8 (0=no,1=yes,2=abstain).  
* Hot‑patch activates at upgradeHeight; ≥ 34 % veto broadcast cancels.

### **2.10 Telemetry and Monitoring**

* Prometheus /metrics on 9100 – block time, TPS, proof‑mix.  
* OpenTelemetry gRPC for traces (span per Tx).  
* Webhook 0x80 Alert(eventType,json) → PagerDuty \< 60 s SLA.

**Bandwidth/Storage Telemetry Collectors:**

* `network_bandwidth_mbps{direction="inbound|outbound"}` \- Real-time bandwidth usage  
* `storage_growth_gb_per_day` \- Daily storage growth rate  
* `state_size_gb` \- Current world state size  
* `historical_data_tb` \- Cumulative blockchain history size

### **2.11 Unified Account Object**

Every ledger entry, human or AI, is encoded as:

{

  nonce: u64,

  balance: u256,

  codeHash: \[32\]byte,

  storageRoot: \[32\]byte,

  did: string

}

* `codeHash ≠ 0` ⇒ the account is an on-chain AI agent; `0` ⇒ EOA  
* `storageRoot` points to a sparse-Merkle sub-trie, enabling single-account proofs in \~O(log N)  
* `did` field stores W3C DID for agent identity framework

## **3 Core Data Structures and State Layout**

### **3.0 Overview**

All on‑chain state is kept in a deterministic **Sparse Merkle Tree (SMT)** keyed by 32‑byte paths. Leaf records are ABI‑encoded structs; every state‑changing tx emits a new root committed in the block header.

### **3.1 Account & Agent Storage**

| Field | Bytes | Comment |
| :---- | :---- | :---- |
| `nonce` | 8 | anti‑replay counter |
| `balance` | 16 | native token (u128) |
| `agentId` | 4 | 0 if EO‑A; \>0 links to Agent tbl |
| `storageRoot` | 32 | subtree for contract/agent vars |
| `did` | var | W3C DID string up to 128 B |

Key path: `0x00 || keccak(pubKey)`.

### **3.2 Deferred‑Tx Commit Table**

| Field | Bytes | Details |
| :---- | :---- | :---- |
| `commitHash` | 32 | Poseidon(input) |
| `ttl` | 4 | seconds remaining |
| `owner` | 20 | account addr |
| `status` | 1 | 0=pending 1=fulfilled 2=dead |

Key path prefix `0x01`.

### **3.3 Proof Metadata Index**

Stores manifest for every blob CID so light clients can pre‑filter downloads.

struct ProofMeta {

u8  proofType;    // 0=REEXEC 1=TEE 2=ZK

u32 rows;         // trace rows if ZK

u64 ttl;          // expiry at block height

}

Key: `0x02 || cid`.

### **3.4 Performance Targets**

| Section | Metric / Item | Figure | Quick-Math & Rationale |
| :---- | :---- | :---- | :---- |
| **Network Scale** *(Year-3 target)* | Validators | **1 000** | Sized for 1⁄3 Byzantine tolerance with global coverage |
|  | Active accounts | **10 M** | consumer \+ bot agents |
|  | Sustained TPS | **500** | 60 % simple transfers, 40 % agent calls |
|  | Avg tx payload | **250 B** | RLP-encoded header \+ sig |
|  | **Gossip load / node** | `500 tx · 250 B = 125 KB s⁻¹ ≈ 1 Mb s⁻¹` | pure flood-sub |
|  | **Block propagation** | `1 MB block / 2 s = 0.5 MB s⁻¹ ≈ 4 Mb s⁻¹` | 2 s block time |
|  | **Total wire BW / node** | **5–10 Mb s⁻¹** | includes headers, proof blobs |
|  | **State DB** | `10 M · 1 KB = 10 GB` | world-state trie on SSD |
|  | **Archive growth** | `500 · 250 B · 86 400 · 365 ≈ 3.9 TB yr⁻¹` | drives pruning & snapshots |
| **Exec & Verify** | Simple transfer | **≈ 10 k cycles** | sig-verify \+ balance update |
|  | Agent call | **1 M – 10 M cycles** | AI preprocessing / crypto ops |
|  | Block cycle budget | **≤ 1 B cycles** | analogue to "block gas limit" |

**Design take-aways**: 5-10 Mb s⁻¹ bandwidth & 10 GB state fit commodity hardware; 4 TB yr⁻¹ archive means pruning is mandatory to avoid centralisation.

### **3.5 Deterministic VM & Gas Metering**

*Supernet charges for raw work, not abstraction.*

* **Cycle-based gas:** each RV64GC instruction carries a static cycle price derived from CKB-VM / PolkaVM benchmarks  
* **1 B-cycle block cap** keeps worst-case re-execution \< ≈ 2 s on 16-core commodity servers  
* Harvard memory model; all syscalls that touch clocks, FS, or network are trapped, ensuring bit-for-bit replay

### **3.6 Agent Registry State**

| Field | Bytes | Comment |
| :---- | :---- | :---- |
| `pubKey` | 32 | ed25519 |
| `didUrl` | var | utf‑8 up to 96 B |
| `meta` | var | json blob ≤ 256 B |

Key: `0x03 || u32(agentId)`.

### **3.7 Model NFT & Lot Tables**

*Model* (`0x04 || tokenId`)  → `{sha256, licenseUri, owner}`

*Lot*   (`0x05 || lotId`)    → `{tokenId,startPrice,endPrice,deadline}`

### **3.8 Governance Ledger**

*Proposal* (`0x06 || propId`) → `{type,binaryCid,yes,no,abstain,endHeight}`

*Voter bitmap* (`0x07 || propId || validatorIdxChunk`) stores compressed bitset.

### **3.9 Telemetry Snapshots (Optional Pruning)**

`0x08 || blockHeight`  → RLP `{tps,avgGas,proofMix}`; nodes may prune \>90‑day data.

### **3.10 State Size Targets**

* Full node ≤ 250 GB for first 10 M blocks.  
* Light client sync ≤ 12 h over 30 Mbps.

## **4 Consensus, Execution, and Proof Pipeline**

### **4.0 Overview**

Blocks flow through four deterministic stages:

1. **Mempool Admission** – P2P node validates signature, nonce, and basic gas.  
2. **Proposal & BFT Commit** – CometBFT 2‑step (prevote / precommit) reaches ≥ ⅔ voting power.  
3. **State Transition** – Deterministic RISC‑V execution plus optional proof capture.  
4. **Proof Finalisation** – Blob upload (if ZK) or quote attach (if TEE) within `PROOF_TTL`.

### **4.1 Consensus Parameters**

| Parameter | Value | Description |
| :---- | :---- | :---- |
| BlockTimeTarget | 2.5 s | proposer rotates round‑robin |
| MaxTxPerBlock | 5 000 | at 250 B avg → ≈ 1 250 KB |
| EvidenceWindow | 168 h | equivocation proof must surface here |
| SlashFractionDouble | 0.05 | 5 % stake burned on double‑sign |
| UnbondingPeriod | 14 d | stake unlock wait |

### **4.2 Execution Engine**

* **ISA**: 64‑bit RISC‑V RV64IM.  
* **Gas Unit**: 1 gas \= 1 deterministic cycle.  
* **Syscalls**: `storage_read`, `storage_write`, `defer`, `emit_event`.  
* **Forbidden ops**: CSR access, `rdcycle`, `ecall` (except env syscalls).  
* **Language Support**: LLVM front‑ends ➔ Rust, C/C++, Go, Zig.

### **4.3 Verification Paths \- Deep Dive**

| Path | What producers attach | Validator work | Latency (est.) | When to use |
| :---- | :---- | :---- | :---- | :---- |
| **REEXEC** | *nil* | deterministically replay Tx list | ≤ block-time | DevNet, low-cap nodes |
| **TEE** | DCAP/SNP quote with `REPORT_DATA = SHA-256(block∥stateRoot)` | verify cert \+ sig chain | ≈ 10 ms | Privacy tasks, early mainnet |
| **ZKP** | STARK manifest \+ proof (≤ 400 KiB) | run Groth16/STARK verifier | 5-15 ms | High-throughput, post-Phase-1 |

**Timeout/Safety:** proofs must arrive ≤ 900 s post-block; missing/invalid ⇒ broadcast *ProofFail* and slash 0.5 % proposer stake.

**Graceful Degradation Logic**: If TEE attestation service is unreachable for \>300s, nodes automatically fall back to re-execution mode to maintain network liveness.

### **4.4 Proof Lifecycle Timers**

| Timer | Value | Action on Expiry |
| :---- | :---- | :---- |
| PROOF\_TTL | 900 s | proposer slashed 0.5 %, txs reverted |
| BLOB\_GC | 30 d | DAS prunes proof; header root stays |
| REEXEC\_WINDOW (dev) | 7 d | network forces switch to TEE/ZK |
| **TEE\_ATTESTATION\_TIMEOUT** | **300 s** | **Auto-switch to REEXEC mode** |
| **STARK\_VERIFY\_TIMEOUT** | **60 s** | **Reject proof, slash proposer** |

### **4.5 Block Structure**

struct BlockHeader {

u64  height;

u64  time;

byte prevHash\[32\];

byte appHash\[32\];        // global SMT root

byte txRoot\[32\];

byte proofMix\[32\];       // merkle of per‑tx proofType

u32  proposerId;

}

Body order: `Txs[]` → `ProofManifest[]` (if any) → `BlobCIDs[]`.

### **4.6 Fork Choice & Finality**

* **Instant Safety**: once ≥ ⅔ precommit signatures observed, header is irrevocable.  
* **Liveness**: tolerates up to 1/3 offline ≤ 3 × BlockTimeTarget delay via round‑skips.

### **4.7 Deferred Transaction Engine**

**Condition Monitor Service Implementation:**

1. **DeferredMempool Management**: Separate storage pool for deferred transactions  
2. **Condition Evaluation Loop**: Background service checks blockchain state every block  
3. **Trigger Detection**: Monitors state changes, oracle updates, time conditions  
4. **Transaction Activation**: Moves satisfied deferred transactions to main mempool  
5. **Expiry Handling**: Automatic garbage collection of expired transactions

**Internal Service Resource Limits:**

* Max 10,000 active deferred transactions per node  
* Condition evaluation timeout: 100ms per transaction  
* Memory limit: 512MB for DeferredMempool  
* CPU throttling: Max 5% CPU usage for condition monitoring

### **4.8 Upgrade Flow Example**

1. Proposal type `BINARY_UPGRADE` with new runtime hash.  
2. Voting period 14 d; must hit 50 % turnout and 66 % yes.  
3. At `upgradeHeight` every node hot‑loads the WASM runtime.  
4. Any node running old binary after 1 h gets tombstoned (auto‑slash 1 %).

### **4.9 Telemetry of Consensus Health**

Prometheus keys:

* `consensus_block_time_seconds_bucket{le="2.5"}`  
* `consensus_double_sign_total`  
* `proof_mode_ratio{mode="zk"}`

Grafana dashboard flags red if blockTime \> 5 s for 6 consecutive heights or zk proof‑fail count \> 3 per hour.

## **5 Token Economics and Validator Incentives**

### **5.0 Supply Overview**

| Metric | Value | Notes |
| :---- | :---- | :---- |
| Genesis Supply | 1 000 000 000 **SPN** | fixed cap, minted at block 0 |
| Annual Inflation | 5 % base \+ 2 % proof‑rebate buffer | block‑proportional |
| Halving cadence | none | inflation fixed unless governance vote |
| Burn sources | 100 % of tx fee, 50 % of slashed stake, DID rent | reduces circulating |

Inflation buffer auto‑tops the **Rebate Pool**; unused buffer rolls into burn at year‑end.

### **5.1 Gas Model**

| Op‑class | Gas Cost | Comment |
| :---- | :---- | :---- |
| RISC‑V cycle | 1 gas / cycle | deterministic count |
| Storage read | 800 | cached ≤ 3 reads \= 200 |
| Storage write | 2 000 \+ 50 gas per byte | SMT leaf rewrite |
| Deferred commit | 1 500 | covers commit entry |
| ZK proof verify | `500 000 + 3·rows/1024` | precompile formula |

Gas price floored at **10 gwei**; floating algorithm targets ≤ 30 % block full.

**Dynamic Proof-Mix Gas Multiplier:**

| Proof path | Multiplier on base gas | Rationale |
| :---- | :---- | :---- |
| REEXEC | × 1.0 | No external CAPEX |
| TEE | × 1.2 | Amortises enclave hardware & attestation ops |
| ZKP | × 1.4 | Funds GPU/ASIC prover farms |

Multipliers auto‑recalculate each epoch from the observed proof mix so the network never over‑pays for under‑used paths.

### **5.2 Validator Rewards**

| Source | Split | Frequency |
| :---- | :---- | :---- |
| Inflation (5 %) | 98 % validators · 2 % treasury | per‑block |
| Tx Fee burn | 50 % burned · 50 % **fee rebate** pool | per‑block |
| Proof Rebate (–30 % tensor) | funded from 2 % buffer | on proof approval |
| Slash Penalties | 50 % burned · 50 % whistle‑blower | instant |

Stakers delegate; validator commission cap 20 %.

### **5.3 Slashing & Security Budget**

| Offence | Penalty | Jailing |
| :---- | :---- | :---- |
| Double‑sign | 5 % stake | 14 d |
| ProofFail (ZK invalid / blob timeout) | 0.5 % stake | 2 d |
| TEE Quote forged | 1 % stake | 30 d |
| Downtime \> 24 h | 0.1 % stake | until heartbeat |

10 % of all slashed SPN funds the **Security DAO** for audits and bounty payouts.

### **5.4 APR Simulation (Baseline Year‑1)**

Assumptions: 1 000 TPS avg, 50 SPN/tx, gas price 10 gwei, SPN \= $0.10.

| Stake Share | Gross APR | Net APR (10 % ops cost) |
| :---- | :---- | :---- |
| 1 % | 14.3 % | 12.8 % |
| 0.1 % | 14.1 % | 12.6 % |
| 0.01 % | 13.8 % | 12.4 % |

Gini target \< 0.25 enforced via VRF lottery; pool rewards rebalance weekly.

### **5.5 Rebate Logic for Tensor Proofs**

If `manifest.rows ≥ 1 000 000` **and** proof verifies within 10 s wall‑clock, user gets 30 % gas refund credited to `RebatePool` balance.

RebatePool drains at max 2 % yearly inflation; if empty, refunds pro‑rata.

### **5.6 Governance Treasury**

* Receives 2 % of inflation, 50 % of all slashed stake.  
    
* Funds:  
    
  * Core dev grants  
  * zk‑ML research bounties  
  * Cross‑chain bridge audits

Treasury spends via on‑chain Proposal type `TREASURY_PAYOUT` with 3‑of‑5 multi‑sig council veto.

### **5.7 Token Holder Utility Summary**

| Actor | Utility |
| :---- | :---- |
| Validator | stake, earn inflation \+ fees, slash exposed risk |
| Delegator | passive yield, vote in governance |
| dApp User | pay gas in SPN, receive rebates for proofs |
| Model Owner | earn SPN royalties, stake for listing |

## **6 Security and Risk Management**

### **6.0 Threat Model Overview**

| Layer | Threat | Example Impact |
| :---- | :---- | :---- |
| Network | Eclipse, DDoS | Block halt / censorship |
| Consensus | 34 % Byzantine stake | Finality violation |
| Execution | VM non‑determinism, RCE | State split, chain crash |
| Proof Layer | Invalid STARK / forged quote | False state accepted |
| Hardware | SGX/SEV micro‑arch leak | Witness key exfiltration |
| Economic | Fee spam, sandwich attacks | Validator reward skew |

### **6.1 Network & P2P Hardening**

* **Noise‑IK handshake** between peers (AES‑GCM \+ X25519).  
* **Rate‑limit**: 128 conns/IP, 10 MB/s combined.  
* **Peer scoring**: rejects nodes with \>20 % invalid traffic over 1 h.

### **6.2 Consensus Safety Controls**

* Double‑sign detection in block header \+ evidence pool.  
* **Light‑client fork proof**: header signed by ≥1/3 v.power triggers auto‑pause.  
* **Unbonding locks**: 14 d exit prevents instant exit after attack.

### **6.3 Execution Sandboxing**

* RISC‑V VM compiled with `-static -fstack-protector-strong -Wl,-z,relro`.  
* No syscalls beyond pre‑audited host functions.  
* Gas abort after 20 million cycles (per tx).

### **6.4 Proof‑Layer Defences**

| Mode | Key Checks |
| :---- | :---- |
| Re‑exec | Re‑run VM trace – rejects divergence |
| TEE | Intel DCAP quote; CPUSVN \>= latest; measurement hash matched to audit binary |
| ZK | STARK verifier precompile; manifest hash stored in header; fuzz corpus ≥100 M cases |

`PROOF_TTL` and 0.5 % proposer slash back‑stop all modes.

### **6.5 Side‑Channel & Hardware Risk**

* Constant‑time AES tables in VM crypto helper.  
* SGX mitigation set: LFENCE after EEXIT; disable RDTSCP.  
* GPUs required exclusive context; SM counters masked.

### **6.6 Economic & Game‑Theory Safeguards**

* **VRF lottery** spreads task rewards → Gini target \<0.25.  
* Fee floor auto‑adjusts to 10 × median gas to deter spam.  
* Treasury buys back SPN if burn rate \<1 % / year.

### **6.7 Incident‑Response Playbook**

1. **Detect** – Prometheus alert `consensus_double_sign_total>0` or `proof_fail_rate>5/h`.  
2. **Pause** – ⅓+ healty validators broadcast `PAUSE` signal; mem‑pool stops new tx.  
3. **Root‑cause** – Core dev triage in \<4 h, public post‑mortem \<24 h.  
4. **Hot‑patch** – Upgrade proposal fast‑track (veto window 6 h) if safety bug.

Emergency fund: 10 % of Treasury earmarked for seed white‑hat rewards and user refunds.

### **6.8 Resilience Scenarios & Fail-Over**

* **PCS/Attestation outage**: switch producer policy flag to *REEXEC*; DAO may raise base-gas rebate by \+30% for fallback epoch to compensate  
* **STARK circuit bug**: emergency vote activates 2-of-3 rule (block accepted only if **both** TEE and REEXEC succeed until patched)  
* **State bloat**: protocol-level state-expiry for untouched storage slots \> 18 months; proofs remain valid via archived snapshots  
* **Network partition**: automatic pause flag triggered when \>33% of validators go offline; resume requires manual governance override

### **6.9 External Assurance**

| Provider | Scope | Schedule |
| :---- | :---- | :---- |
| Trail of Bits | RISC‑V VM, host syscalls | Q4‑2025 |
| Zellic | STARK verifier & ABI | Q1‑2026 |
| NCC Group | P2P and consensus | Rolling retainer |
| Immunefi | Public bounty ($1 M cap) | Live at main‑net |

All critical audit findings must be patched & retested before moving inflation buffer \>2 %.

### **6.10 Compliance Pipeline**

* SOC 2 Type II audit: controls mapped to node ops checklist.  
* HIPAA BA Agreement templates for healthcare pilots.  
* GDPR data‑subject request endpoint via `/privacy/erase` tx type.

## **7 Operations, Deployment, and Dev Experience**

### **7.0 Deployment Topology**

| Tier | Components | HA Pattern |
| :---- | :---- | :---- |
| **Edge** | JSON‑RPC & gRPC gateways (Nginx), WebSocket fan‑out | Anycast \+ 3 regional POPs |
| **Core** | Full nodes \+ validators (CometBFT), DAS shard nodes | 3‑AZ round‑robin, state‑sync over LAN |
| **Archive** | S3‑compatible object store for pruned blocks & blobs | Geo‑replication, IA tier |
| **Telemetry** | Prometheus, Loki, Grafana Cloud | HA pair per region |

### **7.1 Reference Deployment Scripts**

* **Terraform modules**: AWS, GCP, Hetzner bare‑metal.  
* **Ansible roles**: install Go 1.22, build node, set systemd unit.  
* **Helm chart**: optional K8s deployment (validators discouraged in K8s by default — best for RPC layer).

### **7.2 Node Operator Checklist**

1. Hardware: 8‑core x86\_64, 64 GB RAM, 2 TB NVMe, optional GPU.  
2. Open ports: 7000 P2P, 9100 Prometheus, 8545/8443 RPC (optional).  
3. Configure `priv_validator_key.json`, `node_key.json`, `genesis.json`.  
4. Enable `systemctl enable supernetd` \+ log rotation.  
5. Join peer list via bootstrap DNS seeds.

### **7.3 Upgrade Procedure**

| Step | Command | Expected Time |
| :---- | :---- | :---- |
| Announce | `supernetd status` shows `UpgradeProposal` X | – |
| Pre‑download | `supernetd auto‑upgrade pull` | \< 2 min |
| Verify hash | SHA‑256 matches proposal CID | instant |
| Activate | Node hot‑loads at `upgradeHeight` | 1 block |

Rollback: `supernetd rollback --height H‑1` (state‑snap auto‑saved).

### **7.4 Observability Dashboards**

* **Grafana board 101**: block‑time, tx/s, mem‑pool size.  
* **Board 202**: proof mix pie (reExec vs TEE vs ZK), blob queue depth.  
* **Alert rules**: block‑time \> 5 s (critical), peer count \< 10 (warning), proof\_fail\_rate \> 3/h (critical).

### **7.5 Dev Tooling**

| Tool | Install | Feature Highlights |
| :---- | :---- | :---- |
| `sup-cli` | `cargo install sup-cli` | Tx signing, local node, WASM build |
| VS Code ext | Marketplace `SuperNet Tools` | ABI hints, gas profiler, live logs |
| Mock‑prover | `docker run super/mock` | 1 s stub for CI pipelines |

### **7.6 Continuous Integration Reference**

name: CI

on: \[push\]

jobs:

build-test:

runs-on: ubuntu-latest

steps:

  \\- uses: actions/checkout@v3

  \\- name: Install tool‑chain

    run: |

      rustup default stable

      cargo install sup-cli

  \\- name: Unit tests

    run: cargo test \\--all

  \\- name: Mock‑prove contracts

    run: sup-cli prove \\--mock contracts/\\\*.wasm

### **7.7 Disaster Recovery**

* **Cold backup**: nightly `supernetd export` → encrypted R2 bucket.  
* **Rapid catch‑up**: state‑sync snapshot every 1 000 blocks; new node joins in \< 15 min.  
* **Key recovery**: validator key split with Shamir 3‑of‑5; shards held by exec, ops, independent trustee.

### **7.8 Support & Community Channels**

| Channel | Purpose | URL |
| :---- | :---- | :---- |
| Discord \#node‑ops | Validator Q\&A, alerts proxy | [https://discord.gg/supernet](https://discord.gg/supernet) |
| GitHub Issues | Bug reports, RFC discussion | github.com/supernet‑org/core |
| Status Page | Live uptime SLA | status.supernet.ai |

