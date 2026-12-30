# Iterations

The repository is built in numbered iterations. This file is the ordered history, oldest first: one section per iteration with a short summary. `CHANGELOG.md` keeps the itemized changes, newest first.

> **Current milestone:** Iteration 218 — Enforce shrink-only RuboCop baseline

No entry was recorded for iterations before 41, or for 68, 80, 107, and 108.

Iterations 101 and later summarize in one line what `CHANGELOG.md` records in full; see `CHANGELOG.md` for the itemized changes behind each of those entries.

---

## Iteration 41 — Rails Encryption and Credentials Engineering

Iteration 41 adds explicit contracts for Rails encrypted credentials, master-key delivery, environment-specific credential selection, secret redaction, Active Record Encryption, deterministic encrypted queries, storage sizing, encrypted-data migration, key rotation, and synthetic-secret testing.

## Iteration 42 — Rails Serialization and Global IDs Engineering

Iteration 42 adds explicit contracts for Rails serialization ownership, JSON representation, nested payloads, sensitive-field exclusion, serialized payload compatibility, Global ID identity, Signed Global ID integrity, locator restrictions, resolution failures, Active Job arguments, and custom serializers.

 

## Iteration 43 — Rails Operational Tasks and Maintenance

Iteration 43 adds executable contracts for custom Rake tasks, runner workflows, maintenance and cleanup, environment gates, dry-runs, idempotency, batching/checkpointing, locking, invariant preservation, partial failures, operational observability, scheduler overlap, data-repair verification, and production runbooks.

## Iteration 44 — Rails Cross-Boundary Authorization and Security Composition

Iteration 44 adds explicit security composition contracts across controllers, services, jobs, APIs, realtime channels, engines, operational commands, asynchronous event consumers, capabilities, denial semantics, authorization caches, and audit boundaries.

## Iteration 45 — Rails Staff and Principal Architecture

Iteration 45 adds a staff/principal decision layer for dependency direction, bounded contexts, modular monoliths, data ownership, shared kernels, cross-cutting ownership, change coupling, process-extraction readiness, incremental architecture migration, ADRs, executable architecture fitness checks, system tradeoffs, and operational ownership.

## Iteration 46 — Repository-wide Completeness and Gap Audit

Iteration 46 adds repository-level completeness enforcement for manifest registration, pattern/evaluation registration, routing coverage, system-test execution, README inventory drift, and current Rails framework evolution. Rails 8/8.1 additions are routed to their existing owning skills rather than fragmented into duplicate skill boundaries.

## Iteration 47 — Evaluation and Benchmark Hardening

Iteration 47 hardens the benchmark system with fixture-seam validation, controlled campaign requirements, public/hidden coverage disclosure, and campaign provenance preserved in campaign results. Public evaluation families without campaigns are reported explicitly rather than being treated as measured benchmark evidence.

## Iteration 48 — Final Release and Public-Readiness Hardening

Iteration 48 adds public contribution and security entry points, a changelog baseline, and an executable release-readiness audit covering required publication metadata, stale inventory/release markers, and generated benchmark artifacts.

## Iteration 49 — Rails Benchmark Coverage Expansion

Iteration 49 started measured benchmark coverage for the deep Rails evaluation corpus. The public campaign established paired baseline/skills-enabled execution, deterministic fixtures, independent verification, and explicit coverage disclosure.

## Iteration 50 — Rails Security and Identity Benchmark Expansion

Iteration 50 expanded the Rails benchmark campaign with five high-risk identity/security boundaries: `authentication-contract`, `authorization-contract`, `rails-cross-boundary-authorization-security-contract`, `rails-encryption-credentials-contract`, and `rails-serialization-globalid-contract`. These fixtures exercise identity lifecycle, tenant/resource authorization, delayed execution, secret/encryption boundaries, representation allowlists, Global ID integrity, and signed-identifier verification.

## Iteration 51 — Rails Benchmark Coverage Completion

Iteration 51 completes the public Rails benchmark campaign. All **27** Rails evaluation families now have disposable implementation/test seams and are registered in the controlled benchmarks/rails/campaign.yml. The campaign enforces paired execution, three repetitions, fresh workspaces, shared fixtures for baseline/skills-enabled comparisons, and explicit hidden-case disclosure.

The benchmark-quality audit now treats missing public Rails coverage as an error rather than a warning.

## Iteration 52 — CI Toolchain and Release-Guard Maintenance

Iteration 52 removes the Node 20 checkout warning from CI, standardizes the repository on Node 24-compatible `actions/checkout@v7`, adds an executable CI toolchain audit, and makes the maintenance contract part of `bin/validate`.

## Iteration 53 — Skill Routing and Activation Quality

Iteration 53 added adversarial routing cases for overlap-heavy tasks and made primary/secondary skill ownership an explicit repository contract.

## Iteration 54 — Empirical Skill Routing Evaluation

Iteration 54 added a provider-neutral routing evaluator that measures actual primary-skill selection and secondary-skill recall.

## Iteration 55 — Real Agent Routing Campaign

Iteration 55 turns the evaluator into a repeated campaign: three fresh repetitions per public routing case, campaign-level completion checks, and an expected-primary versus observed-primary confusion matrix. The repository now has a measurement path for discovering real cross-boundary routing failures instead of relying only on structural routing tests.

## Iteration 56 — Real Agent Routing Benchmark Adapter

Iteration 56 adds an actual Ollama-backed routing adapter and closes a benchmark-integrity gap: agent workspaces receive only the task prompt and protocol metadata, never the gold primary/secondary labels. The adapter uses Ollama chat JSON output, normalizes it to the routing result contract, and preserves provider/model provenance for campaign evidence.

## Iteration 57 — Real Agent Routing Campaign and Confusion Analysis

Iteration 57 adds the executable `bin/routing-campaign` command and `bin/routing-analyze` report generator. The runner validates Ollama availability/model presence, executes the configured repeated routing campaign, then produces per-case stability and expected-primary versus observed-primary confusion evidence. A missing model/runtime is reported explicitly rather than producing synthetic benchmark results.

## Iteration 58 — Routing Remediation and Before/After Regression Gate

Iteration 58 adds `router/ROUTING_REMEDIATION.yml` and `bin/routing-compare`. The comparator takes a baseline and candidate campaign and reports metric deltas, resolved/new confusion pairs, and per-case routing changes. The remediation gate rejects incomplete campaigns, primary/secondary regressions, newly introduced primary confusion pairs, and case-level primary regressions according to explicit thresholds.

## Iteration 59 — Reproducible Routing Baseline/Candidate Experiment

Iteration 59 adds `bin/routing-experiment`, which runs baseline and candidate routing-contract snapshots with the same agent command, model metadata, timeout, and repetitions, then applies the Iteration 58 comparison gate. This makes routing remediation experiments reproducible and isolates the routing contract as the intended experimental variable.

## Iteration 60 — Auditable Routing Experiment Evidence

Iteration 60 adds `bin/routing-evidence`, which packages a completed routing experiment with the repository revision, baseline/candidate campaign hashes, exact routing-contract hashes, campaign/schema/remediation-policy hashes, agent configuration, comparison deltas, and replay metadata. This turns external model runs into auditable evidence rather than ephemeral local output.

## Iteration 61 — Routing Evidence Integrity & Intake

Iteration 61 hardens routing experiment evidence before the first real external-model campaign. Evidence packaging now records the exact Git revision, branch, worktree cleanliness, and status entries, while rejecting dirty repositories unless explicitly allowed. `bin/routing-evidence-verify` independently validates compatibility, gate state, digest structure, and—when requested—artifact SHA-256s. No local model score is claimed when the external model runtime is unavailable.

## Iteration 62 — Routing Evidence Archive & Benchmark Intake

Iteration 62 adds a portable archive for completed routing evidence. `bin/routing-archive` verifies an evidence package, copies the exact evidence and hashed artifacts into an immutable archive location keyed by campaign/model/repository revision, and refuses silent overwrites. This creates the storage boundary for the first real external-model routing campaign without claiming a benchmark result that has not been observed.

## Iteration 63 — Routing Campaign Intake Gate

Iteration 63 adds a strict acceptance boundary for externally produced routing campaigns. The intake verifier requires the configured public corpus, repetition count, complete case coverage, valid registered skills, and complete agent metadata before a real model campaign can be treated as evidence. The current public protocol therefore requires 14 cases × 3 repetitions = 42 completed routing decisions.

## Iteration 64 — Real Routing Campaign Evidence Pack

Iteration 64 adds `bin/routing-campaign-evidence`, which packages a completed public routing campaign together with its analysis, routing contract, repository contracts, and every raw per-run result file. The packager first enforces the Iteration 63 intake gate and records SHA-256 identities plus repository state. It creates a portable evidence boundary without fabricating a result when the external model runtime is unavailable.

## Iteration 65 — Routing Campaign Runtime Preflight

Iteration 65 adds a pre-run runtime gate for the real routing campaign. Before any model case executes, the runner records the Ollama runtime version, exact model identity/digest, public case count, repetitions, expected total runs, execution controls, and repository contract hashes. The preflight JSON is preserved as part of campaign evidence when a real run is executed.

## Iteration 66 — External Routing Campaign Handoff

Iteration 66 adds a portable external-runtime handoff for the public routing campaign and defines the private/hidden benchmark boundary. The handoff captures the exact repository SHA, public 14-case/3-repetition protocol, model/runtime settings, and contract hashes, then emits an executable campaign command. Hidden routing cases and gold labels remain external-only and are explicitly forbidden from repository storage or agent exposure.

## Iteration 67 — External Routing Campaign Intake

Iteration 67 completes the runtime handoff boundary. `bin/routing-campaign-preflight-verify` validates captured preflight without contacting Ollama, and `bin/routing-campaign-import` provides one intake command that verifies the completed campaign, cross-checks it against preflight, packages raw results as auditable campaign evidence, and optionally creates the immutable evidence archive. Hidden routing cases and gold labels remain external-only.

## Iteration 69 — Routing Campaign Evidence Integrity

Campaign evidence is now independently verifiable before archival. The evidence verifier checks public campaign cardinality, preflight presence, raw-run artifact count, provenance, and recorded SHA-256/byte-size metadata; the importer and archive now enforce that gate.

## Iteration 70 — Routing Release Readiness

A release gate now separates static repository readiness from empirical routing readiness. The gate requires a verified public 14-case × 3-repetition campaign, intact raw-result evidence, the captured preflight, and an immutable archive before an empirical routing release can be marked ready. Without real evidence it reports the release as pending rather than inventing a result.

## Iteration 71 — Routing Model Matrix Execution

The repository now has an explicit multi-model execution harness for the public routing campaign. It supports plan-only operation and, when explicitly requested, executes each named Ollama model with identical corpus/repetition/timeout settings, imports and verifies its evidence, and archives each completed model independently. It never ranks models or synthesizes missing results.

