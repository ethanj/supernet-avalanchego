# SuperNet Programme Gantt — Parallel Tracks & Dependencies

```mermaid
gantt
    title "SuperNet Programme Gantt — Parallel Tracks & Dependencies"
    dateFormat  "YYYY-MM-DD"
    axisFormat  "%b %Y"

    section "Shared Dependency"
    "I-VM spec v0.9 freeze" :ivm, "2025-08-01", 30d

    section "Track A – L1 Core & Consensus"
    "A-α LocalNet"        :a_alpha, "2025-09-01", 45d
    "A-β Public testnet" :a_beta,  after a_alpha, 45d
    "A-GA Mainnet GA"    :a_ga,    after a_beta, 60d

    section "Track B – Precompiles & PoX Kernel"
    "B-α k-NN Precompile"     :b_alpha, after ivm, 45d
    "B-β Bulk Lane + Bench"   :b_beta,  after b_alpha, 45d
    "B-GA ANN + zk-Access"    :b_ga,    after b_beta, 60d

    section "Track C – Passports & Contracts"
    "C-α Contracts Audit-ready" :c_alpha, after ivm, 45d
    "C-β PoX Read Path"         :c_beta,  after c_alpha, 45d
    "C-GA Governance v1"        :c_ga,    after c_beta, 60d

    section "Track D – SDKs & Developer Experience"
    "D-α TS SDK + Sample dApp"  :d_alpha, "2025-11-01", 45d
    "D-β Rust + Python Parity"  :d_beta,  after d_alpha, 45d
    "D-GA LocalNet Toolkit"       :d_ga,    after d_beta, 60d

    section "Track E – DevOps & Observability"
    "E-α CI + Grafana"          :e_alpha, "2025-09-01", 30d
    "E-β Chaos + Upgrade Drill" :e_beta,  after e_alpha, 45d
    "E-GA 24×7 Ops & Stake Dash" :e_ga,    after e_beta, 60d
```
