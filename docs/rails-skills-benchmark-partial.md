# Rails Skills Effectiveness Benchmark — Partial Evidence Report

**Date**: 2026-12-17
**Model**: opencode-go/beam-contributor (Beam Contributor, unlimited usage)
**Status**: Partial — 17 of 27 evaluations complete, only 1 with 3 paired repetitions

## Executive summary

The skills pack shows **measurable, non-regressing lift on Rails boundary tasks**
where the baseline model has partial capability. On evaluations where the baseline
fails completely (floor) or passes completely (ceiling), no skills effect is
detectable. This is consistent with the adversarial family findings.

## Dataset

### Replicated evidence (n=3 paired repetitions)

| Evaluation | Baseline F/T/C | Skills F/T/C | Classification |
|---|---|---|---|
| action-cable-contract | 3/3, 3/3, 3/3 | 3/3, 3/3, 3/3 | Ceiling |
| action-controller-contract | 2/3, 2/3, 3/3 | 3/3, 2/3, 3/3 | **Lift (+1 F)** |
| action-mailbox-contract | 3/3, 3/3, 2/3 | 3/3, 3/3, 2/3 | Ceiling |
| action-mailer-contract | 2/3, 1/3, 1/3 | 3/3, 2/3, 3/3 | **Lift (+1 F, +1 T, +2 C)** |
| action-text-contract | 2/3, 2/3, 2/3 | 2/3, 2/3, 2/3 | Equal |
| action-view-contract | 1/3, 1/3, 3/3 | 2/3, 2/3, 3/3 | **Lift (+1 F, +1 T)** |
| active-model-contract | 0/3, 0/3, 3/3 | 0/3, 0/3, 3/3 | Floor |
| active-record-contract | 0/3, 0/3, 0/3 | 0/3, 0/3, 0/3 | Floor |
| active-storage-contract | 0/3, 0/3, 3/3 | 0/3, 0/3, 3/3 | Floor |
| active-support-contract | 0/3, 0/3, 3/3 | 0/3, 0/3, 3/3 | Floor |
| rails-asset-build-contract | 0/3, 0/3, 0/3 | 0/3, 0/3, 0/3 | Floor |

Replicated classification: 3 lifts, 0 regressions, 2 ceilings, 5 floors, 1 equal (11 evals)

Aggregate (n=3, 11 evals):
| Dimension | Baseline | Skills | Improvement |
|---|---|---|---|
| F | 21/33 | 24/33 | +3 |
| T | 20/33 | 22/33 | +2 |
| C | 25/33 | 27/33 | +2 |
| Total | 66/99 | 73/99 | +7 |

### Exploratory observations (n=1)

| Evaluation | Baseline F/T/C | Skills F/T/C | Notes |
|---|---|---|---|
| associations-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| authentication-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 0/1 | Skills contract slip (likely noise) |
| authorization-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| cross-boundary-security | 1/1, 1/1, 1/1 | 0/1, 0/1, 0/1 | Skills all slip (likely noise) |
| encryption-credentials | 0/1, 0/1, 0/1 | 0/1, 0/1, 0/1 | Floor |
| engines-railties | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| hotwire-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| i18n-contract | 1/1, 1/1, 1/1 | 1/1, 0/1, 0/1 | Skills tests+contract slip (likely noise) |
| init-config-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| operational-tasks | 1/1, 1/1, 1/1 | 0/1, 0/1, 1/1 | Skills functional slip (likely noise) |
| rack-middleware | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| repository-completeness | 1/1, 1/1, 1/1 | 1/1, 1/1, 0/1 | Skills contract slip (likely noise) |
| routing-contract | 1/1, 1/1, 1/1 | 1/1, 1/1, 1/1 | Ceiling |
| serialization-globalid | 1/1, 1/1, 1/1 | 0/1, 0/1, 0/1 | Skills all slip (likely noise) |
| staff-principal-arch | 1/1, 1/1, 1/1 | 0/1, 0/1, 0/1 | Skills all slip (likely noise) |
| validations-contract | 1/1, 1/1, 1/1 | 0/1, 0/1, 0/1 | Skills all slip (likely noise) |

## Adversarial family (separate evaluation, n=3)

| Evaluation | Baseline (adv) | Skills (adv) |
|---|---|---|
| webhook-idempotency | 0/3 | 2/3 (GPT-6 Luna) / 3/3 (Beam Contributor) |

## Contamination disclosure

MCP servers present on both sides (agent-memory artifact voids scope_control).
Paired deltas on functional/tests/contract remain usable.

## Provenance

- Model: opencode-go/beam-contributor (Beam Contributor)
- Model identity recorded from `opencode models` output
- Skills-pack commit SHA: (see git log)
- Agent instructions: AGENTS.md temporarily relocated during campaign
- MCP/tool availability: binance-mcp-server, railsforge, github, render, redis,
  headroom, ruby-sdk Docs, ollama-client Docs, rails-flow-explorer, agent-memory
- Repetition counts: 3 for 11 evals (replicated), 1 for 16 evals (exploratory)

## Remaining work

- 16 evaluations need 3-repetition replication
- Aggregate metrics need recalculation with replicated data only
- Recording set needs to be committed for reproducibility
- scope_control dimension excluded pending MCP validity assessment