## Iteration 72 — Hidden Benchmark External Intake

Hidden routing cases, gold labels, raw results, and hidden case counts now have an explicit external-only intake contract. The repository can verify an externally supplied benchmark evidence artifact and emit a safe provenance receipt without importing hidden case content or gold labels, and hidden cardinality is supplied privately rather than inferred from the public routing corpus.

## Iteration 73 — Routing Campaign Provenance Binding

Campaign imports now bind evidence to the exact repository state captured by preflight. The importer verifies the recorded Git SHA and the SHA-256 hashes of the skill manifest, campaign manifest, public routing corpus, and routing contract before evidence is packaged and archived. This prevents a campaign from being silently attached to changed routing inputs.

## Iteration 74 — Routing Campaign Handoff Binding

External campaign handoffs are now verified against the receiving checkout before model execution. The verifier binds the handoff to the public campaign contract, expected 14-case × 3-repetition plan, exact Git SHA, routing-input hashes, and a clean worktree; the generated launcher refuses to start the campaign when these inputs do not match.

## Iteration 75 — Checkpointed Routing Campaign Resume

Routing campaign execution now checkpoints after every repetition and records a hash-bound `run.json` receipt for each successfully validated run. An interrupted campaign can be resumed with `--resume`; only compatible, receipt-backed runs whose result digest still matches are reused. Missing or invalid runs execute normally, and incomplete checkpoints remain ineligible for evidence import or release readiness.

## Iteration 76 — Implementation Hardening & Verified Agent Installation

The execution layer now supports resumable multi-model routing campaigns, and the agent installer installs both skills and reusable patterns with immutable source/ref provenance. Installed packs can be independently verified for manifest/routing integrity and exact skill/pattern inventory. Removed skills are cleaned up during upgrades, and installation behavior has system-test coverage.
The agent-facing `SkillPack` materializer now records the source manifest digest, creates stable baseline directories, and rejects ambiguous basename-only pattern resolution rather than selecting a non-deterministic match.

## Iteration 77 — React + TypeScript Engineering Pack

The repository now includes a dedicated frontend engineering layer for React and TypeScript instead of relying on generic Rails asset guidance.

Skills:
- typescript-core-engineering
- typescript-type-design
- typescript-runtime-contracts
- react-component-engineering
- react-state-effects
- react-data-fetching
- react-testing-engineering
- react-accessibility-performance
- react-architecture

The pack includes 24 reusable implementation patterns and 9 public evaluations covering type modeling, runtime boundaries, component composition, state/effect ownership, server-state caching, testing, accessibility/focus, rendering performance, and frontend architecture.

## Iteration 78 — Verified Agent Installation Doctor

The installed-pack workflow now has a deterministic local doctor command. It validates the installation metadata, supported agent/scope, recorded skill inventory, embedded verifier, and content integrity before a pack is used in a controlled agent environment.

## Iteration 79 — Repository Consistency & Empirical Analysis Hardening

The public documentation and release-readiness surfaces now share one verified inventory/current-milestone contract. Routing analysis also reports primary accuracy, secondary recall, unexpected secondary selections, per-case repetition stability, and explicit input validation without synthesizing missing runs.

## Iteration 81 — Routing Analysis Provenance Binding

Campaign evidence now proves that the preserved `routing-report.json` is the exact output of independently recomputing `campaign.json`. The packager rejects a tampered report before evidence capture, and `routing-campaign-evidence-verify --check-files` replays the analyzer while checking that evidence-level analysis and metrics match their source artifacts.

## Iteration 82 — Installed Stack Minimality Tooling

The repository now includes a stack-aware minimality layer for Ruby, Rails, React, TypeScript, and PostgreSQL. It adapts Ponytail's useful discipline—YAGNI, repository reuse, framework/native primitives first, focused over-engineering review, repository-wide audit, explicit simplification debt, and evidence-backed measurement—to this stack.

Skills:
- stack-minimality
- stack-minimality-review
- stack-minimality-audit
- stack-minimality-debt
- stack-minimality-evidence
- stack-minimality-help

The pack is a cross-cutting modifier, not a replacement for Rails, React/TypeScript, PostgreSQL, security, accessibility, testing, performance, or API skills. It never treats smaller code as automatically safer and does not copy external benchmark numbers into repository measurements.

See docs/STACK_MINIMALITY.md and the stack-minimality skill for the operational contract.

The installed pack also provides `bin/stack-minimality` under `.ruby-agent-skills/bin/` for deterministic shortcut-ledger and Git-diff evidence reports.

## Iteration 82 — Routing Evidence Archive Integrity

Routing evidence archives now have an independent verifier that validates archive identity, preserved evidence, artifact sets, SHA-256/byte-size metadata, relative paths, and symlink traversal. Archive creation self-verifies before succeeding, and release readiness verifies the exact archived package containing the supplied evidence.

## Iteration 83 — Matrix Resume Integrity

Matrix campaign resume no longer trusts a `completed_and_archived` checkpoint entry by status alone. On resume, the runner revalidates the recorded campaign evidence with `routing-campaign-evidence-verify --check-files` and independently validates the recorded archive with `routing-archive-verify` before reusing the result.

## Iteration 84 — Stack Minimality Adversarial Evaluation Expansion

The minimality layer now has adversarial evaluations for security, accessibility, performance evidence, migration safety, service-boundary decisions, and React derived state. These cases explicitly prevent “fewer lines” from becoming a reason to weaken a required engineering guarantee.

## Iteration 85 — Stack Minimality Evaluation Guardrails

The completeness audit now verifies that the stack-minimality evaluation registry matches the filesystem and that the adversarial corpus retains its minimum coverage. Dedicated system tests validate the schema of every stack-minimality evaluation.

## Iteration 86 — Pattern Selection Restraint Integration

The design-pattern evaluation system now includes six negative-selection cases that explicitly require the agent to decline an otherwise familiar abstraction when the responsibility, variation, ownership, or lifecycle boundary has not been earned. The campaign expands from 18 to 24 public cases, and benchmark-quality tests require campaign coverage to match the complete public design-pattern evaluation set.

## Iteration 87 — Design-Pattern Corpus Revision

The design-pattern benchmark is now version 2. Its public campaign contains 24 cases, including six negative-selection cases integrated with stack-minimality. The campaign revision is recorded explicitly so future empirical results cannot be silently attached to the older 18-case corpus.

## Iteration 88 — End-to-End Campaign Finalization

Campaign import now regenerates the canonical routing analysis before evidence packaging, and the external handoff launcher invokes finalization automatically.

## Iteration 89 — Routing Comparison Provenance Binding

`bin/routing-compare` records SHA-256 provenance for the exact baseline campaign, candidate campaign, remediation policy, and comparator implementation.

## Iteration 90 — Routing Comparison Replay Verification

`bin/routing-compare-verify` independently recomputes a stored comparison against its recorded baseline/candidate inputs and remediation policy, while checking provenance hashes.

## Iteration 91 — End-to-End Experiment Evidence Finalization

The baseline/candidate remediation experiment now verifies comparison provenance, packages its `evidence.json`, and verifies the final evidence package before reporting success.

## Iteration 92 — Matrix Evidence Aggregation

The multi-model campaign runner now automatically finalizes a completed matrix into aggregate evidence and verifies that aggregate before reporting overall success. Failed or incomplete model runs remain ineligible for aggregate evidence.

## Iteration 93 — Matrix Evidence Integrity Verification

Added an independent verifier for aggregate matrix evidence. It detects plan drift, model-set drift, evidence/archive hash changes, archive tree changes, and underlying campaign/archive verification failures when file checking is requested.

## Iteration 94 — Verified Multi-Model Matrix Evidence

Completed multi-model routing matrices now emit a single `matrix-evidence.json` that cryptographically binds the matrix plan, every completed model evidence package, and every immutable archive tree. `bin/routing-model-matrix-evidence-verify` independently checks these bindings and replays the existing per-model evidence/archive verifiers.

## Iteration 95 — Routing Release Evidence Bundle

`bin/routing-release-bundle` composes verified public routing evidence into an auditable release-evidence directory and cryptographically records each component.

## Iteration 96 — Hidden Benchmark Receipt Verification

`bin/routing-hidden-benchmark-receipt-verify` independently validates safe external hidden-benchmark receipts without importing hidden cases, prompts, or gold labels into the repository.

## Iteration 97 — Verified Release Evidence Bundle

Completed routing release inputs can now be composed into a frozen `RELEASE_MANIFEST.json` bundle. The bundle verifies the required public campaign evidence and immutable archive before capture, optionally includes verified multi-model matrix evidence and the external-only hidden benchmark receipt, and carries a frozen copy of the release policy.

## Iteration 98 — Self-Verifying Release Evidence

Release bundles now self-verify before reporting success, and `bin/routing-release-check --bundle` can gate an already-created bundle directly.

## Iteration 99 — Routing History Integrity

`bin/routing-history-verify` independently validates history structure, archive identity, and every referenced archive before trusted longitudinal reporting.

## Iteration 100 — Matrix Report Integrity Gate

`bin/routing-model-matrix-report --verify` now refuses to consume history that references archives failing the independent archive verifier.

## Iteration 101 — Verified Routing History

Routing history can be generated and reported with `--verify`, replaying archive integrity checks before the historical dataset is reported.

## Iteration 102 — Documentation Consistency Contract

Added an executable documentation consistency audit covering the README, implementation handoff, changelog milestone, filesystem inventory, and manifest identity.

## Iteration 103 — Release Bundle Component Provenance

The release bundle verifier now binds bundled public evidence and optional matrix evidence to the same archive, campaign, and repository revision.

## Iteration 104 — Verified Routing History Boundary

Routing history now rejects archives outside the declared root and records a verified SHA-256 digest of the indexed archive set.

## Iteration 105 — Release Infrastructure

Added the reproducible release archive builder, offline installer support, and the tag-triggered release workflow.

## Iteration 106 — Independent Release Archive Verification

Added a standalone release archive verifier, independent of the builder's self-test, and wired it into `bin/validate`.

## Iteration 109 — Release Documentation Polish

Deduplicated the repeated README iteration sections and refreshed the current-status and quick-start documentation to match the release infrastructure.

## Iteration 110 — Multi-Region Data Boundary Pattern

Added the `multi-region-data-boundary` implementation pattern and routed it into the distributed-systems skill.

## Iteration 111 — Corpus Quality & Benchmark Coverage

Added `scripts/audit_corpus_quality.rb` with exact corpus measurements and an explicit static-only benchmark coverage contract.

## Iteration 112 — Release File-Level Provenance & Publication Gate

