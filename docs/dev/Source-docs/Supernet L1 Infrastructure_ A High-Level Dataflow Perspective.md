## **Supernet L1 Infrastructure: A High-Level Dataflow Perspective**

This document provides a high-level overview of the Supernet L1 infrastructure, specifically tailored for engineers with a background in Web2 or AI who may have limited exposure to blockchain and decentralization concepts. We'll walk through the lifecycle of a transaction to illustrate how state is modified on the network, emphasizing the "why" behind the decentralized design.

---

### **The Core Idea: A Decentralized State Machine**

At its heart, a blockchain is a **decentralized state machine**. Imagine a single, universally agreed-upon database that isn't owned or controlled by any single entity. Every participant in the network holds a copy of this database. To change anything in this database (i.e., to "transition the state"), you need the consensus of the network participants. This is fundamentally different from a traditional Web2 application where a central server or cluster of servers managed by one company dictates the state.

**Why is this important?** Decentralization offers several key advantages:

* **Censorship Resistance**: No single entity can unilaterally block or reverse a transaction. This is crucial for applications where neutrality and open access are paramount.  
* **Fault Tolerance**: The network continues to operate even if a significant number of participants go offline or become malicious. There is no single point of failure.  
* **Transparency and Auditability**: All transactions are recorded on a public ledger, making it easy to verify the history of state changes.

Our Supernet L1 leverages the Avalanche framework to create a custom, high-performance blockchain tailored to our specific application needs.

---

### **The Lifecycle of a Transaction: From Intent to Finality**

Let's follow the journey of a single state change on our Supernet L1, from the moment a user interacts with a web application to the point where that change is permanently recorded on the blockchain.

#### **1\. Initiating a State Change in the Application**

From a user's perspective, interacting with a decentralized application (dApp) can feel similar to using a standard web app. However, the backend logic is fundamentally different.

* **Forging the Transaction**: When a web application needs to modify the network's state (e.g., updating a user's profile, transferring a digital asset), it doesn't send a simple API request to a central server. Instead, it forges a **transaction**. This transaction is a structured piece of data that describes the intended state change. To do this, the application needs two key pieces of information:  
  * **Smart Contract Address**: This is the unique identifier of the "program" on the blockchain that the application wants to interact with. Think of it as the specific API endpoint in a Web2 context.  
  * **Application Blockchain Interface (ABI)**: The ABI is a JSON file that describes the functions and data structures of a smart contract. It's analogous to an OpenAPI or Swagger specification, defining how to call the contract's functions and what parameters they require. The application uses the ABI to format the transaction's data payload correctly.

#### **2\. Signing the Transaction: The User's Consent**

Once the transaction is forged, it needs to be **signed**. This is a critical step that provides two things:

* **Authentication**: The signature proves that the owner of a specific account has authorized this transaction.  
* **Integrity**: The signature ensures that the transaction data has not been tampered with after it was signed.

This is where a **wallet** comes into play. A wallet (like MetaMask, a hardware ledger, etc.) securely stores the user's private key. The private key is a secret piece of cryptographic information that is used to create the digital signature. The user is prompted by their wallet to approve and sign the transaction. This act of signing is the decentralized equivalent of a user entering their password or using two-factor authentication in a Web2 system.

#### **3\. Broadcasting the Transaction to the Network**

After being signed, the transaction is broadcasted to the network of **validators**. Validators are the nodes responsible for maintaining the blockchain. Think of them as the decentralized equivalent of servers in a Web2 architecture. Any validator that receives the transaction will temporarily store it in its **mempool**, a waiting area for transactions that have not yet been included in a block.

#### **4\. The Block Proposal and Snowman++ Consensus**

This is where the magic of Avalanche's consensus mechanism comes into play.

