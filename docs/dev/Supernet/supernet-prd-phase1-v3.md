# SuperNet – Phase 1 Unified PRD (v3)

*Revision v0.3 • 7 July 2025*

---

## 0 · Purpose
This document replaces the Phase-1 sections scattered across the legacy **Project SuperNet – Phase 1 (Foundation)** plan and the umbrella **SuperNet PRD**. It defines —​ in one place —​ the complete, testable scope for Phase 1 (*α Milestone*) of SuperNet.

---

## 1 · Objective (Eight-Week Alpha)
Stand-up a fully functioning *LocalNet* Avalanche-based SuperNet that:
1. Runs a forked `avalanchego` + custom `subnet-evm` with a **stateful precompile**.
2. Sustains ≥ 250 TPS and exposes **Grafana/Prometheus** metrics.
3. Ships developer tooling (**Faucet**, **Block Explorer**, one-click deploy scripts).
4. Freezes **I-VM spec v0.9** to unblock downstream tracks.
5. Demonstrates an end-to-end flow on-chain and publishes a public repo tag **v1.0.0-phase1**.

---

## 2 · Success Criteria
| ID | Requirement | Test Method |
| :- | :- | :- |
| **A1** | LocalNet launches via single script in < 5 min | CI smoke test |
| **A2** | Stateful precompile `Set/​Get` stores & retrieves values across blocks | Integration test |
| **A3** | Bench ≥ 250 TPS with five validators | Load-test job |
| **A4** | Explorer shows precompile tx within one block | Manual UI demo |
| **A5** | Grafana dashboard exposes P95 latency + TPS | Dashboard check |
| **A6** | I-VM v0.9 protobuf published & referenced by code | Doc review |

---

## 3 · Key Deliverables
1. **SuperNet Node (v0.1.0-alpha)** — Forked `avalanchego` / `subnet-evm` with KV precompile.
2. **One-Click Local Stack** — Docker / shell scripts to spin up validators, Faucet, Explorer.
3. **Faucet α** — Backend API, simple React UI, cooldown logic.
4. **Explorer α** — Displays blocks, tx, and precompile calls.
5. **CI Pipeline** — Build, unit tests, LocalNet smoke run, 250 TPS bench, metrics export.
6. **Observability Pack** — Prometheus scrape config + Grafana dashboard JSON.
7. **I-VM Spec v0.9** — gRPC + Protobuf in `/proto/ivm/v0.9/*.proto`.
8. **Public Demo Video** — Faucet → Wallet → Precompile → Explorer flow.

---

## 4 · Sprint Schedule (4×2 weeks)
| Sprint | Theme | Major Outcomes |
| :-: | :- | :- |
| **1** | *Foundation & Design* | Private repo, clean build, LocalNet script, precompile design doc, I-VM draft |
| **2** | *Core Impl & Tooling* | KV precompile implemented + unit tests, Faucet backend, Explorer skeleton |
| **3** | *Integration & Bench* | One-click stack, 250 TPS load test, Grafana dashboard, full E2E test |
| **4** | *Public Deploy & Showcase* | Fuji deployment (stretch), public Faucet/Explorer URLs, repo tag v1.0.0-phase1, demo video |

---

## 5 · Consolidated Task Matrix
| Work-stream | Combined Task Set | Owner |
| :- | :- | :- |
| **Node Software** | Fork, merge upstream, integrate precompile, validator scripts, load test harness | Track A |
| **Precompile** | Design → implement KV `Set/​Get`, gas meter, unit tests | Track B |
| **Tooling** | Faucet (API + UI), Explorer setup, one-click scripts, docs | Track D |
| **CI / Observability** | GitHub Actions pipeline, Prometheus config, Grafana dashboard | Track E |
| **Spec** | Finalise I-VM v0.9 proto, example client stub | Track A + B |
| **PM & Comms** | Jira board, weekly demos, final showcase video | Programme Office |

---

## 6 · Dependencies
* **AVAX Fuji faucet funds** for stretch public deploy.
* Access to AWS/GCP for public validators.
* Cross-team agreement on I-VM field names by Sprint 2 end.

---

## 7 · Risk Register
| Risk | Impact | Mitigation |
| :- | :- | :- |
| Precompile stability issues | Launch delay | Keep KV logic minimal, fuzz test early |
| TPS bench < 250 | PRD goal miss | Optimise DB pruning, tune Snowman++ params |
| Dev-UX friction | Slow adoptions | Provide Faucet & explorer in α, gather feedback |

---

## 8 · Glossary
* **I-VM** — Internal VM gRPC API for registering precompiles.
* **LocalNet** — One-binary developer network.
* **KV Precompile** — Minimal stateful key-value store used only for Phase-1 validation.

---

*End of Phase-1 Unified PRD (v3)*