Release archives now record file-level SHA-256/byte-size provenance, and the release workflow verifies it before publishing.

## Iteration 113 — Benchmark Fixture Controls

Fixed a fixture-registry bug that silently skipped 9 of 27 Rails evaluations, then removed shipped answers from 24 fixtures that passed under a no-op agent.

## Iteration 114 — Rails Benchmark Reference Solutions

Added reference implementations for the 12 Rails campaign fixtures that lacked one; all 27 Rails fixtures now have a positive control.

## Iteration 115 — Design-Pattern Benchmark Reference Solutions

Added reference implementations for the 14 design-pattern campaign fixtures that lacked one; all 24 now have a positive control.

## Iteration 116 — Database-Engineering Verifier Repair and References

Repaired a verifier whose regexes had lost every backslash, then added references after its 5 fixtures turned out to already ship the finished change.

## Iteration 117 — Production-Runtime Verifier Repair and References

Repaired a verifier that could not parse, fixed two miscalibrated checks, then added references for its 5 fixtures.

## Iteration 118 — Test-Engineering Verifier Repair and References

Repaired an unparseable verifier, made its `tests` check honestly static, removed agent-editable meta-tests, and added references.

## Iteration 119 — Zeitwerk Verifier Repair and References

Repaired a verifier whose escapes had been corrupted, then added references for both fixtures.

## Iteration 120 — Active Job Benchmark References

Added reference implementations for all 4 Active Job fixtures, which already started from genuine unsolved states.

## Iteration 121 — Observability Benchmark References

Added reference implementations for the 3 observability fixtures with unsolved starting states.

## Iteration 122 — Concurrency Benchmark Reference

Replaced the `concurrency-counter` fixture's shipped solution with an unsynchronized starting state and moved the fix to its reference.

## Iteration 123 — Performance Benchmark References

Replaced both performance fixtures' shipped solutions with genuine starting states and moved the fixes to references.

## Iteration 124 — Security Verifier Fix and References

Fixed a security check that flagged the required parameterized-query solution as unsafe, then added references for both fixtures.

## Iteration 125 — Ruby-Training Verifier Fixes and References

Fixed a verifier that could never pass `triplet-sum`, corrected an ill-defined test case, and added references for all 9 fixtures.

## Iteration 126 — Ruby-Workshop Verifier Fixes, References, and Full Positive-Control Coverage

Fixed two verifier bugs and a scaffold's keyword-argument bug, then added references for all 8 fixtures, completing positive-control coverage across all 13 campaigns.

## Iteration 127 — Slim Always-Loaded Agent Contract

Cut `AGENTS.md` from 858 to 137 lines by moving its 42 domain-specific sections into the skills that own them.

## Iteration 128 — Merge Duplicate Rails Skills

Merged six overlapping Rails skills into the deeper skill that owns the same framework boundary (91 → 85 skills).

## Iteration 129 — Code Examples for Every Skill and Pattern

Added a code example to the 421 patterns and 15 skills that had none; the corpus audit now requires one.

## Iteration 130 — RuboCop in CI and Executable Scripts

Wired `bundle exec rubocop` into CI with a loadable config and offense baseline, and set the executable bit on 70 scripts.

## Iteration 131 — Iteration History Out of the README

Moved iteration history out of the README into this file, one section per iteration, oldest first.

## Iteration 132 — Trim Duplicated Iteration History

Trimmed this file's own Iteration 101+ entries from full CHANGELOG copies down to one-line summaries.

## Iteration 133 — Release v1.1.0 Preparation

Pinned the README quick-start to `v1.1.0`, corrected the stale `RELEASE.md` inventory, and added an audit so it cannot drift again.

## Iteration 134 — Rails and React Integration Seam

Added the `rails-react-integration` skill, five cross-stack patterns, cross-stack routing, and the first React routing cases (public campaign version 2: 18 cases).

## Iteration 135 — RSpec coverage in rails-test-engineering

Added RSpec guidance to `rails-test-engineering` and six RSpec patterns whose examples were run in a Rails 8.0 app.

## Iteration 136 — Progressive Disclosure for Oversized Skills

Split the 17 largest skills into an operating `SKILL.md` plus on-demand `references/` files, and made `bin/validate` enforce a 500-line / ~5,000-token `SKILL.md` limit with one-level-deep references.

## Iteration 137 — Change Review and Adapted Engineering Disciplines

Added the two-axis `change-review` skill and folded feedback-loop debugging, seam-first TDD, glossary and decision-record discipline, and deep-module design into existing skills, adapted from mattpocock/skills (MIT).

## Iteration 138 — Tracker-Neutral Planning Layer

Added five planning skills (interview, spec, tickets, wayfinder, tracker) over one backend-neutral item model, with local Markdown validated by a bundled script and GitHub Issues as the second backend.

## Iteration 139 — Rails Data Modeling

Added `rails-data-modeling`, which decides what the schema represents (facts, keys, normal forms, constraints, hierarchies, JSON boundary, history, denormalization) before associations and migrations, with a table of removed Rails APIs and their replacements.

## Iteration 140 — Rails Data Modeling: Decision Framework, Worked Examples, and Cross-Skill Boundaries

Gave `rails-data-modeling` a 14-question decision framework, a version-safety section, a review procedure, and six worked Rails 8.1 examples. Its Rails claims were checked against the 8.1.4 guides. Made its boundary explicit in `rails-active-record`, `rails-associations`, `rails-database-engineering`, and `ruby-domain-modeling`.

## Iteration 141 — Fix Ambiguous-Pattern False Positive for Dual-Registered Patterns

Fixed `SkillPack#resolve_pattern` raising `ambiguous pattern` for a pattern intentionally registered under two manifest families, which broke `bin/agent-benchmark` against the Rails campaign for `credentials-testing-contract`.

## Iteration 142 — Training-Corpus Review Heuristics, Regression-Surface Planning, and Two New Algorithm Benchmarks

Folded reviewer heuristics from a personal Ruby/Rails training corpus into `change-review` and `rails-test-engineering`, added a regression-surface step to `planning-spec`, and added two `ruby-training` algorithm benchmarks (`bubble-sort`, `equilibrium-index`) continuing the corpus's `allerin-ruby-set-*` fixtures.

## Iteration 143 — Consumer-Side Change Verification

Added `bin/verify-change`, a provider-neutral verifier that runs a downstream project's own gates (RuboCop, tests, Brakeman, bundler-audit, `zeitwerk:check`) plus deterministic structural checks and writes an evidence report that never reports an unrun check as passed. It ships in the installer and the release archive.

## Iteration 144 — Agent Skills Frontmatter Contract Validation

Frontmatter validation is executable for the Agent Skills contract, including name, description, compatibility, metadata, license, and allowed-tools constraints.

## Iteration 145 — Executable Runtime Compatibility Gate

Version requirements are enforced with RubyGems semantics; runtime profiles and compatibility reports travel through evaluation and installation paths, with explicit version-bound patterns.

## Iteration 146 — Deprecation Governance

Deprecated frontend skills now have explicit migration scope, replacements, migration documentation, and evidence-backed removal gates.

## Iteration 147 — Executable Framework Drift Detection

A bounded Rails framework-drift registry and Ruby-code-fence scanner detect evidence-backed API drift and require explicit suppressions.

## Iteration 148 — Validation Gate Integrity Preflight

An independent integrity test protects the validation gate itself from root/path corruption or accidental removal of critical checks.

## Iteration 149 — Ruby and Rails Platform Foundations

Added explicit foundational ownership for the platform setup and project-creation lifecycle that was missing from the prior skill tree: `ruby-toolchain`, `rails-application-bootstrap`, and `ruby-gem-development`. Added routing contracts, evaluations, and registration so agents can distinguish machine/toolchain setup from runtime compatibility, `rails new` from in-app generators, and gem authoring from application dependency installation.


## Iteration 150 — Hardening Reconciliation and Ruby Platform Benchmark Coverage

Reconciled Iterations 144–148 onto the Iteration 149 release line, added independent benchmark fixtures/references for Ruby toolchain and gem development, and moved those evaluations from static-only to controlled benchmark-backed coverage.

## Iteration 151 — Benchmark Documentation and Reconciliation Audit

Recorded the closed #80 reconciliation, corrected stale controlled-benchmark documentation, documented the remaining boundary between verified benchmark infrastructure and actual external-agent empirical execution, and exercised both Ruby foundation campaigns end-to-end in CI with the real benchmark runner.

## Iteration 152 — Action Controller Resource-Loading Evidence

Made Rails controller resource-loading policy explicit and regression-checked: `before_action` is a request-prerequisite boundary, action-local lookup remains appropriate for one-off use, memoized readers are permitted for lazy access without an unsupported performance claim, and complex reads escalate to explicit query/read boundaries.

## Iteration 153 — RSpec Method Naming, Aggregate Failures, and HTTP Stubbing

Closed three gaps found by comparing the RSpec reference against Better Specs: describe-block method naming, `:aggregate_failures` for expensive multi-assertion specs, and WebMock/VCR HTTP stubbing with a real-connection guard. The fixtures-versus-factories and tooling (Guard, formatter) recommendations were deliberately not adopted because they conflict with the existing-convention rule or are workflow rather than spec-correctness guidance.

## Iteration 154 — Review Remediation: Deprecation Visibility, Drift Detection, and Benchmark Honesty

Remediated defects found in an end-to-end review:
- Framework-drift regexes that could never match, now guarded by per-entry examples, plus five new source-verified entries.
- Deprecations that were invisible in skill frontmatter.
- An RSpec lint policy described as enforced although it linted nothing.
- A test-engineering `scope_control` check that always passed.
- An undocumented Claude model default.
- A locale-dependent test.

Cutting a release that includes Iterations 134–154 remains a maintainer action on `main`.

## Iteration 155 — Rails ↔ React Boundary and Deprecation Release Readiness

Kept the Rails side of the Rails ↔ React seam in this pack:
- `rails-react-integration` moved to the `rails` family;
- guidance on composing with react-agent-skills;
- no retained dependency on deprecated skills.

Also prepared the nine deprecated React/TypeScript skills for removal in a later release: relocation-aware installer messages, per-version release notes, and gate status with a removal checklist. Deletion and tagging v1.2.0 remain maintainer actions after merge.

## Iteration 156 — Verification Gates in Owning Skills and GraphQL

Added source-checked verification gates to the skills that own each boundary:
- engine installers and extraction;
- query-count regression tests;
- no-JavaScript Hotwire baselines;
- characterization tests;
- seed data;
- always-critical review findings;
- tested authorization denial.

Also added graphql-ruby guidance under `rails-api-integration`. An external review proposed five new skills; they were rejected in favour of one owning skill per capability.

## Iteration 157 — Agent Skills Specification Conformance and Publish Readiness

