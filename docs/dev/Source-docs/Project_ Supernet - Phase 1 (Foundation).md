### **Project: Supernet \- Phase 1 (Foundation)**

Objective: To deploy a custom EVM subnet on the Avalanche (Fuji) Testnet, featuring a functional stateful precompile. This phase focuses on creating the foundational infrastructure, tooling, and a proof-of-concept for custom, on-chain logic.

Total Duration: 8 Weeks (4 Sprints)

Key Deliverables:

1. **Supernet Node Software:** A version-controlled GitHub repository containing the forked and modified `avalanchego` and `subnet-evm` code.  
2. **Supernet Explorer:** A web-based block explorer capable of monitoring the custom subnet.  
3. **Supernet Faucet:** A service to distribute testnet tokens for the custom subnet.  
4. **Configuration Scripts:** Repeatable, automated scripts for environment setup and validator deployment.  
5. **Stateful Precompile Demonstration:** A live demo showing the invocation of and state change from a custom precompile on the Fuji testnet.

### **Sprint 1 (Weeks 1-2): Foundation & Precompile Design**

**Sprint Goal:** Establish the core development environment, fork the necessary Avalanche repositories, and finalize the design for the initial stateful precompile.

| Focus Area | Key Tasks | Deliverable(s) |
| :---- | :---- | :---- |
| **1\. Node Software & Repo** | • Create a private GitHub repository for `supernet-node`. • Fork `avalanchego` and `subnet-evm` into the organization. • Define the branching strategy (e.g., `main`, `develop`, `feature-branches`). • Successfully build the vanilla, unmodified `subnet-evm`. | Private GitHub repo with forked code and a clean build of `subnet-evm`. |
| **2\. Environment Scripts** | • Develop initial Docker or shell scripts to stand up a local Avalanche network. • Document system dependencies and setup procedures for developers. | `README.md` with setup instructions. Basic local network launch script. |
| **3\. Stateful Precompile** | • Research `subnet-evm` precompile architecture. • Design a simple but stateful precompile (e.g., a key-value store: `Set(key, value)`, `Get(key)`). This validates the state management mechanism. • Write a technical design document for the precompile, outlining its interface, address, and gas costs. | Precompile Design Document. |
| **4\. Project Management** | • Set up a project board (Jira, Trello, GitHub Projects). • Decompose all Phase 1 tasks into user stories/tickets. • Hold a project kickoff meeting with all stakeholders. | Populated project board. |

### **Sprint 2 (Weeks 3-4): Core Implementation & Initial Tooling**

**Sprint Goal:** Implement the first version of the stateful precompile and begin development of essential network tools (Faucet and Explorer).

| Focus Area | Key Tasks | Deliverable(s) |
| :---- | :---- | :---- |
| **1\. Node Software** | • Implement the `Set/Get` stateful precompile within the forked `subnet-evm`. • Write unit tests for the new precompile. • Integrate the custom `subnet-evm` build with the local network scripts. | A branch (`feature/stateful-precompile`) with the implemented precompile code that passes unit tests. |
| **2\. Supernet Faucet** | • Design the Faucet architecture (backend API, frontend UI). • Implement the backend logic: request validation, address queuing, and a cooldown mechanism. • Create a simple, functional frontend for users to request funds. | Functional Faucet backend API. Basic Faucet UI mockups/wireframes. |
| **3\. Supernet Explorer** | • Choose an explorer stack (e.g., Blockscout, custom build with Ethers.js). • Set up the explorer's base project structure. • Implement basic functionality: connect to a local node, display latest blocks and transactions. | A running instance of the explorer connected to a local devnet, showing block data. |
| **4\. Environment Scripts** | • Enhance scripts to automate the creation of the custom genesis file for the subnet. | Script to generate a genesis file for the subnet with the precompile enabled. |

### **Sprint 3 (Weeks 5-6): Integration & Local End-to-End Testing**

**Sprint Goal:** Deploy the complete system to a local test environment and conduct the first end-to-end tests, from Faucet to Precompile invocation.

| Focus Area | Key Tasks | Deliverable(s) |
| :---- | :---- | :---- |
| **1\. Node Software** | • Create the Subnet on a local network. • Test interactions with the precompile using scripts (e.g., Hardhat/Foundry). • Debug and refine the precompile implementation based on testing. | A stable, locally deployed subnet with the working precompile. |
| **2\. Supernet Faucet** | • Connect the Faucet frontend to the backend. • Test the full Faucet flow on the local subnet. • Finalize UI/UX and add error handling. | A fully functional Faucet operating on the local testnet. |
| **3\. Supernet Explorer** | • Add functionality to the explorer to parse and display transactions to the precompile address. • *Stretch Goal:* Create a custom tab on the explorer to read state from the `Get` precompile function.  • Refine UI for clarity and usability. | Explorer correctly displaying transactions interacting with the precompile. |
| **4\. Environment Scripts** | • Create comprehensive scripts to deploy the entire stack (nodes, faucet, explorer) locally with a single command. | "One-click" local deployment script. |
| **5\. Internal Demo** | • Conduct an internal demonstration of the full local loop: Use the Faucet, send a transaction to the precompile, and view it on the Explorer. | Successful internal demo video or live presentation. |

### **Sprint 4 (Weeks 7-8): Public Deployment & Final Showcase**

**Sprint Goal:** Deploy the Supernet to the Fuji Public Testnet, finalize all documentation, and prepare for the official Phase 1 demonstration.

| Focus Area | Key Tasks | Deliverable(s) |
| :---- | :---- | :---- |
| **1\. Fuji Deployment** | • Acquire Fuji `AVAX` for deployment. • Run validator nodes on public cloud infrastructure (AWS, GCP). • Execute scripts to create the Subnet and register validators on the Fuji Testnet. • Monitor network stability and performance. | The Supernet live and running on the Fuji Testnet. |
| **2\. Tool Deployment** | • Deploy the Faucet and Explorer to public URLs. • Configure them to point to the live Fuji Subnet. • Conduct public-facing stress tests. | Publicly accessible Faucet and Explorer. |
| **3\. Documentation & Repo** | • Clean up all code and add comprehensive comments. • Finalize the `README.md` in the `supernet-node` repo with detailed instructions for others to validate the network. • Tag an official `v1.0.0-phase1` release on GitHub. | A polished, well-documented public GitHub repository. |
| **4\. Final Demonstration** | • Prepare a presentation and script for the final showcase. • Record a high-quality video demonstrating all deliverables. • Showcase the end-to-end flow: Faucet \-\> Wallet \-\> Precompile Interaction \-\> Explorer Verification. | A successful public demonstration to all stakeholders. |

