# SuperNet · Phase-1 Parallelisation Strategy (v3)

*Created 7 July 2025 — complements `supernet-prd-phase1-v3.md`*

---

## Summary
The original five-track matrix (A–E) is heavier than necessary for the eight-week alpha. Most deliverables share a single repo and RPC surface, so the coordination overhead of five backlogs outweighs the benefit. A **three-track structure** maximises autonomy while keeping interfaces to a minimum.

---

## Recommended Track Split

| Track | Scope & Rationale | Sprint Hand-offs |
|-------|------------------|------------------|
| **T-1 Core Chain ✚ Precompile** | Fork `avalanchego` / `subnet-evm`; implement the KV stateful precompile; run 5-validator LocalNet and ≥ 250 TPS bench. All state-machine work stays in one place, avoiding cross-repo vendoring. | • S2: publish precompile branch & ABI<br>• S3: push load-test metrics to Prometheus |
| **T-2 Dev Tooling** | Faucet, Block Explorer, one-click Docker/scripts, demo video. Purely external, consumes JSON-RPC only, so never blocks Core. | • S2: needs RPC endpoint & genesis file<br>• S3: publishes `docker-compose.yml` for CI |
| **T-3 DevOps ✚ Spec** | GitHub Actions CI, Prometheus + Grafana, I-VM `proto` v0.9, release tagging, Fuji deploy (stretch). Couples ops hygiene with interface freeze so spec changes land via the same pipeline. | • S1: CI scaffold that runs Core unit tests<br>• S2: drop `proto/ivm/v0.9` into repo<br>• S4: sign off `v1.0.0-phase1` tag |

```mermaid
flowchart LR
    subgraph LocalNet
        A[T-1 Core/Precompile]
    end
    A -- JSON-RPC --> B[T-2 Tooling]
    B -- Docker/CI --> C[T-3 DevOps/Spec]
    C -- CI triggers --> A
```

---

## Why Three Tracks?
1. **Single Critical Path** — Only T-1 can block alpha; T-2 and T-3 develop on mocks until T-1 exposes an RPC endpoint.
2. **Minimal Interfaces** — JSON-RPC & the I-VM proto are the only formal contracts.
3. **Efficient People Allocation** — A six-engineer squad splits naturally (2-2-2) without context-switch overhead.
4. **Clear Sprint Reviews** — Each track demos one artifact per sprint; PM can gate quickly against `supernet-prd-phase1-v3` success criteria.
5. **Future-Proof** — If Phase-2 introduces heavier precompile work, T-1 can be fissioned back into "L1 Core" and "Precompiles & PoX".

---

## Implementation Guidelines
* **Monorepo Layout**
  * `/core` — T-1 source, tests, bench
  * `/tooling` — Faucet, Explorer, scripts
  * `/ops` — CI, Prometheus, Grafana, proto specs
* **Branch Protection** — `main` protected; `t1-core`, `t2-tooling`, `t3-ops` feature branches.
* **Meetings** — Daily track-local stand-up; 30-min cross-track sync each Friday.
* **Definition of Done** — All PRs must pass CI (unit, smoke, bench) before merge.

---

## When to Collapse Further?
If staffing ≤ 3 engineers, merge into two streams:
1. *Core ✚ Precompile ✚ Spec*
2. *Tooling ✚ CI ✚ Observability*

Expect slower feedback on ops issues but reduced coordination cost.

---

*End of document*