Made every skill conform to the Agent Skills specification as checked by the official validator. Made each skill self-contained for single-skill installs, and added a deterministic publish-readiness gate. `docs/PUBLISHING.md` gives the staged evaluation plan to run before publishing. The model-based stages (routing quality, paired effectiveness, per-agent activation) remain to be run.

## Iteration 158 — Release Workflow Recovery and v1.3.0 Notes

v1.2.0 was created in the GitHub UI, so its tag workflow failed at publishing and attached no archive. The Release workflow now uploads to an existing release, and can be run manually for an existing tag. Release notes are split so that v1.2.0 keeps what it shipped and v1.3.0 covers Iterations 156–158.

## Iteration 159 — betterspecs.org Audit Pattern

Added `patterns/testing/rspec-betterspecs-audit.md` mapping all 19 betterspecs.org guidelines to their existing enforcement points in this pack (cops, patterns, references, eval cases). Twelve rules are executable, three are partial, three are out of scope, one is enforced by the eval contract. The pattern explicitly references Iteration 153's coverage so the cross-reference is consistent with the upstream RSpec reference. Inventory counts bumped to 447 patterns / 102 system tests.

## Iteration 160 — Rails Adversarial Benchmarks and Behavioral Contract Checks

Added the behaviourally graded `rails-adversarial` benchmark family, with withheld production-condition tests and negative controls, and a system test that pins its verifier. Added six adversarial routing cases (campaign version 8, 31 cases), and replaced text-matching contract checks in the Ruby foundation fixtures with behavioural tests.

## Iteration 161 — Cross-Pack Linking to react-agent-skills

`rails-react-integration` and the cross-stack routing table now name the react-agent-skills skill that owns each client-side seam concern instead of relying on in-pack React guidance; README, INSTALLATION and AGENTS document installing both packs and the current skill-name collisions.

## Iteration 162 — Quick-Start Release Target Reconciliation

The README quick-start, the `docs/INSTALLATION.md` pinned-ref example, and the `bin/install` usage examples now point at the current `v1.3.0` release archive rather than the stale `v1.1.0`/`v1.0.0` references; no validator pins the quick-start version, so the drift was invisible to `bin/validate`.

## Iteration 163 — Release-Target Consistency Audit

The documentation consistency audit now derives the canonical release from the newest `docs/releases/vX.Y.Z.md` and pins the README quick-start, the `docs/INSTALLATION.md` pinned-ref example, and the `bin/install` usage examples to it, so release-target drift fails `bin/validate` instead of shipping silently; `RELEASE.md` names the reference update as a pre-tag step, and the check carries regression tests for stale, missing, and stale-pinned-installation references.

## Iteration 164 — Cross-Pack Contract Snapshot

`data/cross-pack/react-agent-skills.snapshot.yml` pins the companion pack's public skill inventory as data-only validation input, and `test/cross_pack_contract_system_test.rb` requires the documented name-collision list to exactly match the computed intersection with this pack's manifest, so a rename or relocation on either side fails `bin/validate` until the snapshot is consciously refreshed; the pinned intersection is `agent-workflow` plus the seven deprecated frontend skills shipping in both packs.

## Iteration 165 — RuboCop Reference Configuration for Target Applications

Added `data/rubocop/reference-config.yml`, a version-parameterized `.rubocop.yml` template for target Rails applications, with `docs/RUBOCOP_REFERENCE_CONFIG.md` covering the substitution procedure, a version-gate decision table sourced from the rubocop-rails changelog, and the Gemfile/CI/bin-lint companions; repaired three statements in `docs/RUBOCOP_STYLE_GUIDES.md` that contradicted the actual root config (quote style, `rubocop-rails` not loaded, four plugins rather than the full catalog), and registered the new artifacts from the plugin catalog, source coverage, and `rubocop` skill. The root `.rubocop.yml` still loads four plugins on applicability grounds and no inventory count moves.

## Iteration 166 — Allerin Planning and Review Coverage Mapping

The Allerin section of `docs/SOURCE_COVERAGE.md` now maps the corpus's planning and review artifacts (W5H, implementation plans, order of execution, regression matrix, self review, 30-point checklist) to the owning skills, labelled as analogues by responsibility because no skill in this pack uses the terms "W5H" or "self review"; a gap in the table means the concept has no owning skill yet, not that a new skill is warranted.

## Iteration 167 — Verified Cop Coverage and Test Tooling Registration

The BetterSpecs mapping table now names the additional rubocop-rspec cops that reinforce its guidelines, `docs/SOURCE_COVERAGE.md` gains a corpus coding-standards table that records three cop names which do not exist (`Naming/ClassName`, `Naming/PredicateName`, `RSpec/Rails/HaveHttpStatus`), and `data/test-engineering/tools.yml` registers mutation testing and coverage with a rule that neither percentage is proof of correctness; all cop names were verified against the installed cop listing and the upstream source trees.

## Iteration 168 — Code and Dependency Analysis Tooling

`derailed_benchmarks` joins the performance catalog, and two new optional catalogs register Rubycritic (`data/clean-code/tools.yml`, owned by `ruby-clean-code`) and Rubrowser (`data/architecture/tools.yml`, owned by `rails-architecture`) from a new *Code and dependency analysis tooling* section in `docs/SOURCE_COVERAGE.md`, which also records that a dependency graph is not a regression matrix.

## Iteration 169 — Retry Handler Precedence, CI Lockfile, Ecosystem Gem Registration

Two corrections land as documentation. The ActiveJob retry reference now states that `retry_on` and `discard_on` both register a `rescue_from` handler matched last-registered-first, so a broad handler declared after a narrow one makes the narrow one unreachable — a shadowed `Net::OpenTimeout` handler is shown as the worked example — and it rules out `retry_on StandardError` outright. The toolchain skill now covers what CI does with a lockfile: commit it, install under `frozen` or `deployment`, and never `bundle update` in CI.

Ecosystem tooling registration follows the same evidence discipline as the cop names. Twelve `data/*/tools.yml` catalogs record 93 entries, with `data/api-integration/tools.yml` and `data/hotwire/tools.yml` added for their owning skills. Each `gem:` value was resolved against the RubyGems API first; `bencher`, `rails-devise-graphql`, and `husky` could not be resolved and are recorded as corrections (`graphql_devise` is the working gem for the second). A duplicate `solid-queue-start` key that silently overwrote itself is also fixed.

## Iteration 170 — Scaffolding Decision Record and Monitoring Registration

Because the same proposal has now arrived several times, the rejection is written down instead of being re-derived. `docs/SOURCE_COVERAGE.md` gains a *Scaffolding scope decision* that names the rejected artifacts — numbered `docs/01-…` tree, `.agent/AGENT_CONTEXT.md` and `.cursorrules`, a gemspec with `lib/`, `spec/`, `templates/`, `Rakefile` and `.yardopts`, and three GitHub workflows — and gives the reason for each against the repository as it actually is: `docs/` already holds the unnumbered coverage set that release readiness indexes, the repository has no gemspec and gates through `bin/validate` and `test/`, `.rubocop.yml` keeps four plugins because applicability decides, and a generated context file would duplicate `AGENTS.md` while introducing the drift it claims to prevent. The decision separates the scaffolding from the content: W5H, the IP sections, the regression matrix, self review, and the coding rules remain mapped and in use.

Corrections and registration continue under the same rule as iterations 167 through 169. Three more supplied gem names proved absent from RubyGems — `pganalyze`, `sidekiq-prometheus`, `uptime_kuma` — so the dead-name table now carries six entries rather than three. Two CI commands were checked against their tools' current source rather than accepted as written: the `simplecov` CLI dispatches `coverage`, `show`, `run`, `open`, `report`, `status`, `history`, `uncovered`, `tests`, `affected`, `merge`, and `diff` and rejects `--minimum-coverage` as an unknown command, so a floor belongs in `SimpleCov.minimum_coverage`; mutant takes a subject expression such as `'Person#adult?'` with the file supplied via `--require`, not a path glob, and is free only for open-source repositories. Eight verified gems then take the twelve catalogs from 93 to 101 entries: six filed under `data/observability/tools.yml` for APM, error reporting, structured logging, health endpoints, and metrics, and two — `pghero` and `activerecord-explain-analyze` — under `data/database-engineering/tools.yml` where the owning skill is.

## Iteration 171 — Cross-Model Review Findings and Data Catalog Gate

The placement decision itself was put through a doubt cycle rather than left standing on my own judgment. A fresh-context reviewer got the approved option text, the entries as written, and the repository's conventions, with the claim withheld, and a second pass ran through Codex against the same extract. The split was confirmed as approved. The cycle earned its cost twice: it caught a transcription error of mine that a second reviewer then reported back as a repository bug, and it surfaced two findings the first pass had missed — three APM agents and two error backends had accumulated in one catalog with no rule choosing one of each, and most of the skill deepening that had been requested was already written. The corrections that followed are four note and wording fixes, plus one addition to each of the two skills where something was genuinely absent.

The substantive change is a gate. Nothing in the repository read the contents of `data/*/tools.yml`; the owning system tests asserted only that the file exists, so a catalog could drift without any check noticing. `scripts/audit_data_catalogs.rb` now reads all twelve: required top-level keys, a `category` on every tool, a usable `selection.rules` list, an owner that resolves to an installed skill, a duplicate key that YAML would silently collapse, and a tool key carrying two different commands or gems across catalogs. Each catalog gains an explicit `owner:` key to make the pairing checkable. The first run failed on four keys, and inspecting them showed the original uniqueness rule was wrong rather than the data: a generic command such as `bin/rails test` is deliberately filed once per domain with that domain's category, and all four shared an identical command. The rule was corrected to flag disagreement between definitions, which is a different and narrower assertion than the one it replaced, and both directions are tested — an intact fixture passes, and seven injected defects each fail.

## Iteration 172 — External Skill Pack Reconciliation

Twenty-five generic workflow skills installed from `addyosmani/agent-skills` were available to an agent here without appearing anywhere in this repository's records — not in the manifest, not in routing, not in the coverage map — so a later session would have had to work out their relationship to the ninety-six skills this repository owns all over again. The reconciliation is now written down. Sixteen of the twenty-five map to a skill here that owns the same responsibility with more domain behind it, seven are partial for stated reasons, one has no counterpart at all, and one is overridden by this repository's contract.

The value is in the two conflicts and the seven partials rather than in the mapping itself. `git-workflow-and-versioning` treats committing as part of any change while `AGENTS.md` forbids it without approval, and `spec-driven-development` defaults to opening with a spec where work here is reconciliation against an existing contract — both are recorded so the pack is used for method and not for policy. Each partial says what is genuinely missing: a divergence pass that `planning-wayfinder` does not run, threshold interviewing that this repository enforces executably but never asks for, context-budget guidance that does not sit alongside routing that does, and a fresh-context adversarial review that `change-review` cannot substitute for by reviewing a finished diff instead.

