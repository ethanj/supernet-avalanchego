They overlap on the core goal—​standing up a working SuperNet subnet with a custom stateful pre-compile—​but the two documents promise **different peripheral deliverables** and emphasise different success criteria.

────────────────────────────
Shared / Equivalent Items
• Forked `avalanchego` + `subnet-evm` builds and launches a LocalNet
• Simple stateful pre-compile implemented and callable
• Automated scripts / genesis generator to spin up the network
• Internal end-to-end demo showing the pre-compile in action

────────────────────────────
Unique to “Phase 1 (Foundation)” doc
• Public-facing **Faucet** and **Block Explorer**
• One-click **local stack script** (nodes + explorer + faucet)
• Stretch goal: **Fuji Testnet deployment** with demo video & GitHub tag
• Detailed sprint boards and Trello/Jira setup instructions

────────────────────────────
Unique to PRD (Track A/E α milestones)
• **250 TPS benchmark** for LocalNet validators
• **Grafana / Prometheus dashboard** and CI smoke-test pipeline
• **I-VM spec v0.9 freeze** to unblock downstream tracks
• Explicit link to cross-track programme goals, risk register, acceptance criteria

────────────────────────────
Bottom line
The two lists are **not fully equivalent**.
Phase 1 (Foundation) is tooling-heavy and public-demo oriented, whereas the PRD’s α milestones add performance, observability, and interface-spec deliverables that the Phase 1 document does not mention, while omitting the faucet/explorer items that Phase 1 treats as mandatory.



#-----------------


Why the I-VM v0.9 “freeze” is critical for Phase-1

1. Single, authoritative contract for cross-track boundaries
   • I-VM’s `.proto` files define how every component (precompile, wallet, faucet, explorer, SDK, monitoring pipeline) serialises Context Passports and KV operations.
   • If those message definitions change mid-phase, *every* downstream artifact has to be re-generated, re-compiled, and re-deployed— stalling the parallel work we deliberately created.

2. Unblocks code-gen and static typing in Track T-2
   • Tooling needs stable stubs for TypeScript (faucet, Hasura GraphQL), Go (Load-test harness) and Rust (future CLI).
   • Freezing v0.9 lets T-2 wire in generated models once, instead of chasing hash updates.

3. Locks metrics & observability schemas for Track T-3
   • Prometheus exporters and Grafana dashboards reference specific fields (e.g. `kv_put.gas_used`, `passport.metadata_version`).
   • A post-freeze field rename would silently break those dashboards or alarms.

4. Ensures deterministic CI and release signing
   • Every CI job hashes the `ivm/v0.9` directory; reproducible builds depend on that hash never changing.
   • The signed artifact (`ivm-v0.9.zip` + `.sha256`) gives downstream teams a verifiable, immutable reference.

5. Allows external integrators to start early
   • Hackathon teams, auditors, and SDK consumers can integrate against v0.9 without fearing breakage before GA.
   • Bugs discovered after the freeze are logged for v1.0— the Phase-1 GA tag—rather than patched ad-hoc.

6. Keeps sprint cadence intact
   • T-1 finishes precompile in Sprint 2.
   • T-2 begins explorer index & faucet work in Sprint 3 using the frozen spec.
   • Any churn after Sprint 2 would ripple through the remaining two sprints and jeopardise the eight-week timeline.

In short: freezing I-VM v0.9 is the “contract” that lets three autonomous tracks move in parallel while guaranteeing that the artefacts they produce can interoperate on day one.
