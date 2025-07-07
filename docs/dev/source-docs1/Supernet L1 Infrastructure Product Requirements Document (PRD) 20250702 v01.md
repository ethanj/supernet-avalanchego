# **Supernet L1 Infrastructure**

## **Product Requirements Document (PRD)**

Revision: v02  
Date: 2 July 2025

### **0\. Vision & Scope**

**Vision:** To build a highly performant, secure, and scalable Layer-1 blockchain infrastructure that serves as the foundational execution environment for the Supernet ecosystem. This L1 will provide a decentralized, EVM-compatible state machine optimized for high-throughput, low-latency applications.

**Scope:** This document defines the technical requirements for the Supernet L1 blockchain infrastructure. The scope is strictly limited to the core components of the network, including the consensus mechanism, virtual machine, validator management, and network security. It explicitly **excludes** application-layer standards (e.g., specific EIPs/ERCs), dApp-specific logic, and any product built on top of the L1.

It should be noted that the L1 requirements should be compatible with the overall PRD, technical alignment and the narrative:  
[SuperNet PRD 20250701 V01](https://docs.google.com/document/d/1hgP64GhLEyfYNv2EkyzHV0yk22EQtb0ahXpMD9cWmFU/edit?usp=sharing)

[Supernet - Technical Alignment Document 20250626](https://docs.google.com/document/d/1m038ueY2HnrDiPhCPaLFMkGCzF2t-Y8Ua867BENMmUs/edit?usp=sharing)

[Supernet Context — Narrative Document v07 20250626](https://docs.google.com/document/d/1y8NG30kfW4zQ1U_lN73VY7OJ_PNLVfCPj1zvE6d4_QI/edit?usp=sharing)

### **1\. Product Goals**

| ID | Goal | Why it matters |
| :---- | :---- | :---- |
| G1 | **Sub-Second Transaction Finality** | Mission-critical applications, especially conversational AI, require near-instant confirmation of state changes to provide a seamless user experience. |
| G2 | **Robust Validator Ecosystem** | A decentralized and resilient network of validators is essential for security, censorship resistance, and high availability. |
| G3 | **Seamless Fork-less Upgrades** | The ability to upgrade the core VM and network rules without disruptive hard forks is crucial for long-term evolution and stability. |
| G4 | **Full EVM Compatibility** | Leverages the mature Ethereum developer ecosystem, tooling, and talent pool, accelerating development and adoption. |
| G5 | **High-Performance Precompiles** | Provides a secure and efficient way to execute complex, computationally intensive operations beyond the standard EVM capabilities. |
| G6 | **Ironclad Network Security** | Protects the network from consensus-level attacks, ensuring the integrity of the ledger and the safety of assets. |

### **2\. Out-of-Scope (for this document)**

* Application-layer token standards (e.g., ERC-20, ERC-721, ERC-1155).  
* Stateful precompiles related to specific business logic.  
* Cross-chain bridging solutions beyond the native Avalanche Warp Messaging (AWM).  
* The economics or distribution of the native gas token.  
* Development of any user-facing applications, SDKs, or wallets.

### **3\. Functional Requirements (Infrastructure)**

| ID | Requirement | Narrative | Release |
| :---- | :---- | :---- | :---- |
| **FR-I-1** | **Consensus Engine: Snowman++** | The network MUST use the Snowman++ consensus protocol to validate transactions and agree on the canonical chain. This ensures fast, probabilistic finality and high throughput. | v1 |
| **FR-I-2** | **Virtual Machine: subnet-evm** | The L1 MUST be implemented as an instance of Avalanche's subnet-evm. This provides the execution environment for smart contracts and ensures full EVM compatibility. | v1 |
| **FR-I-3** | **Validator Lifecycle Management** | The network MUST provide a mechanism for nodes to stake tokens and join the active validator set. It must also support unstaking and validator exit procedures, all managed on the Avalanche P-Chain. | v1 |
| **FR-I-4** | **Precompile Interface** | The VM MUST expose a secure interface for registering and calling precompiled contracts. This allows for native-code extensions to the EVM for performance-critical tasks. | v1 |
| **FR-I-5** | **Fork-less VM Upgrades** | The network MUST support fork-less upgrades orchestrated via the P-Chain. This allows for deploying new VM versions without coordinating a network-wide hard fork. | v1.1 |
| **FR-I-6** | **Network Parameterization** | Core network parameters (e.g., gas fee minimums, block gas limits, staking weights) MUST be configurable at genesis and updatable via the governance/upgrade mechanism. | v1 |
| **FR-I-7** | **Transaction Mempool** | Each validator node MUST maintain a mempool to store pending transactions before they are included in a block, with logic to manage capacity and prevent spam. | v1 |

### **4\. Assumptions & External Dependencies**

| Dependency | Owner | Risk | Mitigation |
| :---- | :---- | :---- | :---- |
| **AvalancheGo Client** | Ava Labs | Bugs in the underlying client; schedule slips. | Maintain a forked version for critical patches; align roadmap with Ava Labs. |
| **Avalanche P-Chain** | Ava Labs | Outages or changes to the P-Chain API. | Run dedicated P-Chain nodes for monitoring; participate in governance. |
| **Core Hardware Availability** | Various | Supply chain issues for high-performance nodes. | Define flexible hardware recommendations; test on multiple cloud providers. |

### **5\. Non-Functional Requirements (Infrastructure)**

| Category | Requirement | Why |
| :---- | :---- | :---- |
| **Performance** | **Block Finality:** \< 1 second (P99). \<br\> **Throughput:** Target 250 TPS for standard transfers. | Ensures a fluid user experience and supports high-frequency applications. |
| **Scalability** | Support for up to 2,000 active validators without significant latency degradation. | Guarantees decentralization and resilience as the network grows. |
| **Reliability** | **Validator Uptime:** ≥ 99.5% required. \<br\> **Network Uptime:** ≥ 99.9%. | High availability is non-negotiable for a foundational financial and computational layer. |
| **Security** | **Slashing:** Automatic slashing of stake for validators that are provably malicious (e.g., double-signing). \<br\> **Attack Resistance:** Resilient to \>33% Byzantine actors under the Snowman++ model. | Protects the integrity of the ledger and disincentivizes attacks. |
| **Upgradeability** | **VM Swap:** A fork-less upgrade must be completed with \>95% of validator stake migrating within 1 hour of the upgrade deadline. | Ensures smooth, non-disruptive evolution of the core protocol. |
| **Instrumentation** | All nodes MUST expose core metrics (block height, latency, mempool size, peer count) via an OpenTelemetry-compatible endpoint. | Enables robust monitoring, alerting, and performance analysis of the network. |

### **8\. Security & Threat Model (Infrastructure)**

| STRIDE Category | Threat | Mitigation |
| :---- | :---- | :---- |
| **Spoofing** | A node spoofs the identity (NodeID) of a legitimate validator. | NodeIDs are derived from cryptographic key pairs. All P2P communication is authenticated using these keys. |
| **Tampering** | A malicious block proposer includes invalid transactions or censors valid ones. | All validators in the consensus process independently re-execute all transactions in a proposed block. Invalid blocks are rejected and will not achieve consensus. |
| **Repudiation** | A validator denies having received or voted for a block. | The Snowman++ protocol relies on a quorum of validators. The cryptographic signatures on messages provide non-repudiable proof of participation. |
| **Information Disclosure** | An attacker analyzes the P2P network to link transactions to validator IPs. | Future releases may explore Dandelion++ or similar transaction propagation mechanisms to obfuscate the origin IP. For v1, this is an accepted risk. |
| **Denial of Service (DoS)** | An attacker floods a validator's mempool or the network with spam transactions. | Gas pricing, minimum fee requirements, and local mempool limits (e.g., by size and account nonce) are implemented to make spam attacks economically infeasible. |
| **Elevation of Privilege** | An attacker compromises enough validators to gain \>33% of the network stake. | High stake requirements for validators make this attack prohibitively expensive. Network monitoring will alert on stake centralization. The P-Chain manages the validator set. |