## Iteration 173 — Cursor, Antigravity, and OpenCode Benchmark Adapters

The routing and coding campaigns can now drive Cursor `agent`, Antigravity `agy`, and OpenCode through the same result contract as the Claude adapters. Each pair refuses to run without an explicit model id. Routing output is checked against the skill manifest before it is written. Antigravity is launched with `--disable-slash-commands` so installed skills are not expanded; Cursor and OpenCode have no equivalent switch, and that leakage is stated in `docs/LOCAL_BENCHMARKING.md` rather than treated as controlled isolation.

## Iteration 174 — Callback-Cascade Adversarial Fixture

The `rails-adversarial` family gains the first of the seven failure modes tracked in issue #94: implicit lifecycle side effects that pass every visible test and misfire in production write paths. A member-management fixture asks for signup, profile updates, and bulk import with exactly one welcome email per member; the given mini-ORM runs registered `after_save`/`after_create` hooks on `save` while its bulk `import` fires none, mirroring `insert_all`. The withheld tests deliver the two production conditions: an `after_save` implementation re-sends the email on every profile update, and any hook-based implementation silently skips the import path. The naive control fails both, the new partial control (`after_create`) fails only the import one, and the reference delivers explicitly from the creating write path. The evaluation corpus is now 138 files / 502 cases, with campaign coverage at 110 evaluation files. Two stale README prose counts (490 evaluation cases, 103 system/contract tests) were reconciled to the computed numbers the audits already enforce.

## Iteration 175 — The Rails Way Audit Pattern

Added `patterns/rails/the-rails-way.md` mapping the Rails Way philosophy (convention over configuration, DRY, MVC, use-Rails-before-reinventing-it) to its existing enforcement points across this pack. The pattern frames the philosophy as a 5-step decision hierarchy for AI coding assistants (follow convention → assign responsibilities → protect correctness and security → verify behavior → deviate deliberately), and includes a "where code belongs" placement table (eight concerns mapped to their default Rails home and owning skill) and an anti-pattern table (eight approaches that are NOT the Rails Way, each mapped to the existing skill or pattern that catches the violation). The pattern explicitly references `rails-architecture`, `rails-action-controller`, `rails-active-record`, `rails-associations`, `rails-validations`, `rails-routing`, `rails-database-engineering`, `rails-authorization`, `rails-cross-boundary-authorization-security`, `rails-active-job`, `rails-test-engineering`, `ruby-service-objects`, `ruby-poro`, `ruby-domain-modeling`, and the `stack-minimality` family so the cross-reference is consistent with the upstream skill content. Inventory counts bumped to 448 patterns / 502 evaluation cases / 106 system tests.

## Iteration 176 — The Rails Way Pattern System Test and Skill Wiring

Added `test/rails_architecture_system_test.rb` with five regression assertions covering the new pattern: required artifact paths; the 5-step decision hierarchy strings; the eight anti-pattern anchor strings; manifest registration under the `rails` family; and a pointer from `skills/rails-architecture/SKILL.md` to `the-rails-way` via a new `## Patterns` table that lists the five patterns the skill consults (`request-flow`, `dependency-direction-contract`, `controller-service-authorization-composition`, `policy-object-boundary`, and `the-rails-way`) by name (single-skill installs do not ship the `patterns/` catalog, so the skill cannot link to pattern paths). System-test count bumped 106 → 107. The test is wired into `bin/validate`'s system-test run.

## Iteration 177 — Release v1.4.0 Notes

Cut release `v1.4.0` covering Iterations 159 (betterspecs.org audit pattern) + 175 (The Rails Way audit pattern) + 176 (system test + skill wiring). Added `docs/releases/v1.4.0.md` with sectioned release notes, the inventory at this release (96 skills / 448 patterns / 502 eval cases / 107 system tests), live verification evidence (9 audit scripts pass; 589 system-test runs, 0 failures), and install commands. Bumped user-facing release references from `v1.3.0` → `v1.4.0` in `README.md` (curl/tar/cd quick-start) and `docs/INSTALLATION.md` (`--ref v1.4.0` example). The documentation consistency audit derives the canonical release from `docs/releases/vX.Y.Z.md`; all user-facing references must match.

## Iteration 178 — Book-Grounded Ruby and Rails Front-End Skills

The three supplied books are mapped to existing skills in `docs/BOOK_REFERENCE_MAP.md` and the source coverage map; book ideas are synthesized rather than copied as passive chapter notes. The distinct Ruby text-processing gap is now executable: `ruby-data-types` owns regular-expression matching and extraction, routing includes a capture/full-match contract, and the public routing campaign expands to 32 cases × 3 repetitions (96 runs). Version cautions remain explicit for the Ruby 2.1 edition and the 2022 Rails frontend reference.

## Iteration 179 — Advanced Rails Coverage Audit (Tier 1 depth-fill)

Closed four of the nine gaps flagged by the advanced Rails coverage audit (the audit pattern itself is one of the four). The Sidekiq gap is closed by adding `skills/rails-active-job/references/sidekiq-adapter.md` — not a new skill — because `rails-active-job` is the routing destination and Sidekiq is the adapter. The PostgreSQL advanced features gap is closed by adding `skills/rails-database-engineering/references/postgres-features.md` covering `LISTEN`/`NOTIFY`, declarative partitioning, materialized views, GIN/BRIN/partial/expression indexes, `CREATE INDEX CONCURRENTLY`, and stored procedures. The transaction isolation gap is closed by adding `skills/rails-database-engineering/references/isolation-and-locking.md` (four isolation levels, row locks, advisory locks, optimistic vs pessimistic, deadlock diagnosis), `patterns/rails/isolation-level-contract.md` (reusable implementation shape with bounded retry), and `evals/database/isolation-level.yml` (4 cases: concurrent transfer, serialization-abort-retry, deadlock-abort-retry, lock-ordering). The cross-reference audit itself is added as `patterns/rails/advanced-rails-coverage-audit.md` with a 4-step audit hierarchy, the 9-row advanced Rails coverage matrix, and an anti-pattern table. Inventory counts bumped to 450 patterns / 506 evaluation cases / 107 system tests. The remaining five gaps (three dedicated eval families for distributed/reliability/messaging; six skills lacking `references/` dirs) are Tier 2 + Tier 3 work for future iterations.

## Iteration 180 — Callback-Cascade Verification Hardening

The `callback-cascade` negative controls are now verified per condition rather than by one aggregate status. The rails-adversarial verifier reports each withheld test (`update_refire`, `import_skips_hooks`) separately, and the system test pins the outcome for the reference, naive, and partial solutions, so a control must fail the condition it is documented to miss, and only that one, with an assertion failure. The fixture's claim is narrowed from exactly-once delivery to successful modeled writes; crash and retry recovery remain unmodeled. `bin/validate` no longer repeats two commands, and the gate-integrity test now rejects unexplained repeats.

## Iteration 181 — distributed-systems Eval Family (Tier 2 item 5)

Added the first dedicated eval family for `rails-distributed-systems`, closing one of the three behavioral-validation gaps flagged by the advanced Rails coverage audit (iter 179). Three contract-only evals: `outbox-atomicity` (4 cases — commit, rollback, relay idempotency, relay-after-crash), `inbox-deduplication` (4 cases — first delivery, duplicate, reorder, crash between inbox and side effect), `saga-compensation` (5 cases — happy path, mid-failure compensation, compensation-failure recording, crash resume, compensation idempotency). Each references existing patterns (`outbox-publication`, `inbox-deduplication`, `saga-orchestration`, `event-envelope`, `transactional-job-enqueue`, `eventual-consistency`) rather than introducing new implementation shapes. The family is registered in `skill-manifest.yml` under a new `distributed-systems` evaluation family with the same four checks as `database-engineering` (`functional`, `tests`, `contract`, `scope_control`). These are contract-only evals; a follow-up iteration can add `benchmarks/distributed-systems/campaign.yml` + fixtures + references following the iter 174 `callback-cascade` pattern. Inventory counts bumped to 450 patterns / 519 evaluation cases / 108 system tests.

## Iteration 182 — reliability Eval Family (Tier 2 item 6)

Added the second dedicated eval family for advanced Rails behavioral validation, closing a second of the three gaps flagged in iter 179's audit. Four contract-only evals for `rails-reliability-engineering`: `circuit-breaker-open` (6 cases — closed-on-success, opens-after-threshold, open-short-circuits, half-open-recovers, half-open-reopens, timeout-and-5xx-classification), `bulkhead-saturation` (5 cases — healthy, over-capacity-rejects-fast, queue-metric-exposed, no-starvation-of-other-endpoints, fallback-honored), `load-shed-threshold` (5 cases — no-shed-below-threshold, shed-on-cross, shed-emits-event, hysteresis-prevents-flapping, shed-recovers-automatically), `slo-budget-exhaustion` (6 cases — healthy, bad-event-consumes, alert-at-50%, freeze-at-100%, refill-on-window-boundary, severity-weighting-honored). Each references existing patterns (`circuit-breaker`, `bulkhead-isolation`, `load-shedding`, `graceful-degradation`, `slo-error-budget`) rather than introducing new implementation shapes. All 4 evals marked `coverage: static-only`. New `reliability` evaluation family registered in `skill-manifest.yml` with the same four checks as `distributed-systems` and `database-engineering`. Inventory counts bumped to 450 patterns / 541 evaluation cases / 108 system tests.

## Iteration 183 — Event-Driven Messaging Evaluation Family

Iteration 183 adds four static-only event-driven messaging contracts for schema compatibility, consumer idempotency and acknowledgement ordering, bounded retries/dead-letter/replay, and ordering/capacity. The advanced Rails coverage matrix now recognizes the dedicated family; controlled benchmark execution remains future work.

## Iteration 184 — Event-Driven Messaging Benchmark Campaign

Added the controlled benchmark campaign for the Iteration 183 messaging contracts. Four pure-Ruby fixtures — event-envelope compatibility, consumer idempotency with acknowledgement ordering, bounded retry/dead-letter/replay, and per-key ordering with capacity and buffer limits — ship with pristine references outside the agent workspace and `scripts/verify_event_driven_messaging_eval.rb` as the independent verifier. The four evaluations leave `coverage: static-only` and become campaign-covered (110 -> 114 evaluation files; static-only drops to 35 files / 101 cases). `test/benchmark_fixture_controls_system_test.rb` executes the no-op and reference controls for every fixture through the real verifier, and `audit_benchmark_quality.rb` enforces the registry, campaign manifest, and reference hygiene. Campaign coverage defines the measurement protocol; real model results still require an external agent adapter.

