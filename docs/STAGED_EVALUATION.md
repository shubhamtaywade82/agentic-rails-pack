# Staged Evaluation (RFC 0001, Phase 4)

**Status**: implemented — the smoke campaign runs end to end.
**Scope**: `evals/staged/` (two public staged evaluations), `benchmarks/staged/` (campaign manifest, fixture registry, fixtures, references), `bin/staged-campaign` (the harness), `scripts/verify_staged_eval.rb` (the verifier), `agent-recordings/staged-smoke-v1/` (the smoke recording set), `test/staged_harness_system_test.rb` (integrity tests).

---

## The three stages

The staged protocol mirrors the LeMans-style evaluation the Rails AI
initiatives converge on ([rubyonrails.org/ai](https://rubyonrails.org/ai)):

- **Stage 1 — Atomic**: single-contract tasks. The existing 648-case corpus
  largely already has this shape; no new files.
- **Stage 2 — Feature** (`staged-feature-contract`): one vertical feature on a
  fixture Rails-shaped app, touching multiple contracts in one session.
- **Stage 3 — Multi-step** (`staged-multi-ticket-contract`): a three-ticket
  effort with **one fresh session per ticket**. Each session's workspace is
  seeded from the previous session's **code and notes only** — never
  conversation. The boundary is a harness property, not agent goodwill.

The fixture applications are Rails-shaped but plain Ruby (`plain_ruby_model`):
no Rails, Active Record, or database boots. They are materialized per run from
the checked-in templates under `benchmarks/staged/fixtures/`, which keeps runs
reproducible while the template stays auditable.

## The fresh-session boundary

`bin/staged-campaign` enforces the boundary:

- each ticket's session is seeded from the previous session's result workspace
  (code, tests, docs, notes), with transient harness entries purged;
- a workspace that **carries** conversation, transcript, chat-log, or
  session-log files aborts the campaign before grading;
- a session that **produces** such artifacts aborts immediately.

## Stage-3 failure-mode assertions

`scripts/verify_staged_eval.rb` grades the final workspace of each evaluation
along five checks; three encode the observed Stage-3 failure modes:

| Stage-3 failure mode | Check | What fires |
|---|---|---|
| breaking existing acceptance contracts | `contract` | AC rows deleted, proof-tests renamed/removed, or the suite red |
| missing production-readiness | `production_readiness` | irreversible migration (no `down`), gate that cannot default off, uninstrumented money path |
| forgetting architecture decisions | `decision_respect` | float/BigDecimal conversions on the money path (ADR-0007 violations) |

`functional` (executed partial-refund smoke) and `tests` (green suite with the
new contracts covered) complete the grading. The failure modes also surface
in the verifier's result metadata under `staged_failure_modes`.

## The smoke campaign

```
ruby bin/staged-campaign --recordings staged-smoke-v1
```

replays the shipped recording set through `adapters/recorded_agent.rb` —
one recorded session per ticket, fingerprint-verified (prompt digest and
workspace manifest) exactly as the real-model campaign transport — and then
grades both evaluations green through the verifier.

**Smoke is protocol evidence, never capability evidence.** The shipped set is
maintainer-model evidence by construction (see
`agent-recordings/staged-smoke-v1/recording-set.yml`): it validates the
harness, the boundary, the per-ticket carryover, and the failure-mode
assertions end to end; it is not a measurement of any third-party model. The
integrity tests pin this: the fresh-session boundary aborts on conversation
carryover, the Stage-3 assertions fire on a weakened proof-test and on a
float regression, and the smoke campaign runs green.

## Relationship to the corpus

- The staged evaluations are campaign-covered (`benchmarks/staged/campaign.yml`),
  not static-only; the fixture registry and references follow the standard
  benchmark layout and its audits.
- Repetition and paired-configuration execution follow the ordinary campaign
  protocol (`bin/benchmark campaign` semantics) once real recordings beyond
  the smoke set exist; the staged harness owns only the per-ticket session
  protocol.
