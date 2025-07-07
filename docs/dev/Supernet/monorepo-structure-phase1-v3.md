# SuperNet Monorepo Layout — Phase-1 (v3)

This document codifies the **single-repository** structure that underpins all Phase-1 work.  All code, docs, CI pipelines and infrastructure live in one Git history to maximise atomic changes, simplify dependency management and enable fully autonomous implementation across Tracks T-1, T-2 and T-3.

> *Reminder — no mocks, fallbacks or placeholders are allowed. Every path below must contain production-ready code or automation scripts.*

```
/                           # Repo root (protected branch `main`)
├── README.md               # High-level project overview & quick-start
├── LICENSE                 # Apache-2.0
├── .gitignore
├── .editorconfig
├── .pre-commit-config.yaml # Lint & formatting hooks
├── .github/
│   ├── workflows/          # GitHub Actions
│   │   ├── ci-core.yml     # Build + test Core / Go code (T-1)
│   │   ├── ci-tooling.yml  # Lint + test Tooling / TS (T-2)
│   │   ├── ci-ops.yml      # Docker build, Terraform fmt, etc (T-3)
│   │   └── deploy-localnet.yml # Continuous deployment to self-hosted runner
│   └── ISSUE_TEMPLATE/     # Bug / feature templates
│
├── docs/                   # Source-of-truth markdown & diagrams
│   ├── dev/                # Internal engineering docs
│   │   ├── Supernet/       # PRDs, tasklists, design notes (v3)
│   │   │   ├── supernet-prd-phase1-v3.md
│   │   │   ├── phase1-v3-parallelization.md
│   │   │   ├── trackT1-phase1-tasks.md
│   │   │   ├── trackT2-phase1-tasks.md
│   │   │   ├── trackT3-phase1-tasks.md
│   │   │   └── monorepo-structure-phase1-v3.md  ← (this file)
│   │   └── specs/          # Protocol & interface specs (e.g. I-VM proto)
│   │       └── kv_precompile.md
│   └── public/             # Artefacts intended for external audiences
│       └── whitepaper.pdf
│
├── core/                   # Track T-1: Avalanche fork & precompile code
│   ├── avalanchego/        # Git subtree ↰ upstream ava-labs/avalanchego
│   ├── subnet-evm/         # Git subtree ↰ upstream ava-labs/subnet-evm
│   ├── precompiles/
│   │   └── kvstore/        # Stateful KV precompile implementation
│   ├── scripts/
│   │   ├── build_local.sh  # Build avalanchego & plugins
│   │   └── genesis_kv.py   # Genesis generator with KV address
│   ├── bench/              # Go & k6 throughput/latency benchmarks
│   └── tests/              # Go unit + integration tests
│
├── tooling/                # Track T-2: Developer tooling mono-workspace
│   ├── package.json        # Root pnpm workspace
│   ├── faucet/             # Express/TypeScript faucet service
│   │   ├── src/
│   │   ├── Dockerfile
│   │   └── tests/
│   ├── explorer/           # Blockscout deployment manifests & overrides
│   │   └── docker-compose.yml
│   ├── scripts/
│   │   └── start_demo.sh   # Spin up LocalNet + tooling stack
│   └── docs/               # Developer-facing guides (REST, GraphQL)
│
├── ops/                    # Track T-3: DevOps, CI/CD, infrastructure-as-code
│   ├── grafana/
│   │   ├── provisioning/
│   │   │   ├── datasources.yml
│   │   │   └── dashboards/
│   │   │       └── kv_dashboard.json
│   ├── prometheus/
│   │   └── prometheus.yml
│   ├── terraform/
│   │   └── aws/
│   │       ├── localnet.tf # EC2 + NLB for Fuji stretch deploy
│   │       └── variables.tf
│   ├── compose/
│   │   ├── localnet.yaml   # 5-validator network + metrics sidecars
│   │   └── tooling.yaml    # Faucet, Blockscout, Grafana, Hasura
│   └── chaos/
│       └── chaosmesh.yaml  # Latency & kill-pod experiments
│
├── infra/                  # Optional platform-level scripts (K8s, ArgoCD)
│   └── k8s/
│       └── manifests/
│
└── build/                  # Git-ignored; artefacts & release bundles
    ├── avalanchego/
    ├── kvstore.abi.json
    └── docker-images.txt
```

### Rationale for Monorepo

| Reason | Impact |
|--------|--------|
| **Atomic Cross-Track Changes** | Precompile ABI bumps, tooling updates & CI dashboards land in one PR, avoiding version-skew. |
| **Simplified Dependency Graph** | Single `go.work`, `pnpm-workspace.yaml` and coordinated Docker tags remove bespoke version pinning. |
| **Streamlined CI/CD** | Shared GitHub Actions cache, matrix builds and deploy-to-runner pipeline reduce duplication. |
| **Small, Co-located Team (≤ 6 engineers)** | Coordination overhead of multiple repos outweighs any perceived isolation benefit. |
| **Easier Automated Reasoning for AI Agents** | LLM or rule-based automation can traverse a single tree without cross-repo authentication. |

### When to Split in Future

* After Phase-1 GA, if precompile work diverges heavily or separate security boundaries are required, consider promoting `core/` into its own repo while keeping `tooling/` and `ops/` together.
* SDKs aimed at external developers (Phase-2) may live in language-specific repos (e.g. `supernet-sdk-ts`) to align with ecosystem expectations.

Until those milestones, **the monorepo remains the authoritative codebase.**