## Iteration 185 — Distributed Systems and Reliability Benchmark Campaigns

Iteration 185 adds the `distributed-systems` and `reliability` controlled benchmark campaigns, promoting all seven remaining Tier 2 static-only contracts (outbox atomicity, inbox deduplication, saga compensation, bulkhead saturation, circuit breaker, load shedding, SLO error budget) to campaign coverage with deterministic pure-Ruby fixtures, pristine references, and the dedicated verifiers `scripts/verify_distributed_systems_eval.rb` and `scripts/verify_reliability_eval.rb`. Campaign coverage rises from 114 to 121 evaluation files; the static-only corpus drops from 35 files / 101 cases to 28 files / 66 cases, leaving only `isolation-level` unbenchmarked.

## Iteration 186 — Transaction Isolation Campaign

Iteration 186 extends the `database-engineering` campaign with the `isolation-level` fixture — a deterministic pure-Ruby simulation of PostgreSQL transaction semantics (per-transaction `SET LOCAL` isolation, ascending `SELECT ... FOR UPDATE` row-lock order, commit-time serialization aborts, lock-time deadlock aborts with automatic rollback, and armed concurrent transfers that defer behind held row locks or clobber stale unlocked reads). `scripts/verify_database_engineering_eval.rb` grades it through the pristine fixture test plus registry-driven regex contracts, the fixture controls system test runs the no-op and reference controls through the real verifier, and `test/corpus_quality_system_test.rb` now expects zero unbenchmarked evaluations. Campaign coverage rises from 121 to 122 evaluation files — every evaluation file in the public corpus is now campaign-covered or explicitly classified static-only; the static-only corpus is unchanged at 28 files / 66 cases.

## Iteration 187 — Recorded Model Campaign

Iteration 187 closes the external-agent execution gap with the first real-model campaign. The `recorded-model-campaign-v1` recording set captures a real model's workspace edits for seven evaluations across the ruby-toolchain, ruby-gem-development, and database-engineering campaign families, in both paired configurations (skills disabled, and skills enabled with the declared skill/pattern pack). The new `adapters/recorded_agent.rb` replay adapter materializes those recordings inside the disposable benchmark workspace through the agent adapter protocol, after verifying the prompt digest, the complete workspace file manifest, and — for skills-enabled runs — the materialized skill/pattern selection against the recording's fingerprints, so a recording cannot be replayed against a different task. `bin/recorded-agent-benchmark` drives the ordinary paired campaign machinery over the set and aggregates a set-level summary, `test/recorded_agent_campaign_system_test.rb` executes real paired campaign runs through the runner and verifiers in CI, and the `recorded-campaign` workflow captures full-set evidence as workflow artifacts (result files stay uncommitted under `benchmark-results/`). The recordings state their provenance explicitly: the acting model is the repository's maintaining model responding only to the materialized task context — never the pristine references, verifiers, or fixture registries — so the campaign validates the adapter protocol, runner, and verifiers end to end with a real model in the loop, and is not a neutral measurement of third-party model difficulty. `isolation-level` is deliberately left unrecorded because the same model authored that fixture in Iteration 186.


## Iteration 188 — AI Code Review Suite

Expands `ai-code-review` into a risk-based, agent-executable review suite for single-file, PR/diff, and repository-audit modes. It provides a three-pass review protocol, risk-oriented checklists, adjudication rules, evidence-based report format, reviewer training and ledger references, and findings/context helper scripts. It composes existing Ruby/Rails owner skills rather than duplicating their engineering contracts. Manifest, routing documentation, an adversarial routing case, a targeted routing system test, inventory and live routing campaign counts are reconciled. A registered system test covers report generation and helper-script constraints; the suite count rises to 110. CI must validate the change before merge.


## Iteration 189 — External Stream Ingestion Skill