* **The Proposer**: One validator is chosen to be the **block proposer**. This validator selects a set of transactions from its mempool and bundles them into a new **block**.  
* **Snowman++**: Our Supernet L1 utilizes the **Snowman++** consensus protocol. This is a highly efficient and scalable consensus mechanism. Here's a simplified explanation:  
  1. The block proposer sends its new block to a small, random sample of other validators.  
  2. Each of these validators checks the block for validity (we'll cover this in a moment). If it's valid, they adopt it and then query another small, random set of validators to see which block they prefer.  
  3. This process repeats in successive rounds. A "virtuous cycle" is created where a correct and valid block quickly gains acceptance across the network. Incorrect or malicious blocks are quickly rejected.  
  4. This repeated subsampling allows the network to reach consensus with a very high degree of probability in a very short amount of time (typically under 2 seconds on Avalanche).

**Why Snowman++?** Traditional consensus mechanisms often require all validators to communicate with each other, which becomes slow and inefficient as the network grows. Snowman++'s probabilistic approach allows for much faster finality and greater scalability.

#### **5\. Verification and State Transition**

When a validator receives a new block, it performs two crucial tasks:

1. **Verification**: The validator re-executes every transaction within the block. This is to independently verify that the block proposer has acted honestly and that all transactions are valid according to the rules of the network. If even one transaction is invalid, the entire block is rejected.  
2. **State Transition**: If the block is valid, the validator updates its local copy of the state database. This means the changes described in the transactions are now applied, and the validator has transitioned to the latest state of the network.

This process of independent verification by every validator is the cornerstone of a decentralized network's security. It ensures that no single entity can cheat the system.

---

### **The Role of the EVM, Precompiles, and subnet-evm**

Our Supernet L1 is an instance of subnet-evm, which means it's a custom blockchain that is compatible with the **Ethereum Virtual Machine (EVM)**.

* **The EVM**: The EVM is the runtime environment for smart contracts on Ethereum and EVM-compatible chains. It's a sandboxed virtual machine that executes the code of smart contracts. When a validator re-executes the transactions in a block, it is the EVM that is actually running the smart contract logic.  
* **Precompiled Contracts (Precompiles)**: Sometimes, we need to perform computationally intensive operations that would be very slow or expensive if executed directly in the EVM. **Precompiles** are native code implementations of complex cryptographic functions or other operations that are made available to the EVM at a specific address. When a smart contract calls a precompile address, the EVM bypasses its normal interpretation and instead executes the highly optimized native code. This allows us to extend the functionality of the EVM with custom, high-performance logic specific to our Supernet's needs. Precompiles can directly modify the blockchain's state, offering a powerful way to implement custom features.  
* **subnet-evm**: This is the specific Avalanche implementation of an EVM-compatible blockchain. It provides all the necessary components to run an EVM chain as a subnet, including the EVM itself, the logic for handling transactions and blocks, and the ability to interact with the Snowman++ consensus engine. By using subnet-evm, we get the benefits of EVM compatibility (a large developer community, mature tools, and a vast library of existing smart contracts) combined with the high performance and customizability of an Avalanche subnet.

By understanding this dataflow, you can see how a Supernet L1 provides a robust, decentralized, and high-performance platform for building next-generation applications. It combines the battle-tested security and transparency of blockchain technology with the speed and scalability required for real-world use cases.

Of course. Here is a detailed workflow explaining how a Proof-of-Context (PoX) query operates within the Supernet L1, focusing on the interaction with stateful precompiles, event emissions for data return, and the encryption/decryption cycle for privacy.

---

## **Proof-of-Context (PoX) Workflow via Stateful Precompiles**

This document details the dataflow for a "Proof-of-Context" (PoX) read operation, such as a k-Nearest Neighbor (k-NN) vector search. This process is designed to be both verifiable on-chain and private to the user initiating the query. It leverages stateful precompiles for performance and a clever use of EVM events to return encrypted results.

### **The Challenge: Fast, Private, On-Chain Vector Search**

A core feature of Supernet is the ability to query private, context-rich data, like vector embeddings, which are stored on-chain1. Performing a k-NN search on this data presents three challenges:

1. **Performance**: Vector searches are computationally expensive and would be slow and costly if implemented purely in Solidity within the EVM.  
2. **Verifiability**: The act of reading data must be a verifiable, state-altering transaction to trigger fee payments and other on-chain logic2.  
3. **Privacy**: The query results must be visible *only* to the user who paid for the query, not to the public on the transparent ledger.

The PoX workflow solves all three of these issues. Let's walk through the steps.

---

### **Step 1: Query Initiation via Smart Contract**

A user, through a dApp, decides to perform a k-NN search. The dApp initiates a transaction by calling a function on a specific smart contract. This smart contract acts as a public-facing interface for the underlying precompile.

* **Stateful Precompile Interface**: The Supernet L1 is equipped with stateful precompiles for vector and graph operations3. These are not part of the standard EVM but are native, highly-optimized Go functions built directly into the blockchain client. The smart contract has a function, let's call it  
* proveAndQueryKNN, that takes the user's query vector and their public key as arguments. Internally, this function is just a passthrough that calls the address of the stateful k-NN precompile.  
* **Why a Precompile?**: Executing a k-NN search in native Go code is orders of magnitude faster and cheaper than doing it in the EVM. The precompile has direct, privileged access to the blockchain's state, where the vector embeddings are stored4.

### **Step 2: Block Inclusion and State Transition**

Because the

proveAndQueryKNN function will ultimately trigger fee-splitting and debit the user's AccessCap5, it must alter the blockchain's state.

* **Stateful Operation**: Any operation that changes the state of the blockchain (like updating a balance, changing ownership of an NFT, or, in this case, debiting an access token and splitting fees) must be included in a transaction.  
* **Transaction Lifecycle**: The user signs this transaction with their wallet, and it's broadcast to the network. A validator includes it in a proposed block. As other validators receive this block, they re-execute the transaction to verify its validity. This re-execution involves calling the  
   k-NN precompile, which performs the search, debits the AccessCap, and triggers the fee split6.

### **Step 3: Returning the Result via Encrypted Event**

This is the most critical part of the workflow for ensuring privacy and efficiency. The precompile does **not** return the query result directly to the smart contract. Instead, it **emits an event**.

* **What are Events?**: Events are a logging mechanism built into the EVM. They are a cheap way to store data on the blockchain that is accessible to the outside world but not to other smart contracts. This makes them perfect for "signaling" that something has happened.  
* **Indexed vs. Non-Indexed Parameters**: Event parameters can be indexed or non-indexed.  
  1. **indexed parameters** are like database indexes. Their data is stored in a special, highly optimized data structure (a Bloom filter) that makes it easy to search for specific events based on the value of the indexed parameter (e.g., "find all transfers to my address"). You can have up to 3 indexed parameters per event. However, you cannot retrieve the original value of an indexed parameter; it's only used for searching.  
  2. **non-indexed parameters** are different. Their data is written directly into the block's transaction logs as a raw byte array. While you cannot search for events based on this data, you *can* retrieve the full, original data. This makes them ideal for storing larger, arbitrary data blobs.  
* **Why use a non-indexed event parameter?**:  
  1. **Cost**: It's significantly cheaper than trying to store a large array of vector results in the contract's storage.  
  2. **Accessibility**: Off-chain applications (like the user's dApp) can easily listen for these events and read the data from the transaction logs.  
  3. **Data Size**: It's the standard and most efficient way to get a large amount of data out of a transaction that doesn't need to be read by another smart contract.

The precompile, after finding the k-NN results, will emit an event like:

event QueryResult(address indexed caller, bytes result\_payload);

### **Step 4: On-the-Fly Encryption and Off-Chain Decryption**

Before the precompile emits the event, it performs one final crucial step: **encryption**. The result\_payload is not stored in plaintext.

* **How Asymmetric Encryption Works**: This process uses the caller's public and private keys.  
  1. A **public key** can be shared with anyone. It's used to encrypt data.  
  2. A **private key** is kept secret by the user. It's the only key that can decrypt data encrypted by its corresponding public key.  
* **The Encryption Workflow**:  
  1. The user's dApp passes their **public key** as an argument to the proveAndQueryKNN smart contract function.  
  2. The k-NN precompile receives this public key.  
  3. After retrieving the k-NN search results, the precompile uses this public key to encrypt the results (typically using a standard algorithm like ECIES \- Elliptic Curve Integrated Encryption Scheme).  
  4. The resulting encrypted byte array is what's placed into the non-indexed result\_payload parameter of the QueryResult event.  
* **The Decryption Workflow**:  
  1. The user's dApp is actively listening for QueryResult events where the indexed caller parameter matches the user's address.  
  2. When it sees a new event, it reads the encrypted result\_payload from the transaction logs.  
  3. The dApp then uses the user's **private key** (which is securely stored in their wallet and never shared) to decrypt the payload.  
  4. The decrypted data, containing the k-NN search results, is now available to the user and their application.

This entire process ensures that while the record of the transaction is public, the *results* of the transaction are completely private and only decipherable by the person who paid for it.