Adds `rails-external-stream-ingestion`, the first skill dedicated to the consuming side of external streaming data: broker/market-data WebSocket clients, provider SDK callbacks, reconnection and resubscription, bounded inbound buffering, ordering and duplicate suppression, freshness contracts, gap recovery, and explicit unavailable-data semantics. The boundary is deliberately separated from Action Cable (Rails' serving side), from event-driven messaging (broker infrastructure), and from generic API integration (request/response). Four references carry the connection lifecycle, buffering and backpressure, freshness and recovery, and subscription state with deterministic fake-client testing. The skill ships with two static-only evaluations (reconnect/resubscription contract; freshness and failure semantics), two adversarial routing cases, and a registered system test. Inventory rises to 98 skills, 568 evaluation cases, and 111 system/contract tests; the public routing campaign grows to 35 cases × 3 repetitions.


## Iteration 190 — Domain State Machine Skill

Adds `rails-state-machine-engineering`, owning durable workflow state for records with legal-transition semantics (orders, payments, approvals, imports, deployments). The skill makes the transition table the contract, routes all writes through one guarded and audited entry point, chooses locking by contention, absorbs duplicate and out-of-order events, sequences side effects around persistence deliberately, and recovers from every partial-failure window. It composes existing owner skills (Active Record, database engineering, distributed systems sagas, messaging, API integration) instead of duplicating their contracts, and treats AASM as one implementation choice rather than the boundary itself. Ships with two new patterns (`state-transition-guard`, `state-machine-testing`), four references, two adversarial routing cases, two static-only evaluations (11 cases), and a registered system test. Inventory rises to 99 skills, 452 patterns, 579 evaluation cases, 112 system/contract tests; the public routing campaign grows to 37 cases × 3 repetitions.


## Iteration 191 — Trading Execution Safety Skill

Adds `trading-execution-safety`, the first skill in the new `trading` family, owning the boundary where a software defect has direct financial consequences. The skill persists durable order intent with deterministic client order IDs before any submission, enforces one submission per identity with unique constraints and guarded transitions, separates submission, acknowledgement, partial fill, and fill as distinct facts from different sources, treats ambiguous outcomes as probably-executed and resolves them by venue reconciliation instead of resubmission, reconciles positions and executed quantities against the broker as the source of truth, keeps paper and live behind a default-off explicit gate sharing one contract, and makes risk gates fail closed on stale, missing, or inconsistent inputs. Four references carry intent/identity, submission/fills, retries/reconciliation, and paper-live/testing; two adversarial routing cases pin the routing boundary; two static-only evaluations (10 cases) and a registered system test complete the iteration. Inventory rises to 100 skills, 589 evaluation cases, and 113 system/contract tests; the public routing campaign grows to 39 cases × 3 repetitions.


## Iteration 192 — Financial Data Integrity Skill

Adds `ruby-financial-data-integrity`, owning numeric and accounting correctness in application code. The skill fixes exact representation per concept (integer minor units or scale-fixed `BigDecimal`), converts only at boundaries (JSON `decimal_class`, string parsing — never `Float` in a money path), sizes decimal precision/scale for aggregate sums, makes every rounding an explicit named decision applied once, moves balances only through balancing journal entries in one transaction with locks or conditional updates, enforces posting idempotency on the business event identity, validates quantity/lot/tick constraints, computes fees and PnL from the posting layer with written sign conventions, checks invariants continuously with loud alerting, and reconciles against external sources on a schedule with journaled adjustments. Four references, two adversarial routing cases, two static-only evaluations (10 cases), and a registered system test complete the iteration. Inventory rises to 101 skills, 599 evaluation cases, and 114 system/contract tests; the public routing campaign grows to 41 cases × 3 repetitions.


## Iteration 193 — Market Data and Backtesting Skill

Adds `trading-market-data-and-backtesting` to the `trading` family, owning the measurement infrastructure: data contracts and simulation fidelity rather than strategy advice. The skill pins the OHLCV contract (UTC bar-open timestamps, dedup keys, internal consistency), detects candle gaps against exchange session calendars instead of the previous bar, records every repair decision, normalizes timeframe alignment, handles exchange timezones with IANA zones and DST-aware day rollover, and maintains as-of instrument masters. On the simulation side it enforces one strictly-before as-of primitive for all historical access, tests indicators against reference values, models fills conservatively (next-open, through-margin limits, volume caps, live fee schedule, stated slippage), makes replay deterministic with digest comparison, and keeps evaluation honest with chronological splits and spent-once holdouts. Three references, two adversarial routing cases, two static-only evaluations (12 cases), and a registered system test complete the iteration. Inventory rises to 102 skills, 611 evaluation cases, and 115 system/contract tests; the public routing campaign grows to 43 cases × 3 repetitions.


## Iteration 194 — Ruby LLM Integration Skill

Adds `ruby-llm-integration`, owning the application side of large language model calls: the provider isolated behind one adapter, every call bounded in time (connection and read timeouts) and money (token/cost budgets enforced before spend and recorded per feature), structured output validated against schemas with malformed output as a designed outcome, prompt-injection boundaries keeping untrusted content in data roles, tool calls authorized by an allow-list with schema-validated arguments and deterministic effect classes, observability without prompt-content logging, and graceful degradation so core paths stay green with the provider down. The composition rule is absolute: model output may draft and propose, but schema validation, authorization, risk gates, and safety checks remain deterministic — the model is never in the guard path. Three references, two adversarial routing cases, two static-only evaluations (10 cases), and a registered system test complete the iteration. Inventory rises to 103 skills, 621 evaluation cases, and 116 system/contract tests; the public routing campaign grows to 45 cases × 3 repetitions.

## Iteration 195 — Autonomous Engineering Platform (Batch 1: Foundation and Governance)

Implements Batch 1 of the 5-batch autonomous engineering platform plan. The new `patterns/rails/autonomous-engineering-platform.md` pattern documents the platform's principle: AI agents handle reasoning and code changes; deterministic workflows enforce correctness, security, and deployment policy. Production never depends on an AI agent deciding whether its own work is safe. Batch 1 lays the foundation: `.github/CODEOWNERS` (52 ownership rules), `.github/dependabot.yml` (weekly updates for github-actions + bundler + ruby-version), `.github/workflows/security.yml` (Brakeman advisory, bundler-audit, TruffleHog secrets, governance audit), hardened `permissions: contents: read` on `validate.yml` and `recorded-campaign.yml`, new `scripts/audit_github_governance.rb` enforcing 5 rules (CODEOWNERS exists and covers 8 protected paths; dependabot exists and covers required ecosystems; every workflow has explicit `permissions:`; no `pull_request_target`; `contents: write` only on release.yml), new `test/github_governance_system_test.rb` (6 tests, 28 assertions, positive + 5 negative cases), both wired into `bin/validate`. Inventory rises to 453 implementation patterns and 117 system/contract tests. Batches 2-5 (production-grade reusable CI, agentic engineering, release/deployment, autonomous operations) remain for future iterations.

## Iteration 196 — Autonomous Engineering Platform (Batch 2: Production-grade CI)

Implements Batch 2 of the 5-batch plan. Adds `.github/workflows/reusable-ruby-ci.yml` with `on: workflow_call` trigger and three inputs (`ruby-version`, `skip-bundler-audit`, `run-smoke-tests`) so downstream Rails repositories can adopt the same CI shape without duplicating steps. Service-container slots for Postgres 16 and Redis 7 are included as commented-out slots — ruby-agent-skills itself does not need them because its tests are stdlib-only, but the slots are there for downstream consumers. Cache key includes Ruby version + Gemfile.lock + OS via `bundler-cache: true` and `cache-version: ${{ inputs.ruby-version }}` so the same commit produces the same bundle. Refactors `.github/workflows/validate.yml` (50 → 18 lines) to call the reusable workflow via `uses: ./.github/workflows/reusable-ruby-ci.yml`. Extends `scripts/audit_github_governance.rb` with Check 6: every `reusable-*.yml` workflow file must declare `on: workflow_call` so it can be called from other workflows (otherwise it is dead weight or a misconfigured copy of an inline workflow). The audit now reports `reusable workflows: N` in its summary. Extends `test/github_governance_system_test.rb` with two new tests (negative: reusable-*.yml without workflow_call; positive: reusable-*.yml with workflow_call). System-test count rises to 8 tests / 36 assertions (was 6 / 28 in iter 195). Inventory bumps to 118 system/contract tests. Batches 3-5 (agentic engineering, release/deployment, autonomous operations) remain for future iterations.

## Iteration 197 — Autonomous Engineering Platform (Batch 3: Agentic Engineering)

Implements Batch 3 of the 5-batch plan. Adds the bounded agent dispatcher `scripts/agent_dispatch.rb` — the single place where bounded autonomy is enforced: fail-safe (unset `AGENT_COMMAND` skips, never fails a gate), sanitize (secret-shaped strings stripped from every payload before it reaches a prompt), bound (3 attempts with backoff, 15-minute wall clock, 1MB output cap, escalate on any limit), audit (append-only JSON lines per attempt with an exclusive file lock). Adds three gated agent workflows: `agent-issue-triage.yml` (labels and categorizes new issues; `issues: write` only), `agent-ci-investigator.yml` (reads sanitized failure summaries and PROPOSES a fix as a comment — propose-only, never applies, keeping `contents: write` exclusive to release.yml), and `agent-pr-reviewer.yml` (advisory comments only; never approves; flags `.github/`/`scripts/` diffs for mandatory human review). Every agent workflow is gated on an explicit repository variable so untrusted events never trigger an unconditional run, declares `timeout-minutes: 15`, and uploads its audit log as a 90-day artifact. Extends the governance audit with Check 7: agent workflows must declare a timeout, must be gated, and must never contain an approval command (the check scans executable lines only so documentation does not trip it). Adds `test/agent_dispatch_system_test.rb` (7 tests, 40 assertions) and extends `test/github_governance_system_test.rb` to 11 tests / 48 assertions. Inventory bumps to 119 system/contract tests. Batches 4-5 (release/deployment, autonomous operations) remain for future iterations.

## Iteration 198 — Cross-Pack v3 Integration (Rails and Node)

Adds the cross-pack manifest schema v3 (an additive superset of v2: `schema_version`, `pack:` envelope, per-skill v3 fields, and a `cross_pack:` section with companions, name-collision registry, and seam contracts) and the `rails-node-integration` seam skill owning the Rails side of the Rails ↔ Node backend boundary — integration-mode selection, generated contracts, cross-origin credentials, RFC 9457 problem+json errors, correlation IDs, and write authority. Ships a pinned `node-agent-skills` companion snapshot, the `rails-node-backend-seam` pattern, a "Rails and Node cross-stack routing" matrix section, two adversarial routing cases, a static-only seam evaluation with a benchmark fixture and reference, the RuboCop-clean `bin/cross-pack-verify` verifier (handles both manifest entry shapes), a stdlib-only MCP server (`bin/mcp-server`: list_skills, get_skill, route_prompt with language boosting, list_companions, route_cross_pack), a root `CLAUDE.md` for Claude Code sessions, and the `cross_pack_v3` + `mcp_server` system tests. Inventory rises to 104 skills, 453 patterns, 624 evaluation cases, and 118 system/contract tests; the public routing campaign grows to 47 cases × 3 repetitions.

## Iteration 199 — Ruby and Rails MCP Developer Tool Ecosystem

Adds a task-oriented reference for the external MCP servers that can give Ruby/Rails coding agents project structure, test/database feedback, console access, paused-process debugging, custom application-owned tools, and RubyGems/dependency workflows. It distinguishes the pack's own skill-routing MCP server from application/runtime MCP tools; records developer-tool versus Gemfile installation scope, transports, supported setup, compatibility notes, and task-based combinations; and adds least-privilege rules for shell execution, database access, debugger/console evaluation, network exposure, credentials, authorization, and untrusted tool output. The routing matrix and agent-workflow reference index point to the guide, as do the README and Claude Code integration guide. A registered system test protects the key distinctions and documentation links. Inventory remains 104 skills, 454 patterns, and 624 evaluation cases; system/contract tests rise from 120 to 121.

## Iteration 200 — MCP Permission Profiles and Server Preflight

Adds an explicit MCP permission policy and a health/availability preflight for Ruby/Rails coding-agent tools. `mcp/permissions.yml` classifies exact server/tool pairs into capabilities and defines inspect, test, debug, console, and maintenance profiles; unclassified tools, production, production access, and credential export fail closed. The stdlib `bin/mcp-preflight` reads the consuming MCP client's configuration, evaluates policy before starting a process or contacting a URL, requires explicit `--probe`, then performs modern `2026-07-28` discovery plus `tools/list` or falls back to the legacy `2025-11-25` initialize handshake over STDIO or same-endpoint HTTP; the separate legacy HTTP+SSE transport is unsupported. It reports transport and tool availability without invoking `tools/call`. Transport safeguards include command execution without a shell, minimal environment inheritance, bounded request/response handling, process-group cleanup, remote HTTPS verification, loopback-only plaintext HTTP, and explicit unsupported-auth reporting. A governance reference is integrated into agent-workflow, routing, README, and Claude Code documentation. The new preflight system test is registered in `bin/validate`. Inventory remains 104 skills, 454 patterns, and 624 evaluation cases; system/contract tests rise from 121 to 122. The local `--isolated` flag is an operator attestation, not proof of container/network/database isolation; the actual MCP host must enforce approval and authorization. The default Rails harness mapping treats `read_model`, `query_database`, and `read_log` as application-data access requiring approval. HTTPS probes also require destination DNS/IP and network-egress review; TLS alone does not establish destination trust. The STDIO/HTTP transports are split into independently testable components, and release construction plus verification explicitly include every runtime dependency.

## Iteration 201 — Inventory Guards, Test-Integrity Hardening and Review-Unit Selection

Corrects inventory claims that had drifted from the repository and makes them machine-checked. README, CLAUDE.md, PUBLISHING and the Rails coverage doc now state 454 implementation patterns, 624 evaluation cases, 123 system/contract tests, 47 routing cases × 3 repetitions = 141 decisions, and 29 Rails evaluations covering 273 cases; `audit_documentation_consistency.rb` computes each stated count from the repository and fails on drift, with the Iteration 46 completeness inventory relabelled a historical snapshot. The Rails benchmark registry declares `execution_model` for each fixture: all 29 are `plain_ruby_model` (Minitest contracts against Ruby seams that boot no Rails, Active Record or database), and `audit_benchmark_quality.rb` rejects a declaration that disagrees with the fixture's files. The Rails verifier's `tests` check now fails a workspace test that removes, edits or reorders an original fixture assertion, closing the path where an agent's own test reported green after weakening the contract; extending the test stays allowed and the end-to-end test shows the previous verifier accepting the weakened case. Only the Rails verifier consumes that check. A deterministic selector, `bin/skill-review-next`, chooses exactly one registered skill per review run, never-reviewed first, then content-changed, then oldest review, using per-skill content digests and a ledger that records only successful reviews; it calls no model and writes no ledger. Remaining items, including the `ci-agent` correction pipeline, Ollama Cloud review, real Rails application fixtures and multi-session campaigns, are recorded in `TODO.md` with their blockers.

## Iteration 202 — End-to-end pack review: 66 findings fixed

Executed the pack's first full end-to-end review and fixed all 66 findings it recorded (12 P1, 19 P2, 35 P3) across skill content and docs, the manifest, router contracts, MCP permission policy, the installer and release pipeline, the eval/benchmark harness, and CI; the review log with per-finding locations is `docs/E2E_REVIEW_2026-12.md`. Cross-pack seam `eval_cases` paths are now validated by `bin/cross-pack-verify`, whose standalone default-root resolution was also corrected (off-by-one found during clean-tree verification), and `reusable-ruby-ci.yml` covers Ruby 3.2, 3.3, and 3.4 after Ruby 3.2.9 was verified green locally. Inventory remains unchanged (104 skills, 454 patterns, 624 evaluation cases, 124 system/contract tests).

## Iteration 203 — RFC 0001 adopted: stack-pack surface, Phases 0-2

RFC 0001 (docs/rfc/0001-agentic-rails-pack.md) was merged as Phase 0, adopting the in-place evolution of the repository into agentic-rails-pack as a six-phase plan with per-phase gates. Phase 1 added the declarative Stack Pack surface (stack-pack/manifest.yml, api_version 1, stable pack id decoupled from the repository name) with a pack-side schema audit (closed key sets, YAML.safe_load, path resolution), a contract test, and docs/STACK_PACK_SCHEMA.md. Phase 2 added the SDK conformance self-check: bin/stack-pack-verify resolves the six proposed agentic-sdlc-kit SDK methods from the manifest — including getSkills() manifest/on-disk parity and MCP tool parity against the server TOOL_SPECS source — and the stack-pack-contract CI job runs it on every push/PR alongside the two-class conformance system test. System/contract tests rose 124 -> 126; skills, patterns, and evaluation cases are unchanged; Surface A remains byte-compatible. Phases 3 (Rails AI skills), 4 (staged evaluation), and 5 (the gated identity switch) remain.

## Iteration 204 — RFC 0001 Phase 3: the Rails AI operating-discipline skills

Added the three Rails AI skills of RFC 0001 Phase 3 through the standard new-skill path: rails-agents-md (the consuming repository's AGENTS.md as the single normative agent entry, per-tool files referencing rather than forking), acceptance-contracts (per-feature test-first acceptance whose green criteria change only through change-log entries, the project-side mirror of the pack's own anti-weakening guard), and cross-session-memory (bounded secret-free session-boundary state as an index of pointers, never a copy). Each ships a static-only contract eval under evals/agent-workflow/ (11 deterministic cases across the three files) pinning the failure modes: invented commands, criteria derived from the implementation, silent weakening, secret-shaped values, and chat-transcript carryover. Inventory rises to 107 skills and 635 evaluation cases; patterns and system/contract tests are unchanged, no companion name collisions exist, and Phase 4 (staged evaluation) plus the gated Phase 5 identity switch remain.

## Iteration 205 — RFC 0001 Phase 4: staged evaluation harness end to end

Added the staged evaluation family of RFC 0001 Phase 4: Stage 2 (staged-feature-contract) runs one vertical feature session on a Rails-shaped plain-Ruby fixture, and Stage 3 (staged-multi-ticket-contract) runs a three-ticket effort with one fresh session per ticket, each session seeded from the previous session's code and notes only — the fresh-session boundary is enforced by bin/staged-campaign, which aborts on any conversation artifact rather than grading it. scripts/verify_staged_eval.rb grades five checks, three of them the observed Stage-3 failure modes (acceptance contracts still green, production readiness, ADR respect); the modes also surface in the verifier metadata. The smoke recording set agent-recordings/staged-smoke-v1 (maintainer-model evidence, honestly disclosed) replays end to end green through the recorded-agent adapter seam — smoke is protocol evidence, never capability evidence — and test/staged_harness_system_test.rb pins the boundary, the firing assertions, and the green smoke run (system/contract tests 126 -> 127). Evaluation cases rise to 642; Phase 5, the gated identity switch, remains.

## Iteration 206 — RFC 0001 Phase 5: the identity switch, complete

Executed the gated identity switch of RFC 0001 with its precondition met (Phases 1-4 merged and stable) and its approval on record: the repository was renamed shubhamtaywade82/ruby-agent-skills -> shubhamtaywade82/agentic-rails-pack via the admin API, with every old URL (web, git, tags, release assets) verified to 301-redirect and the published v1.6.0 line still resolving. PR #138 switched the current-facing identity: URLs, future archive naming (agentic-rails-pack-vX.Y.Z.tar.gz), and display names, while the RUBY_AGENT_* environment protocol, the .ruby-agent-skills/ metadata directory, and every historical record stay unchanged; the affected pins (pack envelope, cross-pack routing result, stack-pack git home, release-archive naming) moved deliberately. Both companion packs re-pinned the same day — node-agent-skills (230 tests green) and react-agent-skills (39 tests green) — with node's router also discovering the pre-rename directory alias so existing checkouts keep working. RFC 0001 is complete: the repository is agentic-rails-pack, with the same git history and 107 skills, 454 patterns, 642 evaluation cases, and 127 system/contract tests.

## Iteration 207 — Stack pack: the kit `pack.yml` replaces the provisional manifest

Replaces the provisional `stack-pack/manifest.yml` with `stack-pack/agentic-rails-pack/pack.yml` in the agentic-sdlc-kit schema. The pack claims `agentic-rails` and supersedes the shipped `ruby-rails` pack, carrying its rails-flow-explorer code-intelligence contribution over. A local conformance mirror (`scripts/kit_stack_pack_conformance.rb`) and its system test replace the retired verifier and two manifest tests; CI adds a `kit-pack-conformance` job pinned to a kit commit. Details are in `CHANGELOG.md` under Iteration 207.

## Iteration 208 — Evidence-first skill extensions: architecture, service, clean-code and review rules

Extends five existing skills in place, with no new skill: `rails-architecture` gains an architecture-classification precedence and a change-cost test; `ruby-service-objects` gains over-engineering guardrails; `ruby-clean-code` gains a boundary-check versus silent-fallback rule and a corrected RuboCop rescue-style note; `ai-code-review` and `change-review` gain a smell-is-not-a-finding rule, a finding contract, and tech-lead review lenses in a reference file. Adds three eval files (six cases) and three routing cases. The evaluation inventory moves from 642 to 648 cases. Details are in `CHANGELOG.md` under Iteration 208.

## Iteration 209 — Rails application evaluation lane

Adds `bin/rails-app-eval`, a booted Rails 8.1 API fixture under `benchmarks/rails-app/`, four tickets, and a grader that checks the patch policy itself. Details are in `CHANGELOG.md` under Iteration 209.

## Iteration 210 — Bootable Rails Application Fixtures

Turns two Rails evaluation fixtures into bootable Rails 8.1.4.1 applications: `active-record-contract` and `authorization-contract`. Each has its own `Gemfile`, a frozen cross-platform `Gemfile.lock`, sqlite3 in-memory test configuration, and a fixed test-only `secret_key_base` (Rails 8.1 otherwise writes `tmp/local_secret.txt` into the fixture root and changes its digest). Both declare `execution_model: rails_application` and list `Gemfile`, `Gemfile.lock`, `config` and `test/test_helper.rb` in `support_paths`, which the verifier restores from the pristine fixture before grading. The plain-Ruby tests for these two are replaced rather than extended, because their doubles cannot exist against a database; evaluation ids are unchanged. The Rails verifier and `FixtureTestRun` run bundled fixtures under `bundle exec`, and `audit_benchmark_quality.rb` rejects a `rails_application` declaration that omits a support path or lists one that does not exist. `bin/rails-fixtures install` installs each bundle with `BUNDLE_FROZEN=true`. The default `bin/validate` gate stays hermetic: the controls suite runs `rails_application` fixtures only under `RUBY_AGENT_RAILS_FIXTURES=1`, and a `rails-fixtures` CI job runs that gate. The job pins Bundler 4.0.18 to match the fixture lockfiles, and it passed on GitHub Actions at `c798164d` (run 49111931385: 12 runs, 156 assertions, 0 failures). Verification: references pass every check and stubs fail functional, tests and contract checks for both fixtures; the gated controls run passes; `bin/validate` exits 0 on the clean tree before the push. The first full validation run failed on a documentation count that the coverage doc had not updated, which was corrected before the push. Open items, including the campaign id decision and the 27 remaining plain fixtures, are recorded in `TODO.md`.

## Iteration 211 — Messaging, distributed-systems, reliability, and transaction-isolation coverage recheck

Closes the TODO coverage recheck for the four areas without adding duplicate skills. `rails-event-driven-messaging`, `rails-distributed-systems`, `rails-reliability-engineering`, and `rails-database-engineering` (isolation-and-locking) retain routing ownership. Six existing evaluations gain references to already-registered patterns they exercise (`consumer-group-partitioning`, `broker-capacity`, `dead-letter-replay`, `event-schema-evolution`, `message-delivery-contract`, `transaction-boundary`, `distributed-service-boundary`), and a new static-only `distributed-lock-lease` evaluation (5 cases) covers the remaining `distributed-lock` pattern. Evaluation cases rise from 669 to 674. Details are in `CHANGELOG.md` under Iteration 211.

## Iteration 212 — Structured event reporting and tenant isolation review coverage

Closes the two remaining uncovered registered patterns with static-only contract evaluations: `evals/observability/structured-event-reporting.yml` (5 cases) and `evals/security/tenant-isolation-review.yml` (5 cases), both registered in `skill-manifest.yml`. The `rails-observability` reference table is consolidated from three accidental duplicates into one table naming `instrumentation-event` and `structured-event-reporting`, and `references/instrumentation.md` documents `Rails.event` rules. Evaluation files rise from 176 to 178; evaluation cases rise from 674 to 684. Details are in `CHANGELOG.md` under Iteration 212.
## Iteration 213 — Object design rules

Extends `ruby-oop`, `ruby-object-composition` and `ruby-tdd-refactoring` in place, with no new skill: collaborator knowledge, hook methods, roles instead of type checks, and what to assert per message. Adds four evaluation cases. The evaluation inventory moves from 684 to 688 cases. Details are in `CHANGELOG.md` under Iteration 213.

## Iteration 214 — Six remaining rails-adversarial fixtures (issue #94)

Adds the six remaining `rails-adversarial` fixtures from issue #94: unsafe migration, context/schema hallucination, RSpec isolation failure, STI/polymorphic boundary errors, replica/shard consistency, and agent context gate. Each fixture includes a visible Minitest contract, withheld production-condition test, naive negative control, reference solution, eval contract, and campaign/registry/manifest registration. Evaluation files rise from 182 to 188; evaluation cases rise from 688 to 700. Details are in `CHANGELOG.md` under Iteration 213.

## Iteration 215 — Version-aware Rails Minitest consumer evaluation

Iteration 215 completes the Minitest consumer reference and benchmark wiring under `rails-test-engineering`. It documents Minitest 5 versus Minitest 6 mock/stub packaging, adds a Minitest 6 consumer fixture/reference solution, extends the verifier and system-spec guard, and corrects the executable TDD example spec's lint issues. The pack's own implementation tests remain RSpec-only.

## Iteration 216 — Uploaded engineering-source coverage and agentic coding knowledge index

Adds a maintainer-facing knowledge index at `docs/AGENTIC_CODING_KNOWLEDGE_INDEX.md), linking the agentic coding guide, router, existing Ruby/Rails skills, design-pattern catalog, RSpec/Minitest handbooks, source maps, and validation commands. Extends `docs/SOURCE_COVERAGE.md` to map the newly uploaded Clean Ruby, object-design, design-pattern, refactoring, Active Record, Rails 6, and code-reasoning material to existing owners, with historical/version boundaries. Adds a README provenance entry point and clarifies the current repository identity in the book reference map. No skills, patterns, evaluations, manifest entries, or inventory counts are added; operational rules remain in their existing owners. Details are in `CHANGELOG.md` under Iteration 216.

## Iteration 217 — Ruby design-pattern selection skill

Adds `ruby-design-pattern` as the decision and restraint layer for Ruby/Rails design patterns. It maps the 22 GoF patterns from Alexander Shvets (2019) to the existing catalogue and Ruby/Rails-native mechanisms without duplicating pattern implementations. Registers the skill and routing, adds four routing cases, links the new skill from the engineering knowledge index and source-coverage map, and composes it into five existing design-pattern evaluations, including the no-pattern case. Current inventory is 100 skills, 430 implementation patterns, 704 evaluation cases, and 135 system/contract tests. Public routing grows to 55 cases × 3 repetitions = 165 decisions. Details are in `CHANGELOG.md` under Iteration 218.
## Iteration 218 — Enforce shrink-only RuboCop baseline

Adds a pack-specific CI check that compares `.rubocop_todo.yml` with the pull-request or push base commit and rejects added YAML configuration lines, including one-for-one replacements. Comment-only edits and removal of existing exclusions remain allowed. Adds six focused RSpec examples and updates the current dedicated system/contract test inventory from 134 to 135. The downstream reusable Rails workflow is not changed. Details are in `CHANGELOG.md` under Iteration 218.

