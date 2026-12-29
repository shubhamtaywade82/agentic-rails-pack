## Iteration 218 — Enforce shrink-only RuboCop baseline

- Adds `scripts/audit_rubocop_todo_ratchet.rb`, a fail-closed Git-diff audit that rejects added non-comment configuration lines in `.rubocop_todo.yml`; one-for-one exclusion replacements are blocked, while comments and removals are allowed.
- Adds focused RSpec system coverage for unchanged, shrinking, expanding, replacement, comment-only, and unavailable-base scenarios. Registers the new system spec through the existing full `bundle exec rspec` validation path and updates the current test inventory from 134 to 135.
- Wires the audit into the pack-specific Validate workflow using the pull-request base SHA or previous push SHA and full Git history. The reusable downstream Rails workflow remains unchanged.
- Verification: focused tests are authored first; final execution and regression status are determined by the PR's Validate workflow. No local test result is claimed.

## Iteration 217 — Ruby design-pattern selection skill

- Adds `ruby-design-pattern` as the Ruby/Rails pattern-selection and pattern-restraint skill. It owns problem-first selection, repository inspection, GoF pattern comparison, framework-native alternatives, explicit collaborator contracts, and the valid choice to use no pattern.
- Adds a progressive-disclosure reference mapping all 22 GoF patterns from Alexander Shvets, *Dive Into Design Patterns* (2019), to the existing Ruby/Rails pattern catalogue or native language/framework mechanisms. It does not duplicate the implementation catalogue or claim the book prescribes Rails architecture.
- Registers the skill in `skill-manifest.yml`, adds design-pattern routing and four routing cases, updates source-coverage and engineering-knowledge indexes, and composes it into existing Strategy, Factory, Adapter, Composition, and negative pattern-restraint evaluation cases.
- Reconciles current-facing inventory and public routing campaign documentation: 100 skills, 430 implementation patterns, 704 evaluation cases, 134 system/contract tests, and 55 public routing cases × 3 repetitions = 165 routing decisions.
- Verification: skill, pattern, and evaluation validators passed in the Ruby 3.2–3.4 CI jobs. The first CI pass then failed only the documentation consistency audit because current-facing inventory and routing counts had not yet been synchronized; this iteration updates those counts. Full PR validation remains the completion gate.

## Iteration 216 — Uploaded engineering-source coverage and agentic coding knowledge index

- Adds `docs/AGENTIC_CODING_KNOWLEDGE_INDEX.md` as a maintainer navigation layer for the agentic coding guide, skill router, Ruby/Rails domain skills, pattern catalog, test handbooks, source maps, and validation entry points. It does not create a duplicate skill or competing operational rulebook.
- Extends `docs/SOURCE_COVERAGE.md` with mappings for the uploaded Clean Ruby, Design Patterns in Ruby, Dive Into Design Patterns, Dive Into Refactoring, Pro Active Record, Learn Rails 6, and code-reasoning/benchmark sources to their existing skill, pattern, test, and evaluation owners. Java examples and historical Rails/Active Record material are explicitly marked as conceptual/version-bounded.
- Adds an engineering knowledge provenance entry point to README and aligns the book reference map's current-facing identity with `agentic-rails-pack`, retaining historical names only as historical references.
- Advances the current milestone in `docs/ITERATIONS.md`. No skill, pattern, evaluation, manifest entry, or inventory count is added in this iteration.
- Verification status: GitHub file writes and targeted content read-backs completed. The local `bin/validate` gate and repository test suite have not been run in this GitHub-only editing session.

## Iteration 215 — Version-aware Rails Minitest consumer evaluation

- Complete the existing Minitest consumer reference/evaluation wiring under `rails-test-engineering`; no duplicate skill or framework suite is introduced.
- The Minitest reference now distinguishes Minitest 5's bundled `minitest/mock` from Minitest 6's separate `minitest-mock` package, documents removed legacy APIs, and keeps optional doubles support test-only.
- Complete `minitest-lifecycle-contract` benchmark coverage: add a Minitest 6 fixture and reference solution, register it in the fixture catalog and campaign, and teach `scripts/verify_test_engineering_eval.rb` to verify the Rails test base, discovery, independent expected values, `assert_raises`, mock verification, scoped stub restoration, and dependency scope.
- Extend `spec/test_engineering_system_spec.rb` to pin the Minitest reference and execute the Minitest evaluation reference/scope checks. Fix the existing TDD example system spec's RuboCop offenses.
- Verification is delegated to the Ruby 3.2–3.4 CI matrix; the PR remains unmerged until all repository validation jobs pass.

## Iteration 214 — Six remaining rails-adversarial fixtures (issue #94)

- Closes the issue #94 behavioral-evaluation expansion by adding the six remaining `rails-adversarial` fixtures: unsafe migration, context/schema hallucination, RSpec isolation failure, STI/polymorphic boundary errors, replica/shard consistency, and agent context gate.
- Each fixture ships a visible Minitest contract, withheld production-condition test, naive negative control, reference solution, eval contract, registry/campaign/manifest registration, and count updates. Positive references pass every verifier check; naive controls pass visible tests and fail the withheld tests.
- Evaluation files rise from 182 to 188; evaluation cases rise from 688 to 700. The adversarial fixture family now has 15 fixtures.
- Verification: `scripts/verify_rails_adversarial_eval.rb` through the system spec (7 examples, 0 failures), plus `validate_evals.rb`, `audit_corpus_quality.rb`, `audit_benchmark_quality.rb`, `audit_skill_routing.rb`, `audit_documentation_consistency.rb`, and `audit_repository_completeness.rb`.

## Iteration 213 — Object design rules

- `ruby-oop` gains collaborator-knowledge rules (Law of Demeter, with fluent chains and data traversal exempt) and Template Method hook rules.
- `ruby-object-composition` gains role-over-type-check rules, with one contract test shared by every player and its doubles.
- `ruby-tdd-refactoring` says what to assert for each kind of message and how to share a role contract. The rule to double only at system boundaries is unchanged.
- Four evaluation cases under `evals/object-design/`, one of which requires a fluent chain to be left unchanged. The evaluation inventory moves from 684 to 688 cases. A new `object-design` campaign (fixtures and reference solutions under `benchmarks/object-design/`) grades them with the design-pattern verifier, which now takes its registry from the evaluation category. One run by helper agents, outside the repository adapter lane and with results not committed, passed 12 of 12 with the skills and 12 of 12 without them, so no lift is shown.
- The source maps add *Practical Object-Oriented Design*; the rules and examples are written for this repository.
- `spec/object_design_rules_skill_spec.rb` pins the rules. It checks text and registration, not agent behavior.

## Iteration 212 — Structured event reporting and tenant isolation review coverage

- Closed the two remaining uncovered registered patterns without adding duplicate skills or patterns.
- Added static-only contract evaluations `evals/observability/structured-event-reporting.yml` (5 cases, `Rails.event` on Rails >= 8.1) and `evals/security/tenant-isolation-review.yml` (5 cases, tenant isolation across request, persistence, jobs, cache, admin, and export paths), registered in `skill-manifest.yml`. Evaluation files rise from 176 to 178; evaluation cases rise from 674 to 684.
- Consolidated the accidentally triplicated `## References` table in `skills/rails-observability/SKILL.md` into one table naming `instrumentation-event` and `structured-event-reporting`, and documented `Rails.event` rules in `references/instrumentation.md`.
- Updated README, CLAUDE.md, and docs/IMPLEMENTATION_HANDOFF.md inventory counts and the `TODO.md` recheck note.
- Verification: `validate_evals.rb`, `validate_skills.rb`, `audit_corpus_quality.rb`, `audit_benchmark_quality.rb`, `audit_skill_routing.rb`, `audit_documentation_consistency.rb`, `audit_repository_completeness.rb`, and `audit_release_readiness.rb` pass; `bin/validate` exits 0 on the clean tree before the push.

## Iteration 211 — Messaging, distributed-systems, reliability, and transaction-isolation coverage recheck

- Rechecked the four owning areas against the owning skills and patterns. Routing ownership is clear (`rails-event-driven-messaging`, `rails-distributed-systems`, `rails-reliability-engineering`, and `rails-database-engineering`'s isolation-and-locking reference); no duplicate skills were created.
- Added missing pattern references to six existing evaluations they already exercise: `ordering-and-consumer-capacity` (`consumer-group-partitioning`, `broker-capacity`), `retry-dead-letter-replay` (`dead-letter-replay`), `event-envelope-compatibility` (`event-schema-evolution`), `consumer-idempotency-and-acknowledgement` (`message-delivery-contract`), `outbox-atomicity` (`transaction-boundary`), and `saga-compensation` (`distributed-service-boundary`).
- Added one static-only contract evaluation, `evals/distributed-systems/distributed-lock-lease.yml` (5 cases), covering the `distributed-lock` pattern, and registered it in `skill-manifest.yml`. Evaluation cases rise from 669 to 674.
- Adjacent patterns outside the four areas (`structured-event-reporting` in observability and `tenant-isolation-review` in security) remain owned by their skills and are not referenced by a dedicated evaluation; they are left as future evaluation candidates.
- Verification: `validate_evals.rb`, `audit_corpus_quality.rb`, `audit_benchmark_quality.rb`, `audit_skill_routing.rb`, and `audit_documentation_consistency.rb` pass; the `TODO.md` recheck item is closed.

## Iteration 210 — Bootable Rails Application Fixtures

- Make `active-record-contract` and `authorization-contract` bootable Rails 8.1.4.1 applications with sqlite3, each under its own `Gemfile` and frozen, cross-platform `Gemfile.lock`. Their claims now run against real Active Record: relation composition, pluck projection, after-commit delivery on rollback, bounded batch SQL, destroy callbacks versus delete, and tenant-scoped collection and lookup. The original plain-Ruby tests are replaced, not extended, because their doubles cannot exist against a database. Evaluation ids are unchanged; the registry's required, forbidden and contract patterns are rewritten to match the bootable contracts. Both registry entries declare `execution_model: rails_application`.
- Harness: `FixtureTestRun` restores `support_paths` (the Gemfile, lockfile, `config/` and test helper) from the pristine fixture, refuses absolute, empty and `..` paths, and runs bundled fixtures under `bundle exec` with the fixture's own `BUNDLE_GEMFILE`. Plain fixtures keep the bare `ruby` command. The Rails verifier and its `tests` check share one `FixtureTestRun.execute` path. `FixtureRegistry` gains `execution_model` (inheriting the registry default) and `support_paths`.
- `scripts/audit_benchmark_quality.rb` requires every `rails_application` fixture to list `Gemfile`, `Gemfile.lock` and `config` in `support_paths`, and rejects a listed path that does not exist.
- `bin/rails-fixtures install` installs each bootable bundle with `BUNDLE_FROZEN=true`, so a missing or stale lockfile fails instead of resolving different gems.
- The default `bin/validate` gate stays hermetic: the controls suite skips `rails_application` fixtures unless `RUBY_AGENT_RAILS_FIXTURES=1`, and a gate test names the skip in the output. The verifier-weakening and execution-model negative tests now use `validations-contract`, which remains plain, so the default gate keeps verifier coverage.
- `.github/workflows/validate.yml` gains a `rails-fixtures` job that installs the bundles and runs the controls with the gate enabled. The job pins Bundler 4.0.18 to match the fixture lockfiles and fails if either lockfile records another version. It passed on GitHub Actions at `c798164d` (run 49111931385): 12 runs, 156 assertions, 0 failures, 0 errors, 0 skips.
- `docs/RAILS_BENCHMARK_COVERAGE.md` states 27 plain-Ruby models and two bootable applications, which the documentation audit computes from the registry.
- Defects found and fixed during this iteration: `bin/rails-fixtures` reported a successful install as a failure (`puts` returned `nil`); the first `bin/validate` run on this iteration failed on the coverage-doc count, and the count was corrected before the push.
- Rails 8.1 writes `tmp/local_secret.txt` into a fixture root when `secret_key_base` is unset, which would change the registry digest on each run. Both fixtures set a fixed test-only `secret_key_base`.
- Verification: `bin/validate` exits 0 on the clean tree before each push; the gated controls run exits 0 with 0 failures and 0 skips; the verifier grades the reference as passing all checks and the stub as failing functional, tests and contract for both fixtures.
## Iteration 209 — Rails application evaluation lane

Adds a graded lane that runs coding-agent changes against a bootable Rails 8.1 API fixture instead of a plain Ruby model.

- `benchmarks/rails-app/fixture/`: a minimal sqlite, API-only application with a Projects and Tasks domain. It ships no `config/master.key` or encrypted credentials.
- Four tickets (`benchmarks/rails-app/tickets/T1.yml`–`T4.yml`): list projects, validations, `Project#archive!`, and a CSV export that the prompt forbids from creating a service object. Each has a hidden acceptance test and a reference patch.
- `lib/ruby_agent_skills/rails_app_eval.rb` and `bin/rails-app-eval`: the grader checks the patch policy itself (reserved paths, forbidden new files, paths inside the fixture), applies the patch with `git apply` to a fresh copy, and requires the fixture's test run to execute at least one test with no failures or errors.
- Lane A (`reference`) is the control lane. The untouched fixture fails every ticket, the reference patches pass, and the T4 mutant (which adds `app/services/`) passes the acceptance test but is refused by the policy.
- Lane B (`recorded DIR`) grades stored patches. A missing patch is `not_run`, never a pass.
- Lane C (live agent) is not implemented; no command here invokes an agent.
- `test/rails_app_eval_system_test.rb` runs the policy, the registry and patch-application checks in `bin/validate`. The booted reference lane runs only when `RAILS_APP_EVAL_BOOT=1` is set.

Found and fixed during the first booted run: the T4 reference used `respond_to` in an `ActionController::API` controller without `ActionController::MimeResponds`. The acceptance test caught it; the test was not changed.

Not verified in this iteration: the live lane, the `--app PATH` option from the plan, and any model-backed run. The fixture is a single design; its tickets are this lane's own, not an external benchmark.

## Iteration 208 — Evidence-first skill extensions: architecture, service, clean-code and review rules

Extends five existing skills in place. No skill is added or renamed.

- `rails-architecture`: a classification of local, boundary and structural changes; a precedence order (ADR, local pattern, Rails convention, least complex reversible option, ask); and a change-cost test that counts the files a realistic next variant would touch.
- `ruby-service-objects`: over-engineering guardrails (single-method behavior stays on the model, pass-through wrappers, noun-named collections, duplicated validations) and an extraction test: the caller must lose a decision, not just lines.
- `ruby-clean-code`: a boundary-check versus redundant-hedging rule, with judgement smells (`rescue; nil`, silent defaults on required settings) and the legitimate forms. The RuboCop note is corrected: `Style/RescueStandardError` defaults to `explicit`, which flags a bare `rescue` and does not flag `rescue StandardError`. Checked against the RuboCop cops_style docs (latest, RuboCop 1.93 at the time of the check). RuboCop was not run locally.
- `ai-code-review` and `change-review`: a "smell is not a finding" rule; a seven-field finding contract (axis, severity, location, trigger, impact, basis, verification status); a rule to check dynamic dispatch before calling code dead; and eight tech-lead lenses in `skills/ai-code-review/references/tech-lead-lenses.md`, each with its non-findings.
- Eval: three files (`change-review-smell-not-finding`, `service-object-over-engineering`, `defensive-fallback-is-defect-candidate`), six cases, all `coverage: static-only`. The evaluation inventory moves from 642 to 648 cases.
- Routing: three adversarial cases in `router/ROUTING_CASES.yml` (single-method behavior versus service; smell review versus defect finding; boundary check versus silent fallback).

Not verified in this iteration: the eval cases were not executed against a model or the benchmark campaign; they are contract-level cases. The original plan named the Rails request lifecycle and a skill-quality loop; those are deferred (see docs/roadmap/ECOSYSTEM-BACKLOG.md when it lands in the kit repo).

## Iteration 207 — Stack pack: the kit's `pack.yml` replaces the provisional manifest

- The stack pack now uses the agentic-sdlc-kit schema: `stack-pack/agentic-rails-pack/pack.yml`. The kit's loader admits it. The directory name must equal the id (`agentic-rails-pack`), which is why the file no longer sits directly under `stack-pack/`.
- The pack claims the stack `agentic-rails` and **supersedes the shipped `ruby-rails` pack**. Where its detection holds (`config/application.rb` and `Gemfile`), `ruby-rails`' claim is removed. Its `codeIntelligence` contribution (rails-flow-explorer) is carried over, so superseding does not drop the integration.
- Test command is `bundle exec rspec` when `.rspec` is present, otherwise `bin/rails test`. Lint is `bundle exec rubocop` when `.rubocop.yml` is present.
- Retired: `stack-pack/manifest.yml` (api_version 1), `bin/stack-pack-verify`, `scripts/audit_stack_pack_manifest.rb`, and their two system tests. The six-method SDK proposal in the old schema was not implemented by the kit; the kit's loader is the interface now.
- New: `scripts/kit_stack_pack_conformance.rb` mirrors the kit's strict shape locally (unknown keys, id-to-directory rule, detection and `when` references, supersedes self-reference, argv shape, retired-file refusal). `test/kit_stack_pack_conformance_system_test.rb` covers each refusal. The kit's loader remains the authority.
- CI: `stack-pack-contract` runs the local mirror. New `kit-pack-conformance` job builds the kit at a pinned commit (`KIT_REF`) and runs `kit packs install` on the pack.
- Scanner policy is deliberately not in the pack. The kit's schema has no scanner field; scanner defaults are kit data.
- `docs/STACK_PACK_SCHEMA.md` rewritten to describe the kit format. RFC 0001 is kept as history.

Verified in this iteration: `bin/validate` was green before the change (exit 0). Afterwards the conformance test and the mirror pass, and the kit's loader admits the pack and resolves `ruby-rails` as suppressed in a Rails-shaped project. The `kit-pack-conformance` job has not run on GitHub.

## Iteration 206 — RFC 0001 Phase 5: the identity switch, complete

- Executed the gated Phase 5 with its precondition met (Phases 1-4 merged and stable, 11/11 CI green on each) and its approval on record (the maintainer's original directive naming the rename): the repository was renamed **shubhamtaywade82/ruby-agent-skills -> shubhamtaywade82/agentic-rails-pack** through the admin API. Verified: every old URL (web, git, API, tags, release assets) 301-redirects to the new slug; the published v1.6.0 tag, archives, and SHA256SUMS keep resolving.
- The identity PR (PR #138) updated the current-facing references: clone/quick-start/registry URLs (README, CLAUDE.md, the pack-envelope homepage, stack-pack distribution.git, bin/install REPO, docs), future archive naming (`agentic-rails-pack-vX.Y.Z.tar.gz` from the next release on, with the documentation-consistency audit accepting either archive prefix for the canonical v1.6.0 release), and display names (manifest name/pack.name, MCP registration example, dispatch prompts, routing prose). Deliberately unchanged: the RUBY_AGENT_* environment protocol, the `.ruby-agent-skills/` installed-metadata directory (upgrade compatibility), synthetic test fixture names, and every historical record. Pins updated deliberately per repo convention: the pack-envelope name, the cross-pack routing result, the stack-pack distribution git home, and the archive naming in the release tests.
- Companion re-pins executed in both sibling packs the same day: `node-agent-skills` (230 tests green) and `react-agent-skills` (39 tests green) updated their cross_pack.companions[] pack name and repo URL to the new identity, with pinned_ref staying at the immutable pinned tags; node's cross-pack router additionally discovers the pre-rename directory alias `ruby-agent-skills` so existing checkouts keep auto-discovering the renamed pack.
- The RFC 0001 evolution is complete: one repository, the same git history, two consumption surfaces (Agent Skills + SDLC Stack Pack), the Rails AI operating disciplines as skills, staged evaluation with fresh sessions, and the identity it was heading toward all along. Inventory at close: 107 skills, 454 patterns, 642 evaluation cases, 127 system/contract tests.

## Iteration 205 — RFC 0001 Phase 4: staged evaluation harness end to end

- Added the LeMans-style staged evaluation family (RFC 0001 §5.6.5): Stage 2 `staged-feature-contract` (one vertical feature session on a Rails-shaped plain-Ruby fixture) and Stage 3 `staged-multi-ticket-contract` (a three-ticket effort, **one fresh session per ticket**, each session seeded from the previous session's code and notes only — never conversation). Public evals under `evals/staged/` (7 deterministic cases; campaign-covered, not static-only), fixtures and references under `benchmarks/staged/` following the standard registry/audit layout.
- `bin/staged-campaign` — the staged harness: per-ticket session seeding, per-ticket recorded-agent replay through the existing adapter protocol (fingerprint-verified), and a fail-closed fresh-session boundary — a workspace that carries or produces conversation/transcript artifacts aborts the campaign before grading. The boundary is a harness property, not agent goodwill.
- `scripts/verify_staged_eval.rb` — the staged verifier grading five checks; three encode the observed Stage-3 failure modes: acceptance contracts still green (AC rows + proof-tests + suite), production readiness (reversible migrations, rollback-safe gate, instrumented money path), and ADR respect (integer cents, no float conversions). The failure modes also surface in the verifier's result metadata.
- `agent-recordings/staged-smoke-v1/` — the smoke recording set (one Stage-2 session, three Stage-3 sessions, baseline configuration), maintainer-model evidence by construction with the same honest disclosure as `recorded-model-campaign-v1`: it validates the protocol end to end and is NOT a capability measurement. `ruby bin/staged-campaign --recordings staged-smoke-v1` runs green: both evaluations pass all five checks.
- `test/staged_harness_system_test.rb` — integrity tests (registered in `bin/validate`, system/contract tests 126 → 127): the fresh-session boundary aborts on conversation carryover; the Stage-3 assertions fire on a weakened proof-test and on a float regression; the smoke campaign runs end to end; campaign and recording set are registered. `docs/STAGED_EVALUATION.md` documents the protocol and the smoke-≠-capability rule.
- Counts: evaluation cases 635 → 642; skills (107), patterns (454) unchanged; no companion changes. Phase 5 (the gated identity switch) remains the only unexecuted phase, by design.

## Iteration 204 — RFC 0001 Phase 3: the Rails AI operating-discipline skills

- Added three skills from the Rails AI operating disciplines (rubyonrails.org/ai) as RFC 0001 Phase 3, each registered through the standard new-skill path (SKILL.md, skill-manifest entry under the matching family, routing-matrix row, static-only contract eval under evals/agent-workflow/):
  - `rails-agents-md` (meta family): establish and maintain the consuming repository's `AGENTS.md` as the single normative agent entry — operating sequence, verification commands copied from CI reality, architecture-decision index, evidence-backed conventions — with per-tool files (`CLAUDE.md`, `.cursorrules`) referencing it instead of forking it; explicitly distinct from this pack's own root `AGENTS.md`.
  - `acceptance-contracts` (planning family): per-feature, test-first acceptance contracts with id/criterion/seam/owner/status; green criteria change only through an explicit change-log entry; weakening is defined (seam moved down, edge case dropped, exact value loosened); the project-side mirror of this pack's own `test/fixture_verifier_weakening_test.rb` discipline.
  - `cross-session-memory` (meta family): bounded, secret-free, git-tracked memory for multi-session efforts — decision index, acceptance-contract index, open questions, verification commands; point-not-copy; no chat carryover; write at session boundaries; prunes when work closes.
- Three eval files (`rails-agents-md-contract`, `acceptance-contracts-contract`, `cross-session-memory-contract`; 11 deterministic cases, `coverage: static-only`) pin the anti-patterns: invented verification commands, criteria written from the implementation, silent weakening, secret-shaped values in tracked files, chat-transcript carryover.
- Counts: skills 104 -> 107; evaluation cases 624 -> 635; patterns (454) and system/contract tests (126) unchanged. No name collisions with the companion packs (`rails-agents-md`, `acceptance-contracts`, `cross-session-memory` appear in neither companion snapshot), so no snapshot refresh was needed.

## Iteration 203 — RFC 0001 adopted: stack-pack surface, Phases 0-2

- Phase 0 (PR #132): `docs/rfc/0001-agentic-rails-pack.md` merged — the repository evolves **in place** into `agentic-rails-pack` per a six-phase plan (RFC, manifest, SDK conformance, Rails AI skills, staged evaluation, gated identity switch), with binding rules per phase: one phase = one PR, TDD test-first, never weaken an existing test/validator/fixture, `bin/validate` + the Ruby 3.2/3.3/3.4 matrix green before merge, and the repository rename gated as Phase 5 alone. Two consumption surfaces from one corpus: the unchanged Agent Skills surface (A) and the new declarative SDLC Stack Pack surface (B) consumed by `agentic-sdlc-kit`.
- Phase 1 (PR #133): `stack-pack/manifest.yml` (api_version 1, stable pack id `agentic-rails-pack` decoupled from the repository name), enforced by `scripts/audit_stack_pack_manifest.rb` (closed key sets; unknown keys are errors) and `test/stack_pack_manifest_system_test.rb`, documented in `docs/STACK_PACK_SCHEMA.md`; wired into `bin/validate`. System/contract tests 124 -> 125.
- Phase 2 (PR #134): the SDK conformance self-check — `bin/stack-pack-verify` (top-level procedural Ruby, executable bit per the bin/install P3-24 precedent) resolves the six proposed SDK methods (detect / contributeProfile / resolveCommands / getRules / getSkills / getVerificationChecks) from the manifest with skills manifest/on-disk parity and MCP tool parity against the server TOOL_SPECS surface; `test/stack_pack_sdk_conformance_system_test.rb` (two classes, 16 runs) contracts the same resolution plus the fail-closed CLI behavior; the `stack-pack-contract` job runs the self-check in CI on every push/PR. System/contract tests 125 -> 126.
- Two RuboCop hardening commits on the Phase 2 branch (56 then 14 offenses) fixed by restructuring to repository conventions (top-level procedural CLI, two-class test split, preferred predicate/operator assert forms) — no cop widened, no existing test weakened.
- Inventory: skills (104), patterns (454), and evaluation cases (624) unchanged; dedicated system/contract tests 124 -> 126 across the two phases. Surface A (bin/install, npx skills, MCP server, verifier, doctor) byte-compatible throughout.

## Iteration 202 — End-to-end pack review: 66 findings fixed

- Recorded the full end-to-end pack review in `docs/E2E_REVIEW_2026-12.md`: 66 findings (12 P1, 19 P2, 35 P3), with baseline integrity re-verified before findings — 104 skills ↔ 104 manifest entries, frontmatter uniform, 124 system tests registered, 47×3 routing decisions, 318 pattern refs.
- P1 content: `rails-action-mailbox` uses `mail.from.first` (`Mail::Message#from` returns an Array); `rails-node-integration` maps `ActiveModel::Error` objects (`error.attribute`/`error.message`) and returns a single permitted hash via `params.expect(refund: [:amount_cents, :reason])` with the Node request-body example matched; the reconciliation invariant job appends `.size` to the grouped `count`.
- P1 packaging: `bin/install` `TOOL_PATHS` and `build_release_archive.rb` `SHIPPED_PATHS` now ship `lib/ruby_agent_skills/skill_pack.rb` (an installed `skill-pack-compatibility` raised `LoadError`); the `bin/install` tree entry mode also moved 100644 → 100755, contents unchanged (P3-24).
- P1 manifest/router: `cross_pack.seam_contracts` rails-to-react-client `eval_cases` now points at the registered `rails-react-integration-contract.yml`; `bin/cross-pack-verify` validates seam `eval_cases` paths; `ROUTING.md` names corrected (`rails-data-modeling`, `ruby-tdd-refactoring`). Clean-tree verification also exposed and fixed a pre-existing `bin/cross-pack-verify` default-root off-by-one (`"../.."` → `".."`) that broke the standalone invocation documented in CLAUDE.md.
- P1/P2 docs: dead references removed (`bin/test`, `INTEGRATION_LAYER.md`, `capture-companion-snapshot.rb`, `mcp-smoke.jsonl`); companion count corrected to two; react seam named `react-rails-integration`; install-order collision resolution stated (react wins); routing matrix counts 116→118.
- P2 skills content: bigdecimal Float-precision attribution corrected (removal landed in 3.2.3, GH-314); runtime-compatibility version-gate example made coherent (floor 2.6, gate 2.7, reachable fallback); ledger sign convention reframed as +/- against the account's tracked balance; release-engineering activation rule no longer self-contradicting.
- P2 TODO/CHANGELOG bookkeeping: TODO heading Iteration 187→201, test count 123→124, `rfe_*` classification corrected (eleven read-only + approval-gated `filesystem_write` refresh); the two system tests that landed unrecorded after Iteration 201 are now recorded (`test/rails_flow_explorer_rfe_mcp_system_test.rb`, `test/ruby_rails_mcp_companion_ecosystem_system_test.rb`; the 121→122→124 step is now traceable).
- P2 MCP policy: read-side `capability_aliases` are resolved by `Policy` conjunctively (fail-closed) when no profile references the alias directly — `playwright.navigate` is allowed exactly under profiles covering `metadata_read`+`source_read`; profile-referenced aliases (`database_admin_write`, `browser_automation_write`, `version_control_write`, `external_context_fetch`) keep opaque behavior; policy tests added to the existing suite.
- P2/P3 harness: `agent_dispatch` gains a per-attempt wall-clock timeout with process-group kill and signal-exit failure reporting (128+sig, also in `adapters/command_agent.rb`); `eval_runner` drains pipes concurrently, guards non-mapping eval YAML, and drops a dead rescue; `framework_drift_audit` tolerates malformed entries; `change_verifier` is nil-safe for signal-killed checks; `json_line_reader` loops instead of recursing.
- P3 harness/CLI: `mcp_server` drops a dead branch and parses block-form triggers; `bin/eval` parses options before the packet id; `skill-pack-verify` reports tool-integrity failures through the formatted error path; `validate_skills` uses `YAML.safe_load`; `audit_release_readiness` reports unreadable docs.
- P3 polish: duplicated compose lines, self-references and boilerplate endings removed across 10+ skills; `frozen_string_literal` magic comments added to file-shaped examples; endless-method spacing; `git grep` operand; `:warn/:raise/:notify` symbols.
- P3 docs/infra: release-engineering deduplicated with true retired-skill provenance (rails-deployment, rails-activerecord, rails-controllers, rails-views, rails-testing); `docs/PUBLISHING.md` fence fixed; MCP guides note the `rfe_refresh_graph` exception and external-context fetches in `--isolated` lists; `security.yml` cron comment corrected to 01:30 IST.
- P3 CI coverage: `reusable-ruby-ci.yml` gains a ruby-version matrix ["3.2", "3.3", "3.4"] after Ruby 3.2.9 was verified green locally (source-built), closing the “MRI 3.2+ advertised but only 3.3 tested” gap.
- Execution note: the Ruby suites were run locally with portable/built Rubies (3.2.9/3.3.8/3.4.6); a clean-tree full `bin/validate` run is included in this iteration's verification. RuboCop: no new offenses on touched files.
- No new skills, patterns, or evaluation cases; inventory unchanged (104/454/624/124).

## Iteration 201 — Inventory Guards, Test-Integrity Hardening and Review-Unit Selection

- Correct stale inventory counts in `README.md`, `CLAUDE.md`, `docs/PUBLISHING.md`, and `docs/RAILS_BENCHMARK_COVERAGE.md`: 454 implementation patterns (README had 450, PUBLISHING had 446), 624 evaluation cases (README had 557), 123 system/contract tests (CLAUDE.md had 120), 47 routing cases × 3 repetitions = 141 decisions (PUBLISHING had 33 × 3 = 99), and 29 Rails evaluations covering 273 cases (the coverage doc had 28 and 268). The Iteration 46 repository completeness inventory is relabelled a historical snapshot.
- `scripts/audit_documentation_consistency.rb` computes each inventory claim in current-facing documents from the repository and fails when a stated count differs or is absent. Historical records are excluded. Negative cases for stale pattern, Rails, and routing counts are in `test/documentation_consistency_system_test.rb`.
- Declare `execution_model` in `benchmarks/rails/fixtures.yml`. All 29 Rails fixtures are `plain_ruby_model`: Minitest contracts against Ruby implementation seams that boot neither Rails, Active Record, Active Support, nor a database. `scripts/audit_benchmark_quality.rb` rejects a declaration that disagrees with the fixture files, and `docs/RAILS_BENCHMARK_COVERAGE.md` states the scope. No real Rails application fixture is added.
- The Rails verifier's `tests` check fails when the agent-editable fixture test removes, edits, or reorders an original line; extending the file remains allowed. `FixtureTestRun.preserves_pristine?` and `test_weakened` implement the check. `test/fixture_test_run_test.rb` shows the end-to-end effect: before this change, a workspace test that replaced an original assertion passed the whole Rails verifier. Only the Rails verifier consumes the check; seven other verifiers that use `FixtureTestRun` are unchanged.
- Add `lib/ruby_agent_skills/skill_review_queue.rb` and `bin/skill-review-next`: a deterministic selector that chooses exactly one registered skill per run, in the order never-reviewed, content-changed, then oldest review, using a per-skill content digest and a ledger of successful reviews. It never calls a model and never writes a ledger. Ledger validation and a record-after-verification helper are included; finding classification and CI persistence are not.
- Record the review-proposal backlog in `TODO.md` with each item's status. Items blocked on `ci-agent`, Ollama Cloud credentials, or the owner's data-sharing decision are listed as blocked, not as done.
- Add positive framework records to `framework-drift.yml` under `introduced:`: Rails `generates_token_for` (7.1), strict locals (7.1), `params.expect` (8.0), `ActiveJob::Continuable` (8.1), `Rails.event` (8.1), `credentials:fetch` (8.1), and Ruby `Data` (3.2). Each cites an official release-notes or announcement section that was read before the record was written. `scripts/audit_framework_drift.rb` rejects a pattern whose declared floor is below an introduced API it uses. Thirteen Rails patterns and six Ruby patterns now declare a `compatibility` floor for the APIs their code uses; the three existing Rails 8.1 declarations are unchanged.
- Fix `patterns/rails/transactional-job-enqueue.md`. Its example set `config.active_job.enqueue_after_transaction_commit`, which Rails 8.1 removed; the 8.1 railtie ignores it, so enqueue falls back to immediate with no warning. The example now uses the per-job boolean (Rails 8.0+), and its floor is `>= 7.2` because the 7.2 form is `:always`.
- Tighten `scripts/verify_active_job_eval.rb` for the transactional-enqueue evaluation. It now requires the per-job setting and fails the removed `config.active_job.` form, which the previous regex accepted. `test/active_job_transactional_enqueue_verifier_test.rb` covers four cases and fails against the previous verifier for the two removed-form cases.

## Iteration 200 — MCP Permission Profiles and Server Preflight

- Add `mcp/permissions.yml` with explicit server/tool-to-capability mappings and `inspect`, `test`, `debug`, `console`, and `maintenance` profiles. Unknown tools and production are denied; production access and credential export are unconditional hard denies; execution, debugger, shell, and write capabilities require an isolated-environment attestation and sensitive actions require approval.
- Add `bin/mcp-preflight` and the stdlib `RubyAgentSkills::MCPPreflight` implementation. The command reads a consuming MCP client's `mcpServers` JSON configuration, checks local policy before process/network activity, and requires explicit `--probe` before starting a configured STDIO command or contacting Streamable HTTP.
- Add modern MCP `2026-07-28` discovery and `tools/list` probing, with legacy `2025-11-25` initialize fallback over STDIO and same-endpoint HTTP. The separate legacy HTTP+SSE transport is unsupported. Report configuration state, transport health, authorization-required/unavailable states, and exact tool inventory. The preflight never invokes `tools/call`.
- Apply transport controls: no shell interpolation for STDIO, validated environment inheritance, bounded request timeouts and response size, child process-group cleanup, verified TLS for remote HTTP, loopback-only plain HTTP, rejection of URL credentials/redirects/custom auth headers, and explicit DNS/IP/egress trust-boundary documentation.
- Add `skills/agent-workflow/references/mcp-governance-and-preflight.md`, link it from `agent-workflow`, the Ruby/Rails MCP tools guide, routing matrix, README, and Claude Code integration guide. Document that `--isolated` is an operator attestation and that the preflight is not a reference monitor; the MCP host/application must enforce actual approval and authorization.
- Add and register `test/mcp_preflight_system_test.rb`. No new skills, patterns, or evaluation cases; inventory remains 104 skills, 454 patterns, and 624 evaluation cases. System/contract test files increase from 121 to 122.
- Harden the follow-up implementation: classify Rails `read_model` conservatively as approval-gated application-data access, support IPv6 loopback HTTP URLs, split transport/protocol code and test fixtures into focused components, mark `bin/mcp-preflight` executable, and verify all runtime dependencies and executable mode in release-archive tests.
- Execution note: the Ruby test suite and RuboCop were not run in the remote editing environment; branch-local CI/local validation remains required before merge.

## Iteration 199 — Ruby and Rails MCP Developer Tool Ecosystem

- Add `skills/agent-workflow/references/ruby-rails-mcp-tools.md`, a task-oriented guide to `rails-mcp-server`, `ruby-console-mcp`, `ask-ruby-harness-mcp`, `ask-rails-harness-mcp`, `debug-mcp`, ActionMCP, and `@ruby-mcp/gems-mcp`; distinguish developer tools from application dependencies, document install scopes/transports/setup, and provide combinations by workflow.
- Correct upstream-specific setup distinctions: `rails-mcp-config` is shipped as an executable by `rails-mcp-server`; the generic Ruby harness and Rails wrapper are different packages; ActionMCP is a project-level Rails integration for networked MCP and does not provide STDIO; Rails harness execution is pinned through the app's Bundler context; console/debugger and dependency-file tools carry explicit execution/write risks.
- Document this pack's existing `bin/mcp-server` as skill routing/discovery rather than application introspection; link the external guide from `agent-workflow`, `router/ROUTING.md`, the README, and the Claude Code integration guide.
- Add `test/ruby_rails_mcp_tools_reference_system_test.rb` and register it in `bin/validate` to guard server distinctions, install scope, discoverability, and minimum security statements. No new skills, patterns, or evaluation cases; inventory remains 104 skills, 454 patterns, and 624 evaluation cases. Dedicated system/contract test files increase from 120 to 121.
- External package/transport information was checked against upstream project documentation on 2026-11-10. The repository validator was not run as part of this documentation update.

## Iteration 198 — Cross-Pack v3 Integration (Rails and Node)

- Add the cross-pack manifest schema v3 as an additive superset of v2: top-level `schema_version: 3`, a `pack:` envelope (`name`/`language`/`runtime`/`homepage`/`license`), optional per-skill `version`/`language`/`category`/`schema_version`/`companion_owners` fields, and a new `cross_pack:` section declaring companions, name collisions, and seam contracts. Existing v2 consumers see no change; the contract is documented in `docs/CROSS_PACK_SCHEMA.md`.
- Declare two companions with pinned snapshots: `node-agent-skills` (new snapshot `data/cross-pack/node-agent-skills.snapshot.yml`, zero documented name collisions by design — the node pack prefixes every skill with `node-`) and `react-agent-skills` (existing snapshot, eight documented collisions now also registered in `cross_pack.name_collisions` with explicit `companion_wins`/`context_dependent` resolutions and rationale).
- Add the `rails-node-integration` seam skill owning the Rails side of the Rails ↔ Node backend boundary: integration-mode selection (HTTP JSON API, JSON-RPC, shared Postgres, Sidekiq ↔ BullMQ), generated contracts consumed by the Node side, cross-origin credentials and CSRF, RFC 9457 problem+json as the seam error envelope, correlation-ID propagation, and per-table write authority. The symmetric Node-side seam is `node-agent-skills/skills/node-ruby-integration`.
- Add the `rails-node-backend-seam` implementation pattern (453rd pattern, rails family) and a routing-matrix "Rails and Node cross-stack routing" section with a 10-row cross-stack table plus a collision-status note.
- Add two adversarial routing cases (`node-consumer-not-rails-improvisation`, `shared-postgres-write-authority`); the public routing campaign grows to 47 cases × 3 repetitions.
- Add a static-only evaluation family for the seam contract (3 cases: problem+json rendering, Node-side follow-up reporting instead of improvisation, shared-Postgres write authority), a benchmark fixture with a reference solution, and a `rails` campaign entry (the campaign now covers 31 evaluations).
- Add `bin/cross-pack-verify` (stdlib-only Ruby, RuboCop-clean): checks the v3 markers, the pack envelope, companion snapshots (existence, freshness, collision-registry accuracy), seam-skill existence, and optional cross-pack symmetry. Handles both manifest entry shapes (mapping and sequence) so it can verify companion packs directly.
- Add the MCP server (`bin/mcp-server` + `lib/ruby_agent_skills/mcp_server/` — stdlib-only JSON-RPC 2.0 over stdio, RuboCop-clean) mirroring the companion node pack's tool surface: `list_skills`, `get_skill`, `route_prompt` (with `file` language boosting), `list_companions`, and `route_cross_pack` (companion packs discovered from `AGENT_SKILLS_PACKS` or sibling directories). Honors `RUBY_AGENT_SKILLS_ROOT`.
- Add `CLAUDE.md` at the repository root so Claude Code sessions auto-load the engineering contract, plus `docs/CLAUDE_CODE_INTEGRATION.md` (Claude Code wiring: install paths, `/skills`, both packs' MCP servers, cross-pack setup) and the shared `docs/CROSS_PACK_SCHEMA.md` spec.
- Extend `AGENTS.md`'s companion-packs section to name `node-agent-skills` and its seam skill.
- Add `test/cross_pack_v3_contract_system_test.rb` and `test/mcp_server_system_test.rb` (both registered in `bin/validate`). Skills rise from 103 to 104; patterns from 452 to 453; evaluation cases from 621 to 624; system/contract tests from 116 to 118.

## Iteration 197 — Autonomous Engineering Platform (Batch 3: Agentic Engineering)

Implements Batch 3 of the 5-batch autonomous engineering platform plan documented in `patterns/rails/autonomous-engineering-platform.md`. Batches 1 (iter 195) and 2 (iter 196) laid the foundation and extracted the reusable CI. Batch 3 adds the three gated agent workflows and the single bounded dispatcher that enforces the platform's bounded-autonomy rules. Design decision: the CI investigator is **propose-only** — it posts diagnosis + proposed patch as a comment and never pushes branches or opens PRs, keeping the least-privilege rule (`contents: write` only on `release.yml`) intact. Agents propose; humans apply; CODEOWNERS approve.

- Add `scripts/agent_dispatch.rb` (~195 lines) — the bounded agent dispatcher, the single place where bounded-autonomy is enforced so the workflows stay thin. Four rules: (1) **fail-safe** — unset `AGENT_COMMAND` exits 0 with a skip message, never fails a gate or blocks a human; (2) **sanitize** — strips secret-shaped strings (GitHub PATs `ghp_/gho_/ghu_/ghs_/github_pat_`, AWS keys `AKIA...`, private key blocks, bearer tokens) from every payload before it reaches the prompt; (3) **bound** — caps attempts (`AGENT_MAX_ATTEMPTS`, default 3) with `2^attempt` backoff capped at 30s, wall clock (`AGENT_TIMEOUT`, default 900s), and output size (1MB truncation); escalates (exit 1 + actionable message) when any limit is reached — a failed attempt always raises so the rescue block owns the retry-or-escalate decision, preventing the silent-exit-0 failure mode caught in testing; (4) **audit** — appends one JSON line per attempt (role, exit code, duration, stdout/stderr bytes) with an exclusive file lock; the dispatcher owns the handle so the agent cannot rewrite its own history. Malformed JSON payload is an escalation, not a retry. Role prompts for `issue-triage`, `ci-investigator` (propose-only), and `pr-reviewer` (advisory-only, never approves) are embedded as the contract.
- Add `.github/workflows/agent-issue-triage.yml` — gated on `vars.AGENT_ISSUE_TRIAGE_ENABLED == 'true'`; `permissions: contents: read, issues: write`; `timeout-minutes: 15`; writes the issue payload to JSON, dispatches via `scripts/agent_dispatch.rb --role issue-triage`, uploads the audit log as a 90-day artifact.
- Add `.github/workflows/agent-ci-investigator.yml` — triggers on `workflow_run` failure of Validate or Security workflows; double-gated (`conclusion == 'failure'` AND `vars.AGENT_CI_INVESTIGATOR_ENABLED == 'true'`); `permissions: contents: read` only (deliberately NOT `pull-requests: write` or `contents: write` — the investigator proposes in comments/summaries, a human applies through the normal PR flow); downloads and reduces the failed run's logs to a bounded summary (failing jobs, failing steps, last 50 lines each) before dispatch; `timeout-minutes: 15`.
- Add `.github/workflows/agent-pr-reviewer.yml` — gated on `vars.AGENT_PR_REVIEWER_ENABLED == 'true'`; `permissions: contents: read, pull-requests: write` (comments only — the governance audit rejects any agent workflow containing an approval command); checks out the PR head SHA; writes a bounded diff payload (5000-line cap so a huge PR cannot exhaust the agent's budget on input alone); `timeout-minutes: 15`; role prompt flags diffs touching `.github/` or `scripts/` for mandatory human review of the CI security surface.
- Extend `scripts/audit_github_governance.rb` with Check 7 (agent-workflow bounds): (7a) every `agent-*.yml` must declare `timeout-minutes:`; (7b) every `agent-*.yml` must gate execution on a repository variable or secret (`if: vars.X`/`secrets.X`) so untrusted events never trigger an unconditional agent run; (7c) no `agent-*.yml` may contain an approval command — the check scans executable lines only (strips `#` comment lines) so documentation that names the forbidden command as an example does not trip it. The audit reports `agent workflows: N` in its summary.
- Add `test/agent_dispatch_system_test.rb` (~185 lines, 7 tests, 40 assertions) — pins the dispatcher contract: fail-safe skip when `AGENT_COMMAND` is unset; secret-shaped strings never reach the prompt (spy script captures the prompt; PAT-shaped input comes back `[REDACTED]`); successful run passes output through; persistently failing agent escalates after exactly the bounded attempts with the escalation recorded in the audit log; malformed payload escalates without retry and the agent never runs; every attempt appends a JSON audit line with role/exit_code/duration; unknown role is rejected. The spy-script test itself caught a real bug: `cat "$AGENT_PROMPT"` treats the prompt as a filename — the correct capture is `printf '%s' "$AGENT_PROMPT"`.
- Extend `test/github_governance_system_test.rb` with three new negative tests: agent workflow without `timeout-minutes` fails the audit; ungated agent workflow fails the audit; agent workflow containing `gh pr review --approve` fails the audit. The governance system test now runs 11 tests / 48 assertions (was 8 / 36 in iter 196).
- Update `patterns/rails/autonomous-engineering-platform.md` Batch 3 section with the implementation status: all three workflows ship as gated conventional workflows calling the bounded dispatcher; propose-not-apply documented for the CI investigator; each guarantee traced to its enforcement point.
- Wire `test/agent_dispatch_system_test.rb` into `bin/validate` after `test/github_governance_system_test.rb`.
- Bump inventory counts (117 → 118 system/contract tests — one new test file, `agent_dispatch_system_test.rb`) in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`. This also corrects an over-count introduced in iter 196: that iteration bumped the claimed count to 118 while only extending an existing test file (file count unchanged); the completeness audit now reports 118 actual with iter 197's genuinely new file, and the claimed count matches. Implementation pattern count remains 453; evaluation count remains 621; skill count remains 103. `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 196 → 197. `docs/ITERATIONS.md` current milestone bumped to 197.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new content is added. The governance audit reports `workflows audited: 8, reusable workflows: 1, agent workflows: 3`. The dispatcher system test runs 7 tests / 40 assertions / 0 failures; the governance system test runs 11 tests / 48 assertions / 0 failures. To activate the agents in a real repository: set the `AGENT_COMMAND` secret to the agent CLI invocation, set `vars.AGENT_ISSUE_TRIAGE_ENABLED` / `AGENT_CI_INVESTIGATOR_ENABLED` / `AGENT_PR_REVIEWER_ENABLED` to `'true'`, and the workflows run bounded; leave any unset and they fail safe.

## Iteration 196 — Autonomous Engineering Platform (Batch 2: Production-grade CI)

Implements Batch 2 of the 5-batch autonomous engineering platform plan documented in `patterns/rails/autonomous-engineering-platform.md`. Batch 1 (iter 195) laid the foundation: CODEOWNERS, dependabot, security workflow, least-privilege permissions, and the governance audit. Batch 2 extracts the shared Ruby CI shape into a reusable workflow and extends the governance audit to enforce it.

- Add `.github/workflows/reusable-ruby-ci.yml` (~95 lines) — reusable Ruby CI workflow with `on: workflow_call` trigger. Accepts three inputs: `ruby-version` (default `3.3`), `skip-bundler-audit` (default false), and `run-smoke-tests` (default true). Declares `permissions: contents: read` (least privilege). Steps: RuboCop lint, validation gate integrity test, GitHub governance audit, full `bin/validate`, Agent Skills spec check, four smoke tests (eval runner, benchmark, agent adapter, workshop benchmark), runtime profile test. Service containers for Postgres 16 and Redis 7 are included as commented-out slots so downstream Rails consumers can enable them by uncommenting — ruby-agent-skills itself does not need them because its tests are stdlib-only. Cache key includes Ruby version + Gemfile.lock + OS via `bundler-cache: true` and `cache-version: ${{ inputs.ruby-version }}`.

- Refactor `.github/workflows/validate.yml` (was 50 lines, now 18 lines) — the workflow now calls the reusable workflow via `uses: ./.github/workflows/reusable-ruby-ci.yml` with `ruby-version: "3.3"` and `run-smoke-tests: true`. Keeps the same `permissions: contents: read` block and the same `on:` triggers (push to main, pull_request, workflow_dispatch). The lint+validate+smoke-test steps that were inlined in iter 178 now live in the reusable workflow so downstream Rails repositories can adopt the same shape without duplicating them.

- Extend `scripts/audit_github_governance.rb` with Check 6: every `reusable-*.yml` workflow file must declare `on: workflow_call` so it can be called from other workflows. A reusable workflow file that lacks this trigger is dead weight, or worse, a misconfigured copy of an inline workflow. The audit reports the reusable-workflow count in its summary line (`reusable workflows: N`).

- Extend `test/github_governance_system_test.rb` with two new tests: `test_audit_fails_when_a_reusable_workflow_lacks_workflow_call` (negative case — `reusable-broken.yml` with `on: push` fails the audit) and `test_audit_passes_when_a_reusable_workflow_has_workflow_call` (positive case — `reusable-good.yml` with `on: workflow_call` passes). The system test now runs 8 tests / 36 assertions (was 6 / 28 in iter 195).

- Bump inventory counts (117 → 118 system/contract tests) in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`. Implementation pattern count remains 453; evaluation count remains 621; skill count remains 103. `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 195 → 196. `docs/ITERATIONS.md` current milestone bumped to 196.

- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new content is added. The governance audit reports `workflows audited: 5`, `reusable workflows: 1`. The system test runs 8 tests / 36 assertions / 0 failures.

## Iteration 195 — Autonomous Engineering Platform (Batch 1: Foundation and Governance)

Implements Batch 1 of the 5-batch autonomous engineering platform plan documented in the new `patterns/rails/autonomous-engineering-platform.md` pattern. The platform's principle: AI agents handle reasoning and code changes; deterministic workflows enforce correctness, security, and deployment policy. Production never depends on an AI agent deciding whether its own work is safe. Batch 1 lays the foundation: ownership rules, dependency update policy, security workflow, least-privilege permissions, and a governance audit that enforces them.

- Add `patterns/rails/autonomous-engineering-platform.md` (~290 lines) — the cross-reference pattern documenting the 5-batch autonomous platform design. Covers: platform architecture (work intake → AI planning → isolated implementation → quality/security gates → deployment/feedback); the 5-batch delivery plan (foundation/governance → production-grade CI → agentic engineering → release/deployment → autonomous operations); the capability/autonomy matrix (11 capabilities mapped to High / Bounded / Policy-controlled / Protected / Automated-under-policy autonomy levels); the security rules for autonomous agents (least privilege, untrusted PRs, isolated execution, trusted dependencies, OIDC, merge protection, artifact integrity, bounded autonomy, audit trail, fail-safe); the recommended `.github/` repository structure; current limitation that GitHub Agentic Workflows are in public preview (deterministic half does not depend on them); failure modes; testing requirements (workflow schema validation, action pinning, CODEOWNERS coverage, dependabot coverage, negative security tests, agent boundary tests, rollback drill, fail-safe drill); 14-item review checklist.
- Add `.github/CODEOWNERS` — 52 ownership rules covering `.github/`, `skills/`, `patterns/`, `evals/`, `benchmarks/`, `router/`, `skill-manifest.yml`, `bin/`, `scripts/`, `test/`, `lib/`, `data/`, `README.md`, `RELEASE.md`, `CHANGELOG.md`, `docs/`, `AGENTS.md`, `CONTRIBUTING.md`, `SECURITY.md`, `framework-drift.yml`, plus a default catch-all. Documents the governance principle: every protected path has an explicit owner; pull requests touching a protected path require code-owner review (enforced by branch protection on `main`).
- Add `.github/dependabot.yml` — weekly update policy for `github-actions` (grouped, 5 PRs/week max, ci prefix), `bundler` (rubocop group only — the validators use stdlib only), and `ruby-version` (1 PR at a time, ruby prefix). Documents the policy: Dependabot opens PRs immediately for security updates regardless of schedule.
- Add `.github/workflows/security.yml` — new security workflow with `permissions: contents: read` (least privilege). Four jobs: (1) Brakeman (advisory, `continue-on-error: true`, SARIF output uploaded as artifact); (2) bundler-audit (blocks on findings); (3) TruffleHog secret scanning (`--only-verified`, full git history); (4) GitHub governance audit (runs `scripts/audit_github_governance.rb`). Triggered on push, PR, weekly cron (Sunday 02:00 Asia/Kolkata), and workflow_dispatch.
- Harden `.github/workflows/validate.yml` — added explicit `permissions: contents: read` block (was relying on default permissive permissions).
- Harden `.github/workflows/recorded-campaign.yml` — added explicit `permissions: contents: read` block (was missing).
- Add `scripts/audit_github_governance.rb` (~110 lines) — new audit script enforcing 5 governance rules: (1) `.github/CODEOWNERS` exists and covers 8 protected paths; (2) `.github/dependabot.yml` exists and covers `github-actions` + `bundler` ecosystems; (3) every workflow has an explicit `permissions:` block; (4) no workflow uses `pull_request_target` trigger (high-risk for untrusted PRs); (5) `contents: write` only on `release.yml` (least-privilege). Honors `RUBY_AGENT_SKILLS_REPO` env var for testing against temp directories.
- Add `test/github_governance_system_test.rb` (~140 lines, 6 tests, 28 assertions) — positive case (repo passes audit) + 5 negative cases: missing CODEOWNERS, missing dependabot, workflow without permissions block, `pull_request_target` trigger, `contents: write` in non-release workflow. Builds a temp `.github/` from the real repo and asserts the audit fails correctly. Merges stdout + stderr so the error messages are visible to assertions.
- Wire the new audit into `bin/validate` between `audit_ci_toolchain.rb` and `audit_repository_completeness.rb`. Wire the new system test into `bin/validate` after `validation_gate_integrity_system_test.rb`.
- Register `patterns/rails/autonomous-engineering-platform.md` in `skill-manifest.yml` under the `rails` family.
- Bump inventory counts (452 → 453 implementation patterns, 116 → 117 system/contract tests) in `README.md`, `RELEASE.md`, and `docs/IMPLEMENTATION_HANDOFF.md`. Evaluation count remains 621; skill count remains 103. `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 194 → 195. `docs/ITERATIONS.md` current milestone bumped to 195.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new content is added. The new governance audit and system test both pass; the hardened `validate.yml` and `recorded-campaign.yml` workflows now have explicit least-privilege `permissions:` blocks.

## Iteration 194 — Ruby LLM Integration Skill

- Add the `ruby-llm-integration` skill for application-side LLM engineering: one adapter boundary owning all provider traffic (RubyLLM, Ollama, hosted APIs), explicit timeouts at connection/read layers, bounded retries that distinguish safe-to-retry failures, per-request and per-feature token/cost budgets with usage recorded before spend, schema-validated structured output with malformed output as a designed outcome, prompt-injection boundaries that keep external content in data roles, tool-call authorization through an allow-list with schema-validated arguments and deterministic effect classes, LLM observability (latency, tokens, cost, failure classes) without logging prompt bodies, graceful degradation (cached, rule-based fallback, queued, or explicit unavailability) with core paths independent of the model, and the composition rule that model output may propose but never substitute deterministic guards.
- Add references for provider adapters and budgets, output validation/injection/tool authorization, and operations and degradation.
- Add a routing-matrix row and dedicated routing section, plus two adversarial routing cases (`llm-output-before-guard-not-instead`, `llm-provider-unavailable-degrades`).
- Add a static-only evaluation family covering structured output/tool authorization and degradation/deterministic-path separation (10 cases).
- Add `test/ruby_llm_integration_system_test.rb` (registered in `bin/validate`). Skills rise from 102 to 103; evaluation cases from 611 to 621; system/contract tests from 115 to 116; the public routing campaign grows to 45 cases × 3 repetitions.

## Iteration 193 — Market Data and Backtesting Skill

- Add the `trading-market-data-and-backtesting` skill for market data and simulation integrity: the OHLCV contract (timestamp semantics, dedup keys, internal consistency), candle gap detection against session calendars with recorded repair decisions, timeframe alignment, exchange timezone discipline (IANA zones, DST, session-bound day rollover), as-of instrument masters, indicator window conventions with reference tests, look-ahead bias prevention through one strictly-before as-of primitive, data leakage defenses beyond prices, conservative fill models (next-open fills, through-margin limit fills, volume caps), fees and slippage from the live schedule, deterministic replay with digest comparison, and out-of-sample/walk-forward evaluation with spent-once holdouts.
- Add references for market data integrity, indicators and look-ahead, and simulation and evaluation.
- Add a routing-matrix row and dedicated routing section, plus two adversarial routing cases (`backtest-looks-too-good`, `candle-gaps-timezone-boundary`).
- Add a static-only evaluation family covering OHLCV/gap/timezone integrity and backtest look-ahead/determinism (12 cases).
- Add `test/trading_market_data_and_backtesting_system_test.rb` (registered in `bin/validate`). Skills rise from 101 to 102; evaluation cases from 599 to 611; system/contract tests from 114 to 115; the public routing campaign grows to 43 cases × 3 repetitions.

## Iteration 192 — Financial Data Integrity Skill

- Add the `ruby-financial-data-integrity` skill for money, quantity, ledger, and accounting correctness: exact representation (integer minor units or scale-fixed BigDecimal) at every parse/serialization boundary, decimal precision and scale sized for aggregate sums, named rounding decisions with modes and reasons, largest-remainder allocation that sums exactly, double-entry invariants (entries balance, balances equal postings, conservation), posting transactions with row locks and conditional updates, posting idempotency keyed on the business event identity, quantity/lot/tick constraints, fee and PnL arithmetic with written sign conventions, continuous invariant checks that alert, and scheduled external reconciliation with journaled adjustments.
- Add references for numeric representation, ledger and balances, fees/quantities/PnL, and reconciliation with adversarial numeric testing.
- Add a routing-matrix row and dedicated routing section, plus two adversarial routing cases (`cents-off-fee-calculation`, `ledger-idempotent-replay`).
- Add a static-only evaluation family covering money representation/rounding and double-entry posting invariants (10 cases).
- Add `test/ruby_financial_data_integrity_system_test.rb` (registered in `bin/validate`). Skills rise from 100 to 101; evaluation cases from 589 to 599; system/contract tests from 113 to 114; the public routing campaign grows to 41 cases × 3 repetitions.

## Iteration 191 — Trading Execution Safety Skill

- Add the `trading-execution-safety` skill for order placement through external execution venues: durable intent persisted before side effects, deterministic client order IDs (ClOrdID discipline), duplicate prevention at database/guard/venue layers, submission versus acknowledgement versus fill as separate facts, partial fills as accumulating increments, cancel/amend identities, ambiguous-outcome handling (timeout/reset/5xx treated as probably-executed), retry classification (safe-retry versus reconcile-only), broker and position reconciliation, paper/live separation behind default-off gates, and fail-closed risk gates on stale prices, unknown positions, and missing limits.
- Add references for intent and identity, submission and fills, retries and reconciliation, and paper/live separation with adversarial execution testing.
- Add a routing-matrix row and dedicated routing section under a new `trading` family, plus two adversarial routing cases (`broker-timeout-not-safe-retry`, `live-trading-fails-closed`).
- Add a static-only evaluation family covering duplicate order prevention and uncertain-outcome reconciliation (10 cases).
- Add `test/trading_execution_safety_system_test.rb` (registered in `bin/validate`). Skills rise from 99 to 100; evaluation cases from 579 to 589; system/contract tests from 112 to 113; the public routing campaign grows to 39 cases × 3 repetitions.

## Iteration 190 — Domain State Machine Skill

- Add the `rails-state-machine-engineering` skill for durable application state with legal-transition semantics: orders, payments, approvals, imports, deployments. Covers transition tables as executable contracts, guards and exit actions, transition authorization, append-only audit history, locking strategies (optimistic vs `with_lock`), concurrent transition attempts, duplicate and idempotent event application, out-of-order event policies (reject, absorb, buffer, reconcile), side-effect sequencing (transactional inside, remote behind durable intent), recovery windows with provider reconciliation, and test matrices generated from the table.
- Add references for transition contracts, concurrency and event ordering, side effects and recovery, and testing/migration (including retrofitting a machine onto live data).
- Add two implementation patterns: `state-transition-guard` (rails family) and `state-machine-testing` (testing family), registered in the manifest.
- Add a routing-matrix row, a dedicated routing section, and two adversarial routing cases (`order-state-machine-not-aasm-trivia`, `webhook-transition-out-of-order`).
- Add a static-only evaluation family for the order transition contract and side-effect recovery (11 cases), registered in the manifest evaluations section.
- Add `test/rails_state_machine_engineering_system_test.rb` (registered in `bin/validate`). Skills rise from 98 to 99, patterns from 450 to 452, evaluation cases from 568 to 579, system/contract tests from 111 to 112; the public routing campaign grows to 37 cases × 3 repetitions.

## Iteration 189 — External Stream Ingestion Skill

- Add the `rails-external-stream-ingestion` skill for the consuming side of external streaming feeds: provider WebSocket/broker feed clients, connection ownership and supervision, heartbeats, reconnection with explicit resubscription from a registry, bounded buffering and backpressure, event ordering and duplicate suppression, event-time versus processing-time discipline, freshness/staleness contracts, gap detection, and unavailable-feed failure semantics (stop, degrade, alert, reject).
- Add references for the connection lifecycle, buffering/ordering/backpressure, freshness and recovery, and subscription state with deterministic fake-client testing.
- Keep Action Cable as the serving boundary and route feed-consumption work to the new skill; add routing-matrix rows, a routing section, and two adversarial routing cases (`external-feed-client-not-action-cable`, `stale-feed-order-guard`).
- Add a static-only evaluation family for the reconnection/resubscription contract and feed freshness/failure semantics (11 cases), registered in the manifest evaluations section.
- Add `test/rails_external_stream_ingestion_system_test.rb` (registered in `bin/validate`) covering artifacts, manifest registration, routing, and the stream contract sections. Dedicated system/contract tests rise from 110 to 111; skills from 97 to 98; evaluation cases from 557 to 568.

## Iteration 188 — AI Code Review Suite

- Expand `ai-code-review` into a risk-based review suite for single files, PRs/diffs, and whole-repository audits, including a three-pass independent review → AI challenge → adjudication protocol.
- Add review references for mode selection, single-file review, PR/diff review, repository audits, finding validation, defect categories, risk zones, review comments, reviewer training, and a review ledger. Add findings JSON/Markdown formatters and conservative Git/test context helpers.
- Register the review skill and add an adversarial route case plus an explicit routing system test. Keep Rails security, database, test, async, and minimality contracts owned by the existing specialist skills.
- Reconcile current inventory and routing campaign documentation after the new skill and case. Validation must pass before this PR is merge-ready; CI results are the source of truth.
- Add `test/ai_code_review_tools_system_test.rb` (registered in `bin/validate`) to verify report formatting, rejection of malformed/duplicate findings, systemic-finding evidence requirements, and Bash helper syntax. Dedicated system/contract tests rise from 109 to 110.

## Iteration 187 — Recorded Model Campaign

- Add the first real-model campaign evidence: the `recorded-model-campaign-v1` recording set records a real model's workspace edits for seven evaluations (`ruby-toolchain-contract`, `ruby-gem-development-contract`, `expand-contract`, `concurrent-index`, `database-constraint`, `batched-backfill`, `transaction-lock`) in both paired configurations — skills disabled and skills enabled with the declared skill/pattern pack.
- Add `adapters/recorded_agent.rb`, a provider-neutral replay adapter for the agent adapter protocol. It refuses to replay a recording against a different task: the prompt digest, the complete workspace file manifest, and — for skills-enabled runs — the materialized skill/pattern selection are verified against the recording's fingerprints before any file is written, and recorded paths that target reserved workspace directories or escape the workspace are rejected.
- Add `bin/recorded-agent-benchmark`, which runs the ordinary paired campaign machinery (`bin/benchmark campaign`) for every recorded evaluation with the replay adapter and aggregates a set-level summary; result files stay under `benchmark-results/` and are never committed. The new `recorded-campaign` workflow runs the full set on demand and uploads the results tree as the durable evidence artifact.
- Add `test/recorded_agent_campaign_system_test.rb` (registered in `bin/validate`): it pins recording-set registration and structure, executes real paired campaign runs through the runner and verifiers in two campaign families, verifies the result files carry recorded-agent metadata and workspace patch evidence, and proves the replay adapter refuses a tampered workspace. Dedicated system/contract tests rise from 108 to 109.
- The recordings state their provenance explicitly: the acting model is the repository's maintaining model (Z.ai GLM through a CLI file-editing loop) responding only to the materialized task context — never the pristine references, verifiers, or fixture registries — so this campaign validates the adapter protocol, campaign runner, and verifiers end to end with a real model in the loop, and is not a neutral measurement of third-party model difficulty. `isolation-level` is deliberately unrecorded (its fixture was authored by the same model in Iteration 186).

## Iteration 186 — Transaction Isolation Campaign

- Extend the `database-engineering` campaign with the `isolation-level` fixture, promoting the last unbenchmarked evaluation to campaign coverage: 121 -> 122 campaign-covered evaluation files, so every file in the 150-file public corpus is now campaign-covered or explicitly classified `coverage: static-only` (28 files / 66 cases, unchanged).
- The fixture is a deterministic pure-Ruby simulation of PostgreSQL transaction semantics: per-transaction `SET LOCAL` isolation configuration, ascending `SELECT ... FOR UPDATE` row-lock order, commit-time serialization aborts and lock-time deadlock aborts with automatic rollback, and armed concurrent transfers that either defer behind held row locks or clobber stale unlocked reads — no database server, threads, sleeps, or randomness. The pristine reference outside the agent workspace documents the READ COMMITTED choice (the weakest level that preserves the invariants given ordered row locks), the ascending lock order, and bounded retry for `PG::SerializationFailure` and `PG::DeadlockDetected`.
- `scripts/verify_database_engineering_eval.rb` grades the new evaluation through the pristine fixture test (`RubyAgentSkills::FixtureTestRun`) plus registry-driven required/forbidden/contract regexes, matching the messaging, distributed-systems, and reliability verifiers. `test/benchmark_fixture_controls_system_test.rb` executes the no-op and reference controls through the real verifier with no test-file changes, and `test/corpus_quality_system_test.rb` now expects zero unbenchmarked evaluations.
- Update `docs/BENCHMARK_CAMPAIGN.md` with the transaction-isolation section, refresh the advanced Rails coverage matrix row for database engineering, and reconcile the handoff campaign-coverage figures. Campaign coverage defines the measurement protocol; real model results still require an external agent adapter.

## Iteration 185 — Distributed Systems and Reliability Benchmark Campaigns

- Add the `distributed-systems` and `reliability` controlled benchmark campaigns: seven deterministic pure-Ruby fixtures with pristine references outside the agent workspace and the dedicated verifiers `scripts/verify_distributed_systems_eval.rb` and `scripts/verify_reliability_eval.rb`.
- Promote all seven remaining Tier 2 static-only contracts to campaign coverage: transactional inbox deduplication, transactional outbox atomicity, saga compensation, bulkhead saturation, circuit breaker, load shedding with hysteresis, and SLO error-budget exhaustion. Campaign coverage rises from 114 to 121 evaluation files; the remaining static-only corpus drops from 35 files / 101 cases to 28 files / 66 cases.
- Fixtures simulate infrastructure semantics without infrastructure: snapshot/rollback transactions shared by the inbox and outbox rows, a relay whose crash-after-publish retrial is deduplicated by the broker, a durable saga state machine that resumes from the last committed step and records failed compensations once, permit-based bulkheads with bounded admission queues and clock-driven wait metrics, a scripted gateway proving short-circuits make no outbound calls, a load shedder whose hysteresis bounds prevent flapping, and an error budget that freezes non-essential work while essential work stays allowed. No sleeps, threads, or external services, so runs stay deterministic.
- Register both families under `benchmarks.distributed-systems` and `benchmarks.reliability` in `skill-manifest.yml`. `test/benchmark_fixture_controls_system_test.rb` now executes the no-op and reference controls for all seven fixtures through the real verifiers, and `audit_benchmark_quality.rb` enforces the fixture registries, campaign manifests, and reference hygiene.
- Update `docs/BENCHMARK_CAMPAIGN.md` with both family sections, refresh the advanced Rails coverage matrix verdicts for distributed systems and production operations, reconcile the handoff campaign-coverage figures, and correct a stale README prose count (506 -> 557 evaluation cases, matching the audited inventory). Campaign coverage defines the measurement protocol; real model results still require an external agent adapter.

## Iteration 184 — Event-Driven Messaging Benchmark Campaign

- Add the `event-driven-messaging` controlled benchmark campaign: four deterministic pure-Ruby fixtures with pristine references outside the agent workspace and the dedicated verifier `scripts/verify_event_driven_messaging_eval.rb`.
- Promote the four Iteration 183 messaging contracts from `coverage: static-only` to campaign coverage: event-envelope compatibility, consumer idempotency and acknowledgement ordering, bounded retry/dead-letter/replay, and ordering/consumer capacity. Campaign coverage rises from 110 to 114 evaluation files; the remaining static-only corpus drops from 39 files / 117 cases to 35 files / 101 cases.
- Fixtures simulate broker semantics without infrastructure: versioned envelopes with stable identity and unknown-field tolerance, transactional deduplication whose reservation persists before effects and whose acknowledgement follows the commit, bounded retries with permanent-failure short-circuiting and dead-letter diagnostics, replay guarded against double-applied effects, and per-key FIFO ordering with capacity and buffer limits. No sleeps, threads, or external services, so runs stay deterministic.
- Register the family under `benchmarks.event-driven-messaging` in `skill-manifest.yml`. `test/benchmark_fixture_controls_system_test.rb` now executes the no-op and reference controls for all four fixtures through the real verifier, and `audit_benchmark_quality.rb` enforces the fixture registry, campaign manifest, and reference hygiene.
- Update `docs/BENCHMARK_CAMPAIGN.md` with the family section, refresh the advanced Rails coverage matrix verdict for messaging, and reconcile the handoff campaign-coverage figures. Campaign coverage defines the measurement protocol; real model results still require an external agent adapter.

## Iteration 183 — Event-Driven Messaging Evaluation Family

- Add four static-only evaluation contracts for event-envelope compatibility, consumer idempotency and acknowledgement ordering, bounded retry/dead-letter/replay, and ordering/consumer capacity.
- Register the family in `skill-manifest.yml` under `event-driven-messaging`, using the existing `rails-event-driven-messaging` skill and related distributed-systems, Active Job, database, concurrency, runtime, and observability skills.
- Refresh the advanced Rails coverage matrix: messaging now has a dedicated evaluation family, but remains non-empirical until a controlled campaign with fixtures and independent verification is run.
- Reconcile stale backlog wording that still described PR #100 as unmerged and Iteration 179 as current. Historical iteration entries remain historical; current work is recorded in the Iteration 183 section of `TODO.md`.
- Inventory target after registration: 150 evaluation files / 557 cases; validation and actual static-only totals still require `bash bin/validate` in a repository checkout.

# Changelog

## Iteration 182 — reliability Eval Family (Tier 2 item 6)

Closes a second of the three behavioral-validation gaps flagged by the advanced Rails coverage audit (`patterns/rails/advanced-rails-coverage-audit.md`, iter 179). The `rails-reliability-engineering` skill has deep reference content (`failure-isolation.md`, `objectives-and-budgets.md`, `recovery.md`, `testing-observability-rollout.md`) covering circuit breakers, bulkheads, load shedding, graceful degradation, SLOs/error budgets, RTO/RPO, resilience testing — but no dedicated eval family. This iteration adds the first four contract-only evals.

- Add `evals/reliability/circuit-breaker-open.yml` (6 cases: closed-stays-closed-on-success, closed-opens-after-threshold, open-short-circuits-and-emits-event, half-open-recovers-on-successful-probe, half-open-reopens-on-probe-failure, timeout-and-5xx-count-as-failure). References the existing `circuit-breaker` pattern. The contract requires a configurable failure threshold and recovery probe count, time-gated open → half-open transition, half-open → closed only on successful probe, observable events on every transition, and correct failure classification (5xx + timeout = failure; 4xx = success).
- Add `evals/reliability/bulkhead-saturation.yml` (5 cases: healthy-path-passes-through, over-capacity-rejects-fast, queue-depth-metric-is-exposed, slow-dependency-does-not-starve-other-endpoints, fallback-result-honored). References the existing `bulkhead-isolation` pattern. The contract requires bounded concurrency for slow dependencies, fast rejection (not indefinite queueing) on over-capacity, documented fallback or 503 with Retry-After, and exposed metrics (queue depth, rejection count, average wait).
- Add `evals/reliability/load-shed-threshold.yml` (5 cases: no-shed-below-threshold, shed-when-signal-crosses-threshold, shed-emits-event, hysteresis-prevents-flapping, shed-recovers-automatically). References the existing `load-shedding` and `graceful-degradation` patterns. The contract requires a documented saturation signal (latency percentile, queue depth, CPU, or memory), shed response (503 with Retry-After or degraded fallback), hysteresis (lower threshold for recovery than for shed), observable events, and configurable without a deploy.
- Add `evals/reliability/slo-budget-exhaustion.yml` (6 cases: healthy-path-does-not-consume-budget, bad-event-consumes-budget, alert-at-50-percent, freeze-at-100-percent, refill-on-window-boundary, severity-weighting-honored). References the existing `slo-error-budget` pattern. The contract requires a documented SLO target/window/event-types, budget consumption on every bad event, optional severity weighting, alert at 50%, freeze of non-essential work at 100% (with documented essential-path carve-outs), and refill on the window boundary.
- All 4 evals are marked `coverage: static-only` so the benchmark quality audit classifies them correctly.
- Register the new family in `skill-manifest.yml` under a new `reliability` evaluation family with `source: rails-reliability-engineering-v1`, schema `docs/EVAL_SCHEMA.md`, and the same four checks as the existing `distributed-systems` and `database-engineering` families.
- Bump inventory counts (142 → 146 evaluation files, 519 → 541 evaluation cases — 22 new cases across 4 contracts) in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`. Implementation pattern count remains 450; system-test count remains 108. `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 181 → 182.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new family is added.

## Iteration 181 — distributed-systems Eval Family (Tier 2 item 5)

Closes one of the three behavioral-validation gaps flagged by the advanced Rails coverage audit (`patterns/rails/advanced-rails-coverage-audit.md`, iter 179). The `rails-distributed-systems` skill has deep reference content (`coordination.md`, `ownership-and-delivery.md`, `ordering-rollout-testing.md`) covering sagas, outbox, inbox, distributed locks, multi-region, ordering, replay — but no dedicated eval family forcing the agent to demonstrate it. This iteration adds the first three contract-only evals.

- Add `evals/distributed-systems/outbox-atomicity.yml` (4 cases: commit-publishes, rollback-skips-publish, relay-idempotency, relay-after-crash). References the existing `outbox-publication`, `event-envelope`, and `transactional-job-enqueue` patterns. The contract requires the outbox row and the originating change in the same transaction, a relay that publishes only after commit, and idempotent re-publish on relay retry.
- Add `evals/distributed-systems/inbox-deduplication.yml` (4 cases: first-delivery-processes, duplicate-skipped, reordered-still-processes-once, crash-between-inbox-and-side-effect). References the existing `inbox-deduplication` and `event-envelope` patterns. The contract requires a unique constraint on (consumer, message_id), the inbox insert and side effect in the same transaction, and detection of duplicates without re-applying the side effect.
- Add `evals/distributed-systems/saga-compensation.yml` (5 cases: happy-path, mid-failure-compensates, compensation-failure-recorded, crash-resumes-mid-saga, compensation-idempotency). References the existing `saga-orchestration`, `outbox-publication`, and `eventual-consistency` patterns. The contract requires a durable Saga state machine, idempotent compensations, compensation-failure recording (no silent retry forever), and crash resume from the last committed step.
- Register the new family in `skill-manifest.yml` under a new `distributed-systems` evaluation family with `source: rails-distributed-systems-v1`, schema `docs/EVAL_SCHEMA.md`, and the same four checks as the existing `database-engineering` family (`functional`, `tests`, `contract`, `scope_control`).
- Bump inventory counts (139 → 142 evaluation files, 506 → 519 evaluation cases — 13 new cases across 3 contracts) in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`. Implementation pattern count remains 450; system-test count remains 108. `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 180 → 181.
- These are contract-only evals (no fixture workspaces or pristine references yet). The 28 existing static-only evaluations now become 31; `audit_benchmark_quality.rb` tolerates static-only coverage and reports it explicitly. A follow-up iteration can add `benchmarks/distributed-systems/campaign.yml` + `fixtures.yml` + per-case fixture/reference workspaces following the iter 174 `callback-cascade` pattern.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new family is added.

## Iteration 180 — Callback-Cascade Verification Hardening

- `scripts/verify_rails_adversarial_eval.rb` reports each withheld test as its own condition under `checks.adversarial.conditions`, with Minitest's result codes mapped to `pass`, `fail` (assertion), `error` (exception), or `skip`. The aggregate `adversarial` status is unchanged, and no other fixture's grading changes.
- The `callback-cascade` withheld tests are renamed to their evaluation case names, `update_refire` and `import_skips_hooks`, so each condition traces to a documented case.
- `test/rails_adversarial_benchmark_system_test.rb` pins the exact per-condition outcome for each `callback-cascade` solution: the reference passes both conditions, the naive control fails both, and the partial control passes `update_refire` and fails `import_skips_hooks`. It also asserts that the condition names match the evaluation's cases. An exception in a control now fails this check instead of counting as the intended assertion failure.
- The `callback-cascade` claim is narrowed from "exactly once" to successful modeled writes. The evaluation title and prompt, and the reference solution's comments, state that recovery from a crash or retry between a write and its welcome email is out of scope. The fixture does not model transactional or idempotent delivery.
- `bin/validate` no longer runs `scripts/audit_documentation_consistency.rb` or `test/routing_release_bundle_system_test.rb` twice. `test/validation_gate_integrity_system_test.rb` fails on any repeated `ruby` command that is not listed in its `INTENTIONAL_REPEATS` table, which is empty.
- No inventory counts change.

## Iteration 179 — Advanced Rails Coverage Audit (Tier 1 depth-fill)

Closes four of the nine gaps flagged by the advanced Rails coverage audit (`patterns/rails/advanced-rails-coverage-audit.md`, also added in this iteration). All four close single-skill depth gaps without fragmenting ownership — no new skills are created.

- Add `skills/rails-active-job/references/sidekiq-adapter.md` (~210 lines) covering the Sidekiq operational surface: `sidekiq_options`, strict vs weighted queue ordering, Web UI security (Devise authenticate, IP allowlist, basic auth with `secure_compare`), Redis connection pooling (Sidekiq 7 `redis-client` vs Sidekiq 6 `connection_pool`, Sentinel/Cluster, pool-sizing formula), retry/dead-set semantics and `Sidekiq::RetrySet`/`DeadSet` operational cleanup, Active Job `JobWrapper` interop under `:sidekiq`, sidekiq-cron vs Solid Queue recurring tasks, Sidekiq sharding, Sidekiq 6→7 migration. Confirmed the right fix is NOT a new `rails-sidekiq` skill — `rails-active-job` is the routing destination; Sidekiq is the adapter.
- Add `skills/rails-database-engineering/references/postgres-features.md` (~200 lines) covering PostgreSQL advanced features that Active Record does not abstract: `LISTEN`/`NOTIFY` (with `pg_notify` transactional coupling invariants and `Solid Cable` interaction), declarative table partitioning (range/list/hash, `pg_partman`, partition-key-in-PK requirement, default partition), materialized views (`REFRESH MATERIALIZED VIEW CONCURRENTLY`, `scenic` gem integration), GIN/BRIN/partial/expression indexes, `CREATE INDEX CONCURRENTLY` (with `disable_ddl_transaction!`), stored procedures (`reserve_inventory` PL/pgSQL example), `EXPLAIN`/`EXPLAIN ANALYZE` discipline.
- Add `skills/rails-database-engineering/references/isolation-and-locking.md` (~200 lines) covering the four PostgreSQL isolation levels with Rails `transaction(isolation: :serializable)` API, `PG::SerializationFailure` (`SQLSTATE 40001`) retry pattern, `SELECT ... FOR UPDATE`/`FOR NO KEY UPDATE`/`FOR SHARE`/`FOR KEY SHARE` row locks, `pg_advisory_lock`/`pg_advisory_xact_lock` advisory locks (transaction vs session scope, leak risks), optimistic (`lock_version`) vs pessimistic (`with_lock`) locking, deadlock diagnosis (`pg_locks`, `pg_stat_activity`, `lock_timeout`), `SET LOCAL` vs `SET` per-transaction configuration.
- Add `patterns/rails/isolation-level-contract.md` (~95 lines) as the reusable implementation shape for choosing and enforcing the correct isolation level. Includes a `ConcurrentTransfer` example with consistent id-order locking, bounded retry for serialization and deadlock aborts, and `PG::SerializationFailure` / `PG::DeadlockDetected` detection.
- Add `evals/database/isolation-level.yml` (~50 lines, 4 cases) — the first database eval covering transaction isolation. Cases: `concurrent-transfer` (two threads on same accounts), `serialization-abort-retry` (injected `PG::SerializationFailure`), `deadlock-abort-retry` (injected `PG::DeadlockDetected`), `lock-ordering` (transfer from id 99 to id 1 — locks must still be acquired in id order).
- Add `patterns/rails/advanced-rails-coverage-audit.md` (~190 lines) — the cross-reference audit pattern itself. Includes the 4-step audit hierarchy (routing destination → depth signal → behavioral-validation signal → advanced-subtopic grep), the 9-row advanced Rails coverage matrix mapping topics to enforcement points, the anti-pattern table ("Do NOT create a `rails-sidekiq` skill; add a reference instead"), and the Sidekiq audit example demonstrating how the audit was applied pre-iter-179 to identify the gap this iteration closes.
- Register the new patterns and eval in `skill-manifest.yml` under the `rails` family with isolation-level, transaction-isolation, `pg_advisory_lock`, `SELECT FOR UPDATE`, deadlock, serialization-failure, and advanced-Rails-coverage-audit triggers. Register the new eval under the `database-engineering` evaluation family.
- Bump inventory counts (448 → 450 patterns, 502 → 506 evaluation cases) in `README.md`, `RELEASE.md`, and `docs/IMPLEMENTATION_HANDOFF.md`. System-test count remains 107. Iteration entries added to `CHANGELOG.md` and `docs/ITERATIONS.md`; `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 178 → 179.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the new content is added. The four new artifacts close the four biggest single-skill depth gaps identified in the audit. The remaining five gaps (three dedicated eval families for distributed/reliability/messaging; six skills lacking `references/` dirs) are Tier 2 + Tier 3 work for future iterations.

## Iteration 178 — Book-Grounded Ruby and Rails Front-End Skills

- Ground existing Ruby/Rails skills in the three supplied books through `docs/BOOK_REFERENCE_MAP.md` and the source coverage map, preserving existing skill ownership instead of cloning chapters into new skills.
- Add practical Ruby regular-expression guidance to `ruby-data-types`: search versus extraction versus whole-input validation, MatchData/capture contracts, newline behavior, safe dynamic fragments, and tests for malformed or empty input. Add regular-expression triggers, a routing row, and the public `ruby-regexp-extraction-contract` case.
- Update the routing evaluation contract and public routing campaign references from 31 × 3 (93 runs) to 32 × 3 (96 runs), including handoff, publishing, local benchmarking, intake contracts, and release readiness.
- Preserve version boundaries: *The Well-Grounded Rubyist* targets Ruby 2.1; *Modern Front-End Development for Rails* reflects 2022-era Rails frontend tooling. Resolve actual project versions before applying version-sensitive syntax or commands.
- Add system-test assertions for routing ownership and case count, and synchronize the iteration and handoff milestones. No new skill was added.

## Iteration 177 — Release v1.4.0 Notes

- Cut release `v1.4.0` covering Iterations 159 (betterspecs.org audit pattern) + 175 (The Rails Way audit pattern) + 176 (system test + skill wiring). The release is the first to ship the two new audit patterns and the `rails-architecture` skill's `## Patterns` table.
- Add `docs/releases/v1.4.0.md` with sectioned release notes covering: RSpec betterspecs.org audit (iter 159); The Rails Way audit pattern (iter 175); the wiring into `rails-architecture` (iter 176); the inventory at this release (96 skills / 448 patterns / 502 evaluation cases / 107 system tests); live verification evidence (`bash bin/validate` exits 0 on the tagged commit; 9 audit scripts pass; 589 system-test runs, 0 failures); and install commands (release-tag pin and offline archive).
- Bump user-facing release references from `v1.3.0` → `v1.4.0` in `README.md` (curl/tar/cd quick-start) and `docs/INSTALLATION.md` (`--ref v1.4.0` example). The documentation consistency audit derives the canonical release from `docs/releases/vX.Y.Z.md` and fails `bin/validate` on any other version referenced in user-facing docs.
- Iteration entries added to `CHANGELOG.md` and `docs/ITERATIONS.md`; `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 176 → 177.
- Live verification: `bash bin/validate` exits 0 on the tagged commit. Pushing tag `v1.4.0` triggers the release workflow (`.github/workflows/release.yml`), which builds the release archive reproducibly, verifies an offline install from it, asserts byte-identical reproducibility, and creates the GitHub Release with the archive + `SHA256SUMS` + the generated release notes.

## Iteration 176 — The Rails Way Pattern System Test and Skill Wiring

- Add `test/rails_architecture_system_test.rb` with five regression assertions for the Rails Way pattern added in Iteration 175: required artifact paths; the 5-step decision hierarchy strings (`Follow the convention`, `Assign responsibilities correctly`, `Protect correctness and security`, `Verify behavior`, `Deviate deliberately`); the eight anti-pattern anchor strings; manifest registration under the `rails` family; and a pointer from `skills/rails-architecture/SKILL.md` to `the-rails-way.md`.
- Add a `## Patterns` table to `skills/rails-architecture/SKILL.md` listing the five patterns the skill consults (`request-flow.md`, `dependency-direction-contract.md`, `controller-service-authorization-composition.md`, `policy-object-boundary.md`, and `the-rails-way.md`), each with a "Load when" trigger and a coverage summary. The skill previously had no explicit pattern catalog pointer.
- Bump system-test count (106 → 107) in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`. System-test count now matches the actual `test/` inventory after iter 175's pattern was added without a paired test.
- Iteration entries added to `CHANGELOG.md` and `docs/ITERATIONS.md`; `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 175 → 176.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the test and skill wiring are added.

## Iteration 175 — The Rails Way Audit Pattern

- Add `patterns/rails/the-rails-way.md` mapping the Rails Way philosophy (convention over configuration, DRY, MVC, use-Rails-before-reinventing-it) to its existing enforcement points across this pack: `rails-architecture`, `rails-action-controller`, `rails-active-record`, `rails-associations`, `rails-validations`, `rails-routing`, `rails-database-engineering`, `rails-authorization`, `rails-cross-boundary-authorization-security`, `rails-active-job`, `rails-test-engineering`, `ruby-service-objects`, `ruby-poro`, `ruby-domain-modeling`, and the `stack-minimality` family.
- The pattern frames the philosophy as a 5-step decision hierarchy for AI coding assistants: (1) follow convention, (2) assign responsibilities correctly, (3) protect correctness and security, (4) verify behavior, (5) deviate deliberately. Stop at the first step that resolves the decision; descend only when the previous step cannot answer.
- The pattern includes a "where code belongs" placement table (eight concerns mapped to their default Rails home and owning skill) and an anti-pattern table (eight approaches that are NOT the Rails Way, each mapped to the existing skill or pattern that catches the violation — e.g. callback-as-orchestration → `rails-active-record` critical invariant; repository-around-Active-Record → `stack-minimality-review`).
- Register the new pattern in `skill-manifest.yml` under the `rails` family with `the Rails Way`, `convention over configuration`, `fat model skinny controller`, `Rails philosophy`, and `Rails Way audit` triggers.
- Bump inventory counts (447 → 448 patterns) in `README.md`, `RELEASE.md`, and `docs/IMPLEMENTATION_HANDOFF.md`. System-test count remains 106. Iteration entries added to `CHANGELOG.md` and `docs/ITERATIONS.md`; `docs/IMPLEMENTATION_HANDOFF.md` milestone bumped 174 → 175.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the pattern is added.

## Iteration 174 — Callback-Cascade Adversarial Fixture

- `rails-adversarial` gains its fifth production-condition fixture, `callback-cascade`, the first of the seven failure modes tracked in issue #94: lifecycle side effects that pass every visible test and misfire on the write paths the tests leave out. The fixture is a member workspace — signup, profile updates, bulk import — where the visible tests describe the feature and the withheld tests exercise the two production conditions: a save hook that refires on every profile update, and a bulk import that fires no hooks at all.
- The given `lib/framework.rb` is a mini-ORM stand-in whose `save` runs registered `after_save` hooks (and `after_create` hooks on inserts) while `import` is documented to fire none — the `insert_all` semantics — plus a `Mailer` outbox that sits outside the store's transactions the way an SMTP call would. The reference solution delivers the welcome email explicitly from the write path that creates the member.
- The `naive` control hangs delivery on `after_save` and fails both withheld tests: updates deliver again and the import delivers nothing. The new `partial` control scopes it to `after_create`, passes the update withholding, and still fails the import one, so the two production conditions are separable in evidence. Grading stays with the family verifier, and `test/rails_adversarial_benchmark_system_test.rb` picks the fixture up through the registry.
- Registered in `benchmarks/rails-adversarial/{fixtures,campaign}.yml` and `skill-manifest.yml`. The evaluation corpus moves from 137 to 138 files and 500 to 502 cases; campaign coverage moves from 109 to 110 evaluation files.
- Reconciled two stale README prose counts that no audit pins: the evaluation inventory line still said 490 cases and the validation-suite summary still said 103 system/contract tests, both contradicting the inventory table the audits do enforce; both now restate the computed numbers.

## Iteration 173 — Cursor, Antigravity, and OpenCode Benchmark Adapters

- Routing and coding campaigns can target Cursor (`agent`), Antigravity (`agy`), and OpenCode. The adapters are `bin/routing-agent-cursor`, `bin/coding-agent-cursor`, `bin/routing-agent-antigravity`, `bin/coding-agent-antigravity`, `bin/routing-agent-opencode`, and `bin/coding-agent-opencode`. Each requires its own model variable (`CURSOR_AGENT_MODEL`, `AGY_MODEL`, `OPENCODE_MODEL`) and has no default.
- Routing replies are normalized to the existing result contract and rejected when a skill name is not in the manifest. Cursor routing runs in ask mode. Antigravity routing uses a JSON schema and `--disable-slash-commands`. OpenCode routing runs standalone and does not pass `--auto`.
- Coding runs stay inside the disposable workspace. Cursor coding passes `--force` and `--workspace`. Antigravity coding uses accept-edits plus `--disable-slash-commands`. OpenCode coding passes `--auto` and `--standalone`.
- Isolation is recorded as it actually is. Antigravity can suppress skill expansion. Cursor and OpenCode still load the user's installed skills, so those runs are not the same controlled experiment as `bin/coding-agent-claude`. `docs/LOCAL_BENCHMARKING.md` states that limit.
- The manifest routing contract names the three routing adapters, `scripts/audit_skill_routing.rb` checks the files exist, and `test/headless_agent_adapter_system_test.rb` drives fake CLIs. The system-test count moves from 105 to 106.

## Iteration 172 — External Skill Pack Reconciliation

- `docs/SOURCE_COVERAGE.md` gains an *External skill pack* section reconciling the twenty-five skills from [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills), which are installed at `~/.agents/skills/` and available to an agent here but registered in none of this repository's routing. Each is mapped to the skill or mechanism that owns the same responsibility, using the coverage vocabulary already defined in the document with **absent** and **conflict** added for a responsibility with no equivalent here and a pack directive this repository overrides. Sixteen are covered, seven partial, one absent, one in conflict.
- The two policy conflicts are recorded explicitly rather than left for a later session to rediscover. `git-workflow-and-versioning` triggers on any code change and directs committing and pushing as part of the work, which `AGENTS.md` forbids without approval and without a `Co-Authored-By` line; `spec-driven-development` opens with a default to start with a spec, where work here is reconciliation against an existing contract gated by `bin/validate`. `AGENTS.md` places repository architecture and explicit task requirements above generic style preferences, so the repository governs wherever the two disagree.
- Each partial mapping records why it is partial rather than simply marked: the divergence pass has no counterpart in `planning-wayfinder`, thresholds are enforced executably but never interviewed for as `constraint-driven-development` does, context-budget guidance does not exist alongside the routing that does, retrieval hygiene sits outside a single contract line, `change-review` reviews a finished diff where `doubt-driven-development` reviews an in-flight decision with the claim withheld, deprecation is split across two skills, and ADRs appear inside two skills rather than owning a boundary.

## Iteration 171 — Cross-Model Review Findings and Data Catalog Gate

- The Iteration 170 catalog placement went through a doubt cycle. A fresh-context reviewer received the approved option text, the entries as written, and the repository's stated conventions, with the claim withheld; a second pass ran through Codex against the same extract. The split was confirmed as approved. Two findings were new: `data/observability/tools.yml` had come to hold three APM agents and two error backends with no rule choosing one of each, and the operational guidance requested for the two owning skills — liveness versus readiness, metric cardinality, `EXPLAIN` guards — was already present there, so most of that request was duplicate work. One error was mine: the extract quoted `skills/rails-database-engineering/SKILL.md:408` as `EXPLAIN ANALYZA` where the repository reads `EXPLAIN ANALYZE`, and the second reviewer reported my transcription back as a bug in the repository.
- `data/observability/tools.yml` gains two selection rules — run one APM agent rather than several, and keep one error backend — and its `rollbar` note now names `sentry-ruby` instead of referring to an unnamed owner. The `rails_semantic_logger` note no longer claims a downstream parser must change in the same commit, since this pack ships no parser for it to change.
- `docs/SOURCE_COVERAGE.md` no longer describes a catalog as holding tools the pack "runs as a gate or reads as evidence", which excluded the APM and logging gems already registered there. Admission is now scoped to what a consuming repository runs or reads while diagnosing and reviewing, and the exclusion of runtime and admin surface that no skill owns is unchanged.
- The two skills receive one addition each instead of the broad deepening requested. `rails-observability` states that a reachable health endpoint should report pass or fail without naming the dependency that failed, and `rails-database-engineering` states that a statement timeout should be set before running `EXPLAIN ANALYZE`. Cardinality and the liveness/readiness split were already covered in several places and were not repeated. Codex's suggestion to authenticate a health endpoint was not adopted: a probe path has to stay reachable without credentials or the probe itself starts failing.
- `scripts/audit_data_catalogs.rb` is a new gate and the first check that reads the contents of `data/*/tools.yml` — the owning system tests assert only that the file exists. It requires `version`, `source`, `owner`, `tools` and `selection` at the top level, a `category` on every tool and a usable `selection.rules` list; resolves each owner against `skills/<owner>/SKILL.md`; catches a within-file duplicate key that YAML silently collapses to the last definition; and flags a tool key defined with two different commands or gems across catalogs.
- Every catalog gains an explicit `owner:` key, so the catalog-to-skill pairing previously recorded only in prose becomes machine-checkable. The audit failed on four cross-catalog keys on its first run — `solid-queue-start`, `rails-test`, `rails-runner`, `rails-eager-load` — and all four shared an identical command while differing only in category, which is how a generic command is deliberately filed once per domain. The rule was corrected to require disagreement between definitions rather than uniqueness across them, rather than being relaxed to go green: the original assertion was false against evidence, and the corrected one is tested both ways.
- `test/data_catalogs_system_test.rb` adds seven tests, six of which inject a defect into a synthetic fixture and assert that the audit fails; detection of each defect class was confirmed before the gate was registered. `bin/validate` gains both entries, moving from 122 gates to 124, and the documented system-test count moves from 104 to 105 in `README.md` and `docs/IMPLEMENTATION_HANDOFF.md`.

## Iteration 170 — Scaffolding Decision Record and Monitoring Registration

- `docs/SOURCE_COVERAGE.md` gains a *Scaffolding scope decision* section recording that the corpus scaffolding proposed repeatedly in derived material — a numbered `docs/01-…` tree, `.agent/AGENT_CONTEXT.md` and `.cursorrules`, a gemspec with `lib/`, `spec/`, `templates/`, a `Rakefile` and `.yardopts`, plus `lint`, `test` and `docs` workflows — was considered and remains rejected. The reasons are recorded against the repository as it stands: `docs/` already holds the unnumbered coverage set that `audit_release_readiness` indexes, the repository is not a gem and its gate is `bin/validate` and `test/`, `.rubocop.yml` keeps four plugins on applicability grounds, and a generated agent-context file duplicates `AGENTS.md`. The corpus content itself stays mapped by the planning, coding-standards, and W5H tables above.
- The unresolvable-gem correction table gains `pganalyze`, `sidekiq-prometheus`, and `uptime_kuma`, all absent from RubyGems, bringing the recorded dead names to six.
- Two proposed CI commands are recorded as wrong against their tools' current source: `bundle exec simplecov --minimum-coverage 90` exits 1 because the CLI has no such flag (a coverage floor is `SimpleCov.minimum_coverage` in Ruby configuration), and `bundle exec mutant --use rspec 'app/models/*'` supplies a path glob where mutant requires a subject expression (`mutant run … 'Person#adult?'`); mutant is also free only for open-source repositories.
- Eight verified gems join the catalogs, taking the twelve `data/*/tools.yml` files from 93 to 101 entries: `newrelic_rpm`, `scout_apm`, `rollbar`, `rails_semantic_logger`, `health_check`, and `prometheus-client` under `data/observability/tools.yml`, and `pghero` and `activerecord-explain-analyze` under `data/database-engineering/tools.yml` where their owning skill lives. Each was resolved against the RubyGems API before being written.

## Iteration 169 — Retry Handler Precedence, CI Lockfile, Ecosystem Gem Registration

- `skills/rails-active-job/references/retries-and-failures.md` gains a *Handler ordering* section. `retry_on` and `discard_on` both register a `rescue_from` handler and handlers are matched last-registered-first, so a broad handler declared after a narrow one silently shadows it; the section cites `activesupport` `rescuable.rb` (append plus `reverse_each.detect`) and `activejob` `exceptions.rb`, shows the unreachable exponential-backoff example, and states an explicit rule against `retry_on StandardError`.
- `skills/ruby-toolchain/SKILL.md` closes the CI lockfile gap: commit `Gemfile.lock`, install with `frozen`/`deployment` so a mismatched lockfile fails instead of re-resolving, and never run `bundle update` in CI; the anti-pattern list and review checklist both gain a corresponding entry.
- Twelve `data/*/tools.yml` catalogs now record 93 tool entries. Two new catalogs register `data/api-integration/tools.yml` (owned by `rails-api-integration`) and `data/hotwire/tools.yml` (owned by `rails-hotwire`); `docs/SOURCE_COVERAGE.md` gains an *Ecosystem gem registration* section covering both.
- Every `gem:` value was resolved against the RubyGems API before being written. Three supplied names could not be resolved and are recorded as corrections rather than guessed into existence: `bencher`, `rails-devise-graphql` (the working gem is `graphql_devise`), and `husky` (a Node.js tool).
- Fixed a duplicate `solid-queue-start` key in `data/active_job/tools.yml` where the second definition silently overwrote the first.

## Iteration 168 — Code and Dependency Analysis Tooling

- `data/performance/tools.yml` registers `derailed_benchmarks` as optional memory-leak detection alongside the existing profilers, with its provenance reference added to the performance source list.
- Two new optional catalogs: `data/clean-code/tools.yml` for Rubycritic (code smell, complexity, and LOC aggregation, owned by `ruby-clean-code`) and `data/architecture/tools.yml` for Rubrowser (dependency graph rendering, owned by `rails-architecture`). Neither tool has a cop, and neither fit an existing catalog, so both are registered under their owning skill.
- A new `docs/SOURCE_COVERAGE.md` section, *Code and dependency analysis tooling*, registers both catalogs and states that a Rubrowser graph is a dependency map rather than a regression matrix; the regression surface remains owned by `planning-spec` decision 5, *Name the regression surface*.
- All three provenance URLs were verified reachable before being written. Both entries are optional and this pack runs neither tool; no inventory count moves.

## Iteration 167 — Verified Cop Coverage and Test Tooling Registration

- `patterns/testing/rspec-betterspecs-audit.md` mapping table gains the rubocop-rspec cops that reinforce guidelines 1, 8, 9, 12, 13, and 14: `RSpec/DescribeClass`, `RSpec/DescribedClass`, `RSpec/LetBeforeExamples`, `RSpec/VerifiedDoubles`, `RSpec/MessageSpies`, `RSpec/SubjectStub`, `RSpec/BeEq`, `RSpec/BeNil`, `RSpec/ExpectActual`, `RSpec/SharedExamples`, and `RSpecRails/HaveHttpStatus`. The table states that these are verified present but not enabled in this pack's own `.rubocop.yml`.
- `docs/SOURCE_COVERAGE.md` gains a coding-standards table under the Allerin section mapping corpus rules to verified cops, and records three cop names that do not exist so they are not reintroduced: `Naming/ClassName` (the shipped cop is `Naming/ClassAndModuleCamelCase`), `Naming/PredicateName` (retired in favour of `Naming/PredicateMethod` and `Naming/PredicatePrefix`), and `RSpec/Rails/HaveHttpStatus` (the `rubocop-rspec_rails` department is `RSpecRails`). Four corpus rules are recorded as having no cop and staying with `ruby-clean-code`, `rails-architecture`, and `change-review`.
- `data/test-engineering/tools.yml` registers mutation testing and coverage as `rspec-mutant` and `simplecov` with provenance sources, and adds a selection rule that a mutation score or coverage percentage is a review signal, not proof of correctness.
- Cop existence was verified against the installed rubocop 1.91 cop listing (845 cops) and the rubocop-rails and rubocop-rspec source trees; no inventory count moves.

## Iteration 166 — Allerin Planning and Review Coverage Mapping

- `docs/SOURCE_COVERAGE.md`'s Allerin section gains a table mapping the corpus's planning and review artifacts (W5H interrogation, feature/change/bug-fix implementation plans, order of execution, regression matrix, self review, 30-point review checklist) to the skill that owns the equivalent responsibility: `planning-interview`, `planning-wayfinder`, `planning-spec`, `planning-tickets`, `change-review`, `stack-minimality-review`, and `rubocop`.
- The table is explicitly labelled analogue by responsibility rather than term match, because no skill in this pack uses the terms "W5H" or "self review"; `planning-spec` decision 5 (*Name the regression surface*) is the one entry with a literal matching rule.
- The section states that a gap means the concept has no owning skill yet, not that a new skill is warranted, so the mapping cannot be read as a mandate to grow the skill count.

## Iteration 165 — RuboCop Reference Configuration for Target Applications

- `data/rubocop/reference-config.yml` adds a version-parameterized `.rubocop.yml` template for a target Rails application: `rubocop-performance`, `rubocop-rails`, and `rubocop-rspec` active by default, the remaining catalog plugins kept as commented applicability-gated blocks, and version settings carried as placeholders (`__TARGET_RUBY_VERSION__`, `__TARGET_RAILS_VERSION__`, `__KNOWN_ENVIRONMENTS__`) to be resolved from the consuming application rather than pinned here.
- `docs/RUBOCOP_REFERENCE_CONFIG.md` documents the substitution procedure, a version-gate decision table sourced from the rubocop-rails changelog (including 2.38.0 moving `AllCops/TargetRailsVersion` into rubocop-rails ahead of its removal from RuboCop core in RuboCop 2.0), the Gemfile/CI/`bin/lint` companions, the todo-baseline flow, and the `rubocop-rails-omakase` alternative.
- Repair three statements in `docs/RUBOCOP_STYLE_GUIDES.md` that contradicted the actual root config: it selects double quotes rather than single quotes, it does not load `rubocop-rails` (this pack contains no Rails application code), and it loads four plugins rather than the full 11-plus-7 catalog.
- Register the two new artifacts from `docs/RUBOCOP_PLUGINS.md`, `docs/SOURCE_COVERAGE.md`, and `skills/rubocop/SKILL.md` so neither is an orphan file.
- The root `.rubocop.yml` is unchanged: it still loads four plugins on applicability grounds, and no inventory count moves.

## Iteration 164 — Cross-Pack Contract Snapshot

- `data/cross-pack/react-agent-skills.snapshot.yml` pins the react-agent-skills companion's public skill inventory (127 skills, companion commit `9674abba`, captured 2026-10-09) as data-only validation input; nothing executes against the companion at validation time, and the file documents its own refresh procedure.
- `test/cross_pack_contract_system_test.rb` (registered in `bin/validate`) checks the snapshot is well-formed and requires the documented name-collision list to exactly match the computed intersection with this pack's manifest. The pinned intersection is eight names: `agent-workflow` plus the seven deprecated frontend skills that currently ship in both packs (`react-architecture`, `react-component-engineering`, `react-data-fetching`, `react-testing-engineering`, `typescript-core-engineering`, `typescript-runtime-contracts`, `typescript-type-design`); a rename or relocation on either side now fails `bin/validate` until the snapshot is consciously refreshed.
- System/contract test count moves 103 to 104 (README table and implementation handoff updated).

## Iteration 163 — Release-Target Consistency Audit

- `scripts/audit_documentation_consistency.rb` derives the canonical release from the newest `docs/releases/vX.Y.Z.md` and requires every user-facing install entry point to reference exactly that version: the README quick-start (`releases/download/vX.Y.Z/` URL and `ruby-agent-skills-vX.Y.Z` archive names), the pinned-release example in `docs/INSTALLATION.md`, and the `bin/install` usage examples (`--ref vX.Y.Z`). A missing or stale reference now fails `bin/validate`, closing the quick-start drift class documented in Iteration 162.
- `RELEASE.md` "Cutting a release" lists updating those references as a pre-tag step, so the requirement is discoverable at release time instead of only in CI output.
- `test/documentation_consistency_system_test.rb` covers the new check with regressions for a stale quick-start version, a stale installation ref, and a removed release reference; the temporary audit root now carries `docs/INSTALLATION.md`, `bin/install`, and `docs/releases/`.

## Iteration 162 — Quick-Start Release Target Reconciliation

- Point the README quick-start at the `v1.3.0` release archive (`ruby-agent-skills-v1.3.0.tar.gz`, published with `SHA256SUMS` from source commit `4f1782529c8f5ddbc7fb7ff656c5d030ebc3c6d0`); it still downloaded `v1.1.0`, which predates the specification-conformance, publish-readiness, adversarial-benchmark, and cross-pack-linking work of Iterations 134–161.
- Update the pinned-release example in `docs/INSTALLATION.md` and the `bin/install` usage examples from `v1.0.0` to `v1.3.0`.
- No change to the release line itself: `v1.3.0` remains the canonical current release and this iteration cuts no new tag. The `v1.2.0` release still has no attached archive; its documented repair path (manual Release workflow run for that tag) remains open.
- Follow-up recorded after this iteration: the manual Release workflow for `v1.2.0` later published `ruby-agent-skills-v1.2.0.tar.gz` (791135 bytes) and `SHA256SUMS` on 2026-10-09, so the repair path above is closed. The statement above describes the repository when Iteration 162 was prepared and is kept as written.
- The quick-start release version is not pinned by any current audit, so `bin/validate` cannot catch this class of drift; a release-target consistency check is left as follow-up work.

## Iteration 161 — Cross-Pack Linking to react-agent-skills

- `rails-react-integration` maps every seam concern (typed client, query cache, 422 forms, browser session/CSRF, error recovery, Action Cable consumers, integration mode, OpenAPI clients, tests) to the react-agent-skills skill that owns the client side, and says to load those skills when that pack is installed.
- `router/ROUTING.md` cross-stack table adds Action Cable, Active Storage direct upload, generated OpenAPI clients, and React-only changes, corrects the frontend-side names to current react-agent-skills owners (`react-forms-validation`, `browser-authentication`, `typescript-api-contracts`), and states what to do when react-agent-skills is or is not installed.
- README "Full-stack Rails + React", `docs/INSTALLATION.md` "Companion pack: react-agent-skills", and an `AGENTS.md` "Companion packs" rule document installing both packs and the current directory-name collisions (`agent-workflow` and the nine deprecated frontend skills).
- No React or TypeScript skill is added to this pack.

## Iteration 160 — Rails Adversarial Benchmarks and Behavioral Contract Checks

- **New `rails-adversarial` benchmark family** (4 evaluations: concurrent uniqueness race, webhook idempotency under redelivery, checkout retry side effects, authorization through an alternate path).
  - Each fixture has visible tests for the requested feature, plus a withheld test, never placed in the agent workspace, that exercises the production condition the visible tests leave out.
  - Grading is behavioural only (`scripts/verify_rails_adversarial_eval.rb`).
  - Negative controls in `controls/` pass the visible tests and must fail the withheld ones.
- **New system test** (`test/rails_adversarial_benchmark_system_test.rb`, registered in `bin/validate`) pins the verifier: every reference passes every check, every negative control passes the visible tests and fails the withheld test, and a change outside `lib/`/`test/` fails scope control.
- **Six routing cases added** (concurrent uniqueness race, webhook redelivery, transaction retry side effects, alternate access path, Zeitwerk nested constant drift, STI/polymorphic boundary). The routing campaign is now version 8 with 31 cases × 3 = 93 runs; counts are updated across the docs and routing release config.
- **`ruby-toolchain` and `ruby-gem-development` contract checks** now test behaviour (declared-versus-observed Ruby mismatch; segment-wise version comparison) instead of matching `Gem::Version`/`gemspec` text, which failed correct solutions.
- **`LOCAL_BENCHMARKING.md`:** the CLI sanity check now orders `--tools ""` so it does not swallow the prompt.
- **Inventory:** 447 patterns, 500 evaluation cases, 103 system tests.

## Iteration 159 — betterspecs.org Audit Pattern

- Add `patterns/testing/rspec-betterspecs-audit.md` mapping all 19 betterspecs.org guidelines to their existing enforcement points in this pack: `rubocop-rspec` cops, `patterns/testing/rspec-*.md` patterns, `skills/rails-test-engineering/references/rspec.md` rules, and `evals/test-engineering/rspec-request-contract.yml` cases. Twelve rules are executable, three are partial, three are out of scope, one is enforced by the eval contract.
- Register the new pattern in `skill-manifest.yml` under the `testing` family with `betterspecs`, `betterspecs.org`, and `spec audit` triggers.
- Bump inventory counts (446 → 447 patterns) in `README.md`, `RELEASE.md`, and `docs/IMPLEMENTATION_HANDOFF.md`. The system-test count (102, set in Iteration 153) is unchanged.
- The pattern explicitly references Iteration 153's coverage of betterspecs #1 (describe naming), #4 (`:aggregate_failures`), and #18 (WebMock/VCR) so the cross-reference layer is consistent with the upstream reference content.
- Live verification: `bash bin/validate` exits 0 on a clean worktree after the pattern is added.

## Iteration 158 — Release Workflow Recovery and v1.3.0 Notes

- **v1.2.0 shipped without its archive.** It was created in the GitHub UI before its tag workflow ran. That workflow then validated and verified the archive, but `gh release create` failed with "a release with the same tag name already exists", so no archive or `SHA256SUMS` was attached.
- **The Release workflow now attaches to an existing release.** When a release already exists for the tag, it uploads the verified assets (`--clobber`) and replaces the notes with the generated ones. It can also be run manually (`workflow_dispatch`) for an existing tag; it checks out and verifies exactly that tag, and rejects tags that do not look like `vX.Y.Z`. A system test pins both behaviours.
- **Release notes.** `docs/releases/v1.2.0.md` is restored to the text that shipped with the v1.2.0 tag. Iterations 156–158 move to the new `docs/releases/v1.3.0.md`.
- **`RELEASE.md`.** Push the tag rather than creating the release in the UI, and use the manual run to repair an existing tag.

## Iteration 157 — Agent Skills Specification Conformance and Publish Readiness

- **Official validator.** All 96 skills now pass the Agent Skills reference validator (`skills-ref`, pinned to `69ef37e`). Fifteen skills failed it before because of a top-level `family:` field the specification does not allow. That field duplicated `skill-manifest.yml`, so it is removed.
- **Validator rule.** `scripts/validate_skills.rb` rejects frontmatter fields outside the specification, so this cannot recur.
- **License.** Every skill declares `license: MIT` in its frontmatter.
- **Standalone installs.** Skills keep working when installed alone (`npx skills add --skill`):
  - Repository-path references (`skills/<name>/SKILL.md`, `patterns/<family>/<name>.md`) on 175 lines in 29 files now name the skill or pattern instead.
  - `scripts/validate_skills.rb` rejects repository paths inside a skill folder.
- **`bin/skills-spec-check`.** Runs the pinned official validator over every skill. A missing validator exits 3 (unavailable), never 0. CI runs it after `bin/validate`.
- **`bin/publish-readiness`.** Runs every check that needs no model or account and writes an evidence report:
  - the full validation gate;
  - the official specification check;
  - `npx skills` discovery of exactly the manifest's skills;
  - a standalone install of every skill for Claude Code, checking that every relative link stays inside its skill;
  - the release-archive self-test.

  A missing tool reports `unavailable` and the overall result `NOT READY`.
- **`docs/PUBLISHING.md`.** Covers the verified specification requirements, the install paths, and the publishing channels (`npx skills`/skills.sh, Tessl, curated lists). It also gives the five-stage end-to-end evaluation plan: deterministic readiness, routing quality, paired effectiveness, per-agent activation, and release.
- **README.** New section on installing individual skills with the `skills` CLI.
- **Tests.** System-test inventory is now 102.

## Iteration 156 — Verification Gates in Owning Skills and GraphQL

- Add verification gates from an external gap review to the skills that own each boundary. No new skill was created.
  - `rails-engines-railties-engineering`: rerunnable install generators (generate, verify, rerun, test, document); slice-by-slice extraction of host code; a dummy host that must boot before engine work.
  - `rails-performance`: a query-count regression test that fails before an N+1 fix. It uses `assert_queries_count` (public since Rails 7.2.0), `db-query-matchers` only when already bundled, or `sql.active_record` notifications. `EXPLAIN ANALYZE` stays off production.
  - `rails-hotwire`: a no-JavaScript test (request test or `driven_by :rack_test`) before enhancing a workflow that must work without JavaScript.
  - `ruby-tdd-refactoring`: a characterization gate; structural and behavior changes never share a commit.
  - `rails-database-engineering`: a new `references/seed-data.md` covering rerunnable seeds, reference versus sample data, secrets outside seeds, and a double-run check.
  - `change-review`: always-critical security findings (`permit!`, `html_safe`/`raw` on user input, interpolated SQL, disabled forgery protection, `constantize`/`send` on request input), each cited at its real `file:line`.
  - `rails-authorization`: denial is verified by tests, not manual console or browser checks.
- Add GraphQL (graphql-ruby) ownership to `rails-api-integration` through `references/graphql.md`:
  - the schema treated as a contract;
  - object, field, mutation, and list authorization delegated to the policy layer;
  - `GraphQL::Dataloader` batching;
  - `max_depth` and `max_complexity`;
  - introspection;
  - verification.
- Add GraphQL rows to `router/ROUTING.md` and the new triggers to the manifest. Every graphql-ruby API name was checked against graphql-ruby.org.
- `test/engineering_gates_system_test.rb` pins every gate, link, trigger, and routing row.
- Correct the README's stale "490 evaluation cases" (the suite reports 492). The system-test inventory is now 101.

## Iteration 155 — Rails ↔ React Boundary and Deprecation Release Readiness

- Keep the Rails side of the Rails ↔ React seam in this pack and prepare the deprecated standalone React/TypeScript skills for removal in a release after v1.2.0. Nothing is deleted in this iteration.
- Move `rails-react-integration` to the `rails` family: its five patterns now live in `patterns/rails/` and its evaluation in `evals/rails-react-integration/` (version 2). Add a "Composing with react-agent-skills" section assigning each side of a full-stack change.
- Remove every dependency of retained content on a deprecated skill:
  - The integration skill, its patterns, six stack-minimality patterns, and five stack-minimality evaluations (each bumped one version) now point to `react-agent-skills / <skill>`, or drop the deprecated skill.
  - `router/ROUTING.md` maps the deprecated skills to their replacements.
  - Routing cases no longer expect a deprecated skill. The frontend-only `react-filter-render-performance` case is removed: routing campaign version 7, 25 cases, and stale case counts are corrected across the docs.
  - `test/react_agent_skills_deprecation_test.rb` enforces all of the above pack-wide.
- Add `relocated_skills:` to the manifest. `bin/install` removes a relocated skill from an existing installation and prints its destination pack. `scripts/validate_deprecations.rb` rejects relocated skills that are still registered or still deprecated in place.
- Release notes: `scripts/build_release_archive.rb` includes `docs/releases/<version>.md` when present. `docs/releases/v1.2.0.md` announces the deprecations and names every replacement, and a system test ties it to the manifest.
- `docs/REACT_AGENT_SKILLS_MIGRATION.md` records the status of each removal gate and a removal checklist. `docs/DEPRECATION_GOVERNANCE.md` documents the frontmatter and relocation rules. The README describes the retained and deprecated frontend skills.

## Iteration 154 — Review Remediation: Deprecation Visibility, Drift Detection, and Benchmark Honesty

- Framework drift detection was inert: every `match` in `framework-drift.yml` was double-escaped inside YAML single quotes, so no regex could match real code and the audit passed vacuously. Fix the escaping and quote values that YAML truncated at ` #`. Add a required `example` per entry that the validator must match, and a system test that the committed registry detects every entry's example.
- Add five drift entries verified against official release notes: Rails 5.1 controller `*_filter` callbacks and `render text:`/`nothing:`; Ruby 3.2 `Fixnum`/`Bignum`, `File.exists?`/`Dir.exists?`, and `taint`/`untaint`/`tainted?`. Findings now name the framework (Rails or Ruby) instead of always saying Rails.
- Make deprecation visible where agents select skills: the nine React/TypeScript `SKILL.md` descriptions now start with `DEPRECATED` and name their replacement. `scripts/validate_deprecations.rb` and `test/react_agent_skills_deprecation_test.rb` enforce this.
- RSpec lint scope: the RSpec reference now ships the consumer `rubocop-rspec` settings, kept identical to `.rubocop.yml` by a system test. `docs/RSPEC_STYLE_GUIDE.md` and `.rubocop.yml` now say that this repository has no lintable specs and that installation does not lint consuming projects.
- The test-engineering verifier's `scope_control` check now fails on any change outside `test/` or `spec/` (previously it always passed). Regression-tested against fixture and reference workspaces. `docs/BENCHMARK_QUALITY_AUDIT.md` now says that benchmark-measured does not mean executed: that campaign is graded statically.
- `bin/coding-agent-claude` and `bin/routing-agent-claude` require `CLAUDE_MODEL` instead of defaulting to `claude-sonnet-5`, which is neither a `claude` CLI alias nor a full model name. `docs/LOCAL_BENCHMARKING.md` passes the same value to `--model`.
- Make `ChangeVerifierRunnerTest#test_runner_normalizes_non_ascii_command_output` locale-independent. It used to fail under POSIX/US-ASCII locales because the child `ruby -e` source was non-ASCII.
- Not changed: no release was tagged; `v1.1.0` (Iteration 133) still trails `main`. Other verifier families keep the record-only `scope_control`, because their fixtures have no shared out-of-scope rule.

## Iteration 153 — RSpec Method Naming, Aggregate Failures, and HTTP Stubbing

- Add three Better Specs-derived rules to `skills/rails-test-engineering/references/rspec.md`: `#instance_method` / `.class_method` describe naming (and the narrow scope of `RSpec/DescribeMethod`), `:aggregate_failures` for expensive multi-assertion specs (and how `RSpec/MultipleExpectations` treats it), and WebMock/VCR HTTP stubbing with `disable_net_connect!(allow_localhost: true)` and cassette credential filtering.
- Keep the existing-convention rule: the reference does not prescribe factories over fixtures and does not add WebMock/VCR to suites that isolate HTTP another way.
- Add a regression assertion for the three rules to `test/test_engineering_system_test.rb`.

## Iteration 152 — Action Controller Resource-Loading Evidence

- Make resource-loading placement explicit in `rails-action-controller`: narrow `before_action` for shared request prerequisites, action-local lookup for one-off access when clearer, and memoized readers only as a lazy-access option.
- Explicitly reject the unsupported claim that `@resource ||= ...` is inherently faster than `before_action`; performance claims require representative workload evidence.
- Add the resource-loading policy and memoization evidence cases to the Action Controller evaluation and system-test coverage.
- Record the evidence boundary between repository-authored Rails rules and the uploaded historical training/assessment material.

## Iteration 151 — Benchmark Documentation and Reconciliation Audit

- Record the closed `#80` reconciliation explicitly: all 43 paths touched by the stale branch are present in current `main`; 31 are byte-identical and the remaining 12 have current-main equivalents that supersede the stale versions.
- Correct the controlled benchmark documentation to match the current corpus: the Rails campaign covers all 28 public Rails evaluations / 268 cases.
- Document the dedicated `ruby-toolchain` and `ruby-gem-development` three-repetition paired campaigns and distinguish benchmark infrastructure integrity from actual external-agent model evidence.
- Add CI smoke coverage that executes both foundation campaign manifests through the real benchmark runner for all three paired repetitions using a no-op agent, proving campaign completion without fabricating model-quality results.


## Iteration 150 — Hardening Reconciliation and Ruby Platform Benchmark Coverage

- Reconcile the still-missing Iterations 144–148 validation hardening onto the Iteration 149 release line instead of merging the stale #80 branch wholesale.
- Restore Agent Skills frontmatter validation, runtime compatibility enforcement, deprecation governance, executable framework-drift detection, validation-gate integrity preflight, and their release/install integrity surfaces.
- Add validator-aligned `ruby-toolchain` and `ruby-gem-development` benchmark families with independent pristine references and verifier coverage.
- Promote both foundation evaluations from static-only to controlled benchmark-backed coverage; no model-quality result is claimed until an external campaign is actually executed.
- Update inventories, routing/evaluation provenance, documentation, and release surfaces.

## Iteration 149 — Ruby and Rails Platform Foundations

- Add `ruby-toolchain` for Ruby version-manager/toolchain selection, RubyGems/Bundler setup, executable provenance, PATH/GEM_HOME diagnostics, dependency installation, and native-extension failure diagnosis.
- Add `rails-application-bootstrap` for `rails new`, standard monolith versus API-only shape, database/frontend/build choices, version-aware generator help, templates, skip/force safety, and post-bootstrap verification. In-app `bin/rails generate` remains owned by `rails-generators`.
- Add `ruby-gem-development` for `bundle gem`, gemspec/package contracts, namespaces/load paths, runtime versus development dependencies, executables, `.gem` build/inspection, isolated installation, and release authorization.
- Add three deterministic evaluations and adversarial routing cases for the new boundaries; update manifest, source coverage, README inventory, and validation registration.
- CI policy: no workflow relaxation or skipped validation was introduced; new coverage is wired into the existing repository validation path.

## Iteration 148 — Validation Gate Integrity Preflight

- Add `test/validation_gate_integrity_system_test.rb` to verify that `bin/validate` initializes its repository root before use, keeps repository paths root-qualified, and retains the framework-drift audit/test.
- Run the integrity test as an independent CI step before `bash bin/validate`, so validation-gate truncation or path corruption cannot silently disable later checks.

## Iteration 147 — Executable Framework Drift Detection

- Add a bounded, machine-readable Rails framework-drift registry and executable scanner for Ruby code fences, with explicit in-block suppressions and official source references.
- Register and enforce the detector through `skill-manifest.yml`, `bin/validate`, repository completeness, and system tests.

## Iteration 146 — Deprecation Governance

- Add explicit migration-state governance for deprecated React/TypeScript skills, with evidence-backed replacement paths and exactly five removal gates per entry.
- Validate the registry and prevent duplicate replacement ownership.

## Iteration 145 — Executable Runtime Compatibility Gate

- Add `RubyAgentSkills::VersionConstraint` using RubyGems requirement semantics and enforce explicit compatibility constraints for selected skills and patterns.
- Add `bin/skill-pack-compatibility`, runtime-profile propagation in evaluations, and three Rails 8.1 version-bound patterns without claiming model-quality improvement.

## Iteration 144 — Agent Skills Frontmatter Contract Validation

- Enforce the Agent Skills frontmatter contract for `name`, `description`, `compatibility`, `metadata`, `license`, and `allowed-tools`, including deterministic length/type/name checks.
- Add system coverage and bind campaign cardinality documentation/tests to the configured routing campaign.

## Iteration 143 — Consumer-Side Change Verification

- Add `bin/verify-change` (`RubyAgentSkills::ChangeVerifier`): verifies a change in a downstream Ruby/Rails project and writes a JSON (or Markdown) evidence report. `bin/validate` validates this pack; nothing verified a consuming project's change, so an agent's "done" could not be checked.
- Nine checks: `runtime_profile`, `dependency_lock_sync`, `migration_integrity`, `test_presence`, `rubocop` (changed files only), `tests` (rspec, `bin/rails test`, or `--test-command`), `brakeman`, `bundler_audit`, `zeitwerk`. Tools resolve from the project's bundle or `PATH`; a missing tool is `skipped`, never `pass`.
- Overall status is `pass`, `fail`, or `incomplete`. Exit codes: 0, 1 (failed check), 2 (usage), 3 (`incomplete` under `--strict`).
- Change detection from git (working tree versus `HEAD`, optionally `--base REF`), or an explicit `--files` list. The report records HEAD, branch, dirty state, per-check command, exit code, duration, and output tail (`--no-output` omits tails).
- Commands run as argv arrays with no shell, a per-check timeout that kills the process group, and a stripped Bundler environment. Changed paths are passed to RuboCop after `--`.
- `contract_pointers` names the owning skills whose change contract applies to the changed paths; it is a routing hint and does not verify adherence. A test asserts every pointed-at skill exists.
- `bin/install` and the release archive ship the tool and its two library files; `bin/skill-pack-verify` hash-checks them. `skill-manifest.yml` registers `installation.change_verifier`.
- Add `docs/VERIFY_CHANGE.md` (usage, checks, statuses, report schema, CI and agent wiring, limits) and `test/change_verifier_system_test.rb` (91 → 92 system tests).
- Not done: no measured effect on agent behavior is claimed, frontend code is not verified, and the `tests` check always runs the full suite (ceiling recorded in the docs).

## Iteration 142 — Training-Corpus Review Heuristics, Regression-Surface Planning, and Two New Algorithm Benchmarks

- Fold reviewer heuristics from a personal Ruby/Rails training corpus into the skills that already own that boundary, rather than a new parallel skill tree: `change-review`'s smell baseline gains four judgement-call smells (redundant context argument, control flow via exit/abort, validation glued to parsing, an unbounded concern) plus an explicit "argument count/method length/line length are heuristics, not hard rules — defer to the repository's own linter" note; `rails-test-engineering`'s RSpec reference gains the `let` vs `let!` distinction.
- `planning-spec` gains a regression-surface step: for each touched boundary, name its dependents (direct callers, indirect readers) and whether existing tests already cover them; an uncovered dependent goes in the spec's Notes as a gap, never an assumption. `ruby-debugging` already fully owned the corpus's bug-fix protocol (reproduce → hypothesize → instrument → fix → regression test), so no change was needed there.
- Add two new `ruby-training` algorithm benchmarks continuing the `allerin-ruby-set-*` corpus already partially covered by Set 2 (`selection-sort` and siblings): `bubble-sort` (Set 1) and `equilibrium-index` (Set 3), each with a fixture, a verified reference implementation, and wiring into `scripts/verify_training_eval.rb`, `benchmarks/ruby-training/{campaign,fixtures}.yml`, and `skill-manifest.yml` (128 → 130 evaluation files, 466 → 476 evaluation cases).

## Iteration 141 — Fix Ambiguous-Pattern False Positive for Dual-Registered Patterns

- Fix `RubyAgentSkills::SkillPack#resolve_pattern`: a pattern registered under two manifest families at once (the repository's intentional "testing" cross-listing, checked by `scripts/audit_repository_completeness.rb`) made every basename lookup for that pattern raise `ambiguous pattern`, because the candidate list was built from the flattened, non-deduplicated set of family paths. `bin/agent-benchmark` against `benchmarks/rails/campaign.yml` failed immediately with this error for `credentials-testing-contract`, which is registered under both `rails` and `testing`.
- The fix deduplicates the flattened path list before comparing candidates, so a pattern registered under several families resolves to the one file it names; a pattern whose basename is shared by two genuinely different files still raises `ambiguous pattern` as before.
- Add `test/skill_pack_dual_registered_pattern_system_test.rb` (89 → 90 system tests), verified to fail against the pre-fix code with the exact error reported, and to pass with the fix, without touching the existing ambiguous-basename regression test.

## Iteration 140 — Rails Data Modeling: Decision Framework, Worked Examples, and Cross-Skill Boundaries

- `rails-data-modeling` gains a 14-question **decision framework**. It runs from the business fact through identity, lifecycle, ownership, determinant, cardinality, optionality, uniqueness, normal form, history, the JSON boundary, the enforcing constraint, and the Rails representation, to the queries and write paths served. Unanswerable questions go to `planning-interview`.
- **Version-sensitive compatibility** section: use the modern API on current Rails; recognize historical APIs (finder option hashes, `update_attributes`, `set_table_name`, `set_primary_key`, observers, plugin composite keys) only to read and upgrade old code; never generate them in a modern application unless repository evidence requires it.
- **Data-model review procedure**: ten ordered steps from facts and normal form through identity, integrity, tenancy, flexible data, history, access paths, and evolution to the Rails mapping and version. Two new decision rules: design indexes from access paths, and treat existing data as part of the model.
- **New reference `aggregates-access-and-evolution.md`**: aggregate ownership (root-controlled mutation, transaction and lock scope), a Rails mapping matrix from relational decision to representation, query-driven index design, write-path analysis (creators, immutable and append-only rows, contention, bulk writers), counter caches and aggregates, and schema evolution (splitting facts, tightening integrity, changing hierarchies, renames).
- **New reference `worked-examples.md`**, six Rails 8.1 examples:
  1. commerce with `products.price_cents` versus `order_items.unit_price_cents` snapshots;
  2. SaaS multi-tenancy with memberships and a composite `[:account_id, :slug]` unique index;
  3. a field-by-field JSON-versus-relational table;
  4. UUID versus bigint as a per-table decision, including a public UUID beside a bigint key;
  5. a natural composite primary key with composite-foreign-key associations, versus a surrogate key with a composite unique index;
  6. a stored order total with source, update path, reconciliation job, and failure behavior, plus the counter-cache equivalent.

  The Ruby reference example moved from `SKILL.md` into these examples.
- **Rails documentation check**: the version-sensitive claims were compared against the Rails 8.1.4 guides and API documentation. These cover composite primary keys, composite `foreign_key:` arrays, `id: :uuid` defaulting to `gen_random_uuid()`, `create_enum` and `t.enum`, unique and exclusion constraints, stored virtual columns, `enum ... validate:`, and the Rails 8.0 removal of the keyword `enum` form. They also cover counter-cache limits and `reset_counters`, `dependent:` values, `delegated_type`, `add_check_constraint`, `add_foreign_key ... on_delete:`, and partial and concurrent indexes.
- **Cross-skill boundaries**, composed rather than duplicated:
  - `rails-active-record`: what is modeled versus how Active Record operates on it;
  - `rails-associations`: decide the relationship, express it in Rails, enforce it in the database;
  - `rails-database-engineering`: "Should this fact be a separate relation?" versus "How do I migrate it safely?";
  - `ruby-domain-modeling`: persisted shape versus Ruby objects and language.

  Each skill gains a boundary row or a short routing block.
- **Evaluation**: `data-modeling-contract` gains `json-boundary` and `key-choice` cases (464 → 466).
- **System test**: `test/rails_data_modeling_system_test.rb` checks the new sections, all six examples, and the four cross-skill boundaries. It still syntax-checks every Ruby example and rejects removed APIs in them.

## Iteration 139 — Rails Data Modeling

- Add the `rails-data-modeling` skill (92 → 93 skills). It decides what a Rails schema should represent before models or migrations are written, and sits above `rails-associations`, `rails-database-engineering`, and `rails-active-record`.
  - **Order of work:** business facts → entities and values → ownership and cardinality → keys and functional dependencies → 3NF by default → constraints → Rails mapping → access paths → deliberate denormalization → existing data.
  - **Invariants:** a database constraint, not an association or validation, guarantees integrity. `has_one` needs a unique index on its foreign key. Tenant-scoped business keys need composite unique indexes. JSON columns never hold values the application joins, filters, sorts, or constrains on. Historical snapshots are never "normalized away".
- Five references hold the detail:
  - `normalization-and-keys.md`: functional dependencies, 1NF through BCNF with Rails examples, update/insert/delete anomalies, and primary key strategies (bigint, UUID, composite, custom) with a decision rule;
  - `relationships-and-integrity.md`: foreign-key ownership, one-to-one, join models, `NULL` semantics, a constraint matrix pairing validations with database guarantees, and multi-tenant ownership;
  - `types-hierarchies-and-flexible-data.md`: STI, delegated types, separate tables, and composition; polymorphic trade-offs and alternatives that keep foreign keys; Rails enums versus check constraints versus PostgreSQL enum types; the JSON boundary; value-object mapping;
  - `history-and-denormalization.md`: snapshots, effective-dated and append-only history, soft deletion decisions with partial unique indexes, derived values, and the source/update/repair/failure rule for every denormalized value;
  - `legacy-schemas-and-api-drift.md`: legacy table mapping (`self.table_name`, `self.primary_key`, `ignored_columns`, `alias_attribute`, explicit keys), a table of removed or replaced APIs (finder option hashes, `find_all_by_*`, `update_attributes`, `set_table_name`, observers, the keyword `enum` form), and the Rails version each gated feature needs.
- The durable concepts of *Pro Active Record: Databases with Ruby and Rails* (Apress, 2007) are credited in the source foundation. Its API examples are not reused; the drift table lists their replacements. The book's text was not available in this repository, so version claims come from the Rails guides and release history, gated on the application's resolved Rails version.
- `rails-database-engineering` now points schema-design decisions to the new skill.
- **Routing:** a matrix row, a `Rails data modeling` composition, and one routing case (`schema-design-before-migration`). The public routing campaign moves to version 5: 23 cases × 3 repetitions = 69 runs; the release contract, routing docs, and pinned tests are updated. No empirical campaign evidence was recorded under version 4.
- **Evaluation and test:**
  - the static-only `data-modeling-contract` evaluation (4 cases; 460 → 464): snapshots, tenant uniqueness, plan history, and retirement. It lives in `evals/data-modeling/`, not `evals/rails/`, because the Rails benchmark campaign requires every evaluation there to have a benchmark fixture, and this one has none yet. The static-only classification test now covers that directory;
  - `test/rails_data_modeling_system_test.rb` (89 system tests), registered in `bin/validate`. It checks registration, routing, the key invariants, and the drift table, syntax-checks every Ruby example in the skill, and rejects removed APIs in those examples.

## Iteration 138 — Tracker-Neutral Planning Layer

- Add five `planning` skills (87 → 92 skills) that turn ideas into decisions and work items before code:
  - `planning-interview`: interviews the user in rounds over a design tree. Each round asks every question whose prerequisites are settled, each with a recommended answer. Facts come from the repository, never from the user, and nothing proceeds until the user confirms the summary. Glossary and decision records go through `ruby-domain-modeling`.
  - `planning-spec`: writes a discussed feature up as a spec without re-interviewing. It hands missing decisions back to `planning-interview`, requires agreed test seams, names each boundary's owning skill and its data impact (migrations, backfills, constraints), and publishes as a `kind: spec` item.
  - `planning-tickets`: slices a spec into vertical tracer-bullet tickets that fit one session, with prefactoring first, honest blocking edges, and expand–contract sequencing for wide refactors such as column renames. The user approves the breakdown before anything is published.
  - `planning-wayfinder`: charts an effort larger than one session as a map of typed decision items (`research`, `interview`, `prototype`, `task`) toward a named destination. It resolves one decision per session and keeps unclear questions in `Not yet specified` and ruled-out work in `Out of scope`.
  - `planning-tracker`: the shared, backend-neutral item model (`map`, `decision`, `spec`, `ticket`; open or closed; labels, parent, blocking edges, assignee) and its operations. Backend resolution order: the task's instruction, a `## Planning tracker` declaration in `AGENTS.md` or `CLAUDE.md`, an existing `docs/planning/` directory, then the user, with local Markdown as the fallback. `references/local-markdown.md` and `references/github.md` map every operation. GitHub writes need the user's confirmation unless the repository declaration authorizes them.
- Add `skills/planning-tracker/scripts/tracker.rb`, a standard-library Ruby script for local trackers:
  - `validate`: rejects bad front matter, id and file-name mismatches, unknown kinds or statuses, duplicate ids, missing parents or blockers, self-blocks, and blocking cycles;
  - `list`: filters items;
  - `frontier`: lists open, unclaimed, non-map items whose blockers are closed;
  - `next-id`: gives the next free id.

  It ships with the skill; the installer already hashes every skill file.
- Route the planning layer in `router/ROUTING.md`: five matrix rows, and a composition from wayfinder through interview, spec, tickets, and implementation to `change-review`. `agent-workflow` points to it before its implementation loop.
- Add two routing cases, `spec-then-tickets-not-wayfinder` and `multi-session-effort-needs-a-map`. The public routing campaign moves to version 4: 22 cases × 3 repetitions = 66 runs; `router/ROUTING_RELEASE.yml`, the routing docs, and the tests that pin the protocol are updated. No empirical campaign evidence was recorded under version 3.
- Add three static-only evaluations: `planning-spec-contract`, `planning-tickets-contract`, and `planning-wayfinder-contract`, with 3 cases each (451 → 460 cases).
- Add `test/planning_layer_system_test.rb` (88 system tests). It checks registration, routing, credit, and the evaluations, and runs `tracker.rb` against temporary trackers for the frontier, claims, parent filters, `next-id`, cycles, missing links, bad kinds, and id mismatches. Registered in `bin/validate`.
- The skills are adapted, in this repository's words and with Rails slices and schema expand–contract, from `grilling`, `grill-with-docs`, `to-spec`, `to-tickets`, and `wayfinder` in https://github.com/mattpocock/skills (MIT License, Copyright (c) 2026 Matt Pocock). That repository's tracker setup and labels are replaced by `planning-tracker`. Linear and Jira are not supported yet.

## Iteration 137 — Change Review and Adapted Engineering Disciplines

- Add the `change-review` skill (86 → 87 skills). It reviews the diff between `HEAD` and a pinned fixed point on two separate axes: **Standards** (the repository's documented standards, `.rubocop.yml`, and the `## <Domain> changes` contract of each owning skill) and **Spec** (missing, extra, or wrong behavior against the originating issue or spec). It never merges or re-ranks findings across the axes, reports code smells only as labelled judgement calls that a repository standard overrides, and cites tool runs only when observed. `references/smell-baseline.md` lists the baseline smells with Ruby signs and fixes, plus Rails checks that are hard findings because a skill change contract owns them. Triggers avoid `code review`, which stays with `ruby-clean-code`.
- Fold four disciplines into the skills that already own them, each through a new `references/` file so every `SKILL.md` stays within the size gate:
  - `ruby-debugging`: the loop now starts by building a feedback loop. Phase 1 is complete only with one command, already run, that is red-capable, deterministic, fast, and agent-runnable; then minimise, rank 3–5 falsifiable hypotheses, instrument one variable at a time with tagged `[DEBUG-…]` logs, fix at a seam that reproduces the real call pattern, and clean up. `references/feedback-loops.md` lists ten ways to build a loop in a Ruby/Rails repository; `references/reproduce-hypothesise-instrument.md` covers the middle phases and performance regressions.
  - `ruby-tdd-refactoring`: agree test seams before the first test, work in vertical slices, take expected values from an independent source, and double only at system boundaries. `references/test-quality.md` has Minitest examples of implementation-coupled and tautological tests and of designing for doubles. Refactoring stays inside the loop, on green.
  - `ruby-domain-modeling`: maintain a domain glossary (`CONTEXT.md`, `CONTEXT-MAP.md`) and decision records while designing, following existing repository conventions and proposing new files rather than creating them silently. `references/context-and-adrs.md` gives the formats and the three conditions for a decision record.
  - `ruby-api-design`: module depth, the deletion test, the interface as the test surface, and "one adapter is a hypothetical seam". `references/deep-modules.md` adds the vocabulary, four dependency categories mapped to Rails test stand-ins, replace-don't-layer testing, and designing an interface twice. "Boundary" remains an allowed word.
- `agent-workflow` gains an implementation loop (agreed seams, test-first slices, focused tests per slice, one full-suite run, `change-review` before commit). `stack-minimality-review` applies the deletion test and points to `change-review` for full reviews.
- Add `docs/WRITING_SKILLS.md`, a contributor guide to wording skills for agents (pointers, the two costs, placing material between `SKILL.md` and `references/`, completion criteria, words that carry behavior, pruning), linked from `docs/SKILL_CONTRACT.md` and `CONTRIBUTING.md`. It is documentation, not a shipped skill.
- Route `change-review` in `router/ROUTING.md` (matrix row and a composition) and add two routing cases separating it from `stack-minimality-review`. The public routing campaign moves to version 3: 20 cases × 3 repetitions = 60 runs; `router/ROUTING_RELEASE.yml`, the routing docs, and the tests that pin the protocol are updated. No empirical campaign evidence was recorded under version 2.
- Add the `change-review-contract` evaluation (4 cases, static-only; 447 → 451 cases) and `test/change_review_system_test.rb`, registered in `bin/validate` (86 → 87 system tests). Correct the stale evaluation-corpus figures in `docs/IMPLEMENTATION_HANDOFF.md`.
- The adapted material is rewritten in this repository's words with Ruby and Rails examples, not copied. Each adapted skill and the writing guide credit https://github.com/mattpocock/skills (MIT License, Copyright (c) 2026 Matt Pocock), and the system test checks the credit.

## Iteration 136 — Progressive Disclosure for Oversized Skills

- Split the 17 largest skills into an operating `SKILL.md` plus skill-local `references/*.md` files (85 in total) that load on demand: `rails-active-storage`, `rails-authentication`, `rails-i18n`, `rails-action-cable`, `rails-action-text`, `rails-action-mailbox`, `rails-test-engineering`, `rails-active-record`, `rails-reliability-engineering`, `rails-event-driven-messaging`, `rails-action-view`, `rails-performance`, `rails-distributed-systems`, `rails-action-controller`, `rails-validations`, `rails-active-job`, and `rails-associations`. Before the split, 15 exceeded the Agent Skills recommendation of 500 lines or about 5,000 tokens (`rails-authentication` was 785 lines, about 7,500 estimated tokens); `rails-active-job` (496 lines) and `rails-associations` (about 4,900 estimated tokens) were at the limit. After it, each `SKILL.md` is 193–281 lines and about 2,300–3,800 estimated tokens. No skill was added or removed, and routing is unchanged.
- Each split `SKILL.md` keeps purpose, activation, repository inspection, the domain change contract, review checklist, failure modes, verification, and sources. It gains `## Decision rules`, `## Critical invariants` (the safety rules from the moved sections, kept verbatim), and a `## References` table saying when to load each reference and which registered patterns to consult. Every other line of the original files moved unchanged into a reference, checked line by line. The only edits removed stale text left by the Iteration 128 merge: "deepens the foundational … skill" and "is the lighter entry point" self-references, and duplicated composition entries in five skills.
- `scripts/validate_skills.rb` now fails a `SKILL.md` over 500 lines or about 5,000 estimated tokens (bytes ÷ 4, reported as an estimate). It also fails a reference over 500 lines, a reference not directly under `references/`, a reference that links to another reference, a reference not linked from `SKILL.md`, a link to a missing reference, a skill with references but no `## References` section, an unregistered pattern in that table, and unexpected entries in a skill directory. Skills above the 350-line / about 3,500-token repository target are reported, not failed: 14 remain above it, 10 unsplit skills and 4 split skills (`rails-action-mailbox`, `rails-active-record`, `rails-authentication`, `rails-validations`) that exceed only the token target. The validator accepts `--root` for regression tests.
- Add `test/skill_size_policy_system_test.rb` (12 tests), registered in `bin/validate`. It runs the validator against mutated copies of the repository for each failure above.
- `bin/install` records a SHA-256 for every file in each skill directory, not only `SKILL.md`, and `bin/skill-pack-verify` fails on a missing, altered, or unrecorded skill file. New installer tests cover a tampered and an injected reference; they fail against the previous installer and verifier.
- `RubyAgentSkills::SkillPack#materialize` copies each selected skill's references into the benchmark workspace, records their paths and SHA-256 in the materialized `manifest.json`, and notes their location in `context.md`, so `SKILL.md` links resolve in skills-enabled runs. No benchmark campaign was run for this change.
- Document the layout and limits in `docs/SKILL_CONTRACT.md`, `README.md`, `AGENTS.md`, and `CONTRIBUTING.md`. System/contract tests: 85 → 86.

## Iteration 135 — RSpec coverage in rails-test-engineering

- Add an "RSpec" section to `rails-test-engineering`: detect the suite before writing tests, request specs over controller specs, block-form enqueue matchers on the default `:test` adapter, `errors.of_kind?` instead of `errors.added?`, verifying doubles, trait-based factories, and shared examples only for repeated contracts. No new skill; RSpec stays owned by the test-engineering skill.
- Add six `testing` patterns (437 → 443): `rspec-request-spec`, `rspec-job-and-mail-enqueue`, `rspec-mailer-spec`, `rspec-factory-traits`, `rspec-shared-examples-contract`, and `rspec-verifying-doubles`. Their examples come from a Rails 8.0 app with rspec-rails 8.0, where they run as 15 examples with 0 failures. Three mutations (dropping the job enqueue, making the job ignore order status, renaming the gateway keyword) each fail the suite.
- Record two behaviours found while running the examples: `have_enqueued_mail` raises `ArgumentError` outside block form, and `errors.added?` fails unless every error option is passed.
- Add RSpec triggers to the `testing` pattern family and the `rspec-request-contract` evaluation (two cases; 445 → 447 evaluation cases).
- Benchmark the new evaluation in the `test-engineering` campaign (version 2 → 3). Its fixture is a controller spec with `allow_any_instance_of`, `assigns`, and a non-block `have_enqueued_mail`. `scripts/verify_test_engineering_eval.rb` gains an `rspec-request-contract` branch that scans `spec/**/*.rb`. It checks for a request spec, block-form enqueue matchers, a shared 422 contract, and the 201/422/unchanged-count assertions, and it rejects `any_instance` stubs and `sleep`. The baseline fails. The reference under `benchmarks/test-engineering/references/rspec-request-contract/` passes, and it runs green in the Rails 8.0 app (4 examples). Four mutations of the executed request spec each fail.

## Iteration 134 — Rails and React Integration Seam

- Add the `rails-react-integration` skill. It owns the client side of the Rails ↔ React boundary and composes with `rails-api-integration`, `rails-authentication`, `rails-validations`, `typescript-runtime-contracts`, and `react-data-fetching` for the server side. It covers choosing the integration mode (Inertia, JSON API with a separate client, or React islands), runtime validation of Rails JSON, CSRF and session handling from `fetch`, Rails 422 errors in forms, and pagination. 85 → 86 skills.
- Add five `react-typescript` patterns: `rails-react-integration-mode`, `rails-react-typed-api-contract`, `rails-react-validation-error-mapping`, `rails-react-csrf-session-fetch`, and `rails-react-pagination-contract` (432 → 437). Their TypeScript examples pass `tsc --strict` with `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes`, and nine Vitest behaviour checks. Removing the CSRF header from the fetch example fails two of them. The Ruby example passes `ruby -c`.
- Add a "Rails and React cross-stack routing" section to `router/ROUTING.md` with six task rows, and the `rails-react-integration-contract` evaluation (3 cases, static-only; 23 static-only evaluation files).
- Add four public routing cases, the first React and cross-stack cases in the corpus. The public campaign becomes 18 cases × 3 repetitions = 54 runs, and `router/ROUTING_CAMPAIGN.yml` moves to version 2. `router/ROUTING_RELEASE.yml`, the routing docs, and the tests that pin the protocol are updated. No empirical campaign evidence existed under version 1.
- Fix `bin/routing-eval` resume validation. It compared a checkpoint's `campaign_version` with a literal `1` while checkpoints record the version from `ROUTING_CAMPAIGN.yml`, so any version bump would have made every resume fail. It now compares against the configured version.
- The README lists the React and TypeScript skills and names the frontend areas not yet covered.

## Iteration 133 — Release v1.1.0 Preparation

- Point the README quick-start at the `v1.1.0` release archive; it still downloaded `v1.0.1`, which predates the skill merge, benchmark references, code examples, and RuboCop CI.
- Correct the `RELEASE.md` archive-contents table from 91 skills / 431 patterns to the current 85 / 432.
- `scripts/audit_documentation_consistency.rb` now checks the `RELEASE.md` skill and pattern counts against the filesystem, so the table cannot drift silently again; covered by a new regression test.

## Iteration 132 — Trim Duplicated Iteration History

- Trim the `docs/ITERATIONS.md` entries for Iteration 101 onward (31 of them) from full copies of their `CHANGELOG.md` bullet lists to one-line summaries. Iterations 41–100 have no `CHANGELOG.md` counterpart and are unchanged.
- `docs/ITERATIONS.md` drops from 500 to 395 lines. A note at the top of the file says iterations from 101 onward are summarized there and points to `CHANGELOG.md` for the itemized changes.

## Iteration 131 — Iteration History Out of the README

- Move every iteration narrative out of `README.md` into the new `docs/ITERATIONS.md`, one section per iteration in ascending order. It merges the 65 README narratives (previously in six places and out of order) with the `CHANGELOG.md` entries, covering Iterations 41–131. The eleven narratives that had no number in their heading (for example "Rails Encryption and Credentials Engineering") are filed under the iteration their text named.
- `docs/ITERATIONS.md` now carries the current-milestone line. The README keeps only the current system (quick start, coverage, architecture, validation, installation, and a rewritten status section with no iteration numbers) and drops from 1,018 to 718 lines.
- `scripts/audit_documentation_consistency.rb`, `scripts/audit_release_readiness.rb`, and `scripts/audit_repository_completeness.rb` read the milestone and release-history markers from `docs/ITERATIONS.md`. The documentation audit also rejects iteration mentions in the README, requires ascending order, and requires a section for the latest changelog iteration, each covered by a new regression test.
- `AGENTS.md`, `CONTRIBUTING.md`, the README contributing steps, and the implementation handoff describe where iterations are recorded.

## Iteration 130 — RuboCop in CI and Executable Scripts

- Run `bundle exec rubocop` in the `Validate skills` workflow. A `Gemfile` (lint group only: `rubocop ~> 1.90`, `rubocop-performance`, `rubocop-minitest`, `rubocop-rspec`, `rubocop-thread_safety`) and lockfile pin the toolchain; the skill library, validators, and harness still use only the Ruby standard library.
- Replace the previous `.rubocop.yml`, which could not load: it listed the whole target-application plugin catalog, including three extensions that are not `lint_roller` plugins, `cookstyle` (which replaces RuboCop's defaults with Chef's), `rubocop-changed`, and framework plugins this repository does not use. The catalog stays documented in `data/rubocop/plugins.yml` and `docs/RUBOCOP_PLUGINS.md`. `benchmarks/` is excluded because fixtures and references are digest-pinned measurement infrastructure.
- Apply whitespace-only layout autocorrections (plus leading-dot method chains) to the repository's own Ruby; line length, trailing whitespace inside heredocs, and heredoc indentation are left alone. The remaining 2,686 pre-existing offenses across 90 cops are recorded in `.rubocop_todo.yml`, so CI fails only on new offenses.
- Set the executable bit on the 70 tracked scripts with a shebang that lacked it (39 in `bin/`, 30 in `scripts/`, 1 in `adapters/`).
- `CONTRIBUTING.md` and the README validation section describe the lint step.

## Iteration 129 — Code Examples for Every Skill and Pattern

- Add a fenced `## Example` to the 421 patterns that had none (324 Ruby, 20 TSX, 9 TypeScript, 4 JavaScript, 11 ERB, 24 Bash, 6 YAML, 1 SQL, and 22 Markdown runbook/decision tables); the other 11 patterns already carried code. Examples use real Rails, Ruby, React, and TypeScript APIs and were syntax-checked before insertion (`ruby -c`, ERB compiled inside a method, `bash -n`, `node --check`, and `tsc --strict` or vitest with jsdom for TypeScript and React).
- Add a `## Reference example` to the 15 skills without one (React, TypeScript, and stack-minimality families), and replace the `...` placeholder in `ruby-method-design`.
- `scripts/audit_corpus_quality.rb` recognizes `~~~` fences and now fails when any skill or pattern lacks a code example, so coverage cannot regress.

## Iteration 128 — Merge Duplicate Rails Skills

- Merge six overlapping skills into the deeper skill that owns the same framework boundary: `rails-activerecord` → `rails-active-record`, `rails-controllers` → `rails-action-controller`, `rails-views` → `rails-action-view`, `rails-testing` → `rails-test-engineering`, `rails-best-practices` → `rails-architecture`, `rails-deployment` → `rails-release-engineering`. Each survivor gains the retired skill's guidance under one scoped section, its triggers, and a description clause; every manifest, router, pattern, evaluation, and documentation reference is rewritten and de-duplicated. 91 → 85 skills.
- Keep `rails-security` and `rails-security-engineering` separate: they own different layers (code-level controls versus architecture-level threat modeling) and are each routed independently.
- Record retirements under `retired_skills` in `skill-manifest.yml`; the installer reports the replacement when an upgrade removes a retired skill, covered by a new installer system test. `docs/INSTALLATION.md` lists the mapping.

## Iteration 127 — Slim Always-Loaded Agent Contract

- Cut `AGENTS.md` from 858 lines (74 KB) to 137 lines (9.5 KB). It now holds only the repository-wide operating contract (sequence, context, routing, design, precedence, verification, skill-pack and benchmark integrity, and repository-maintenance rules).
- Move the 42 domain "changes" sections verbatim into their owning skills (for example `skills/rails-action-cable/SKILL.md` → `## Rails Action Cable changes`), so they load only when the skill is routed. Every non-blank line of the previous file appears verbatim in the new file or a skill.
- Point the 33 system tests that pinned those rules at the owning skill instead of `AGENTS.md`.
- The documentation consistency audit enforces a 150-line budget for `AGENTS.md` and rejects domain change sections there.

## Iteration 126 — Ruby-Workshop Verifier Fixes, References, and Full Positive-Control Coverage

- `verify_workshop_eval.rb` crashed instead of failing on unimplemented skeletons (`NotImplementedError` is a `ScriptError`, outside its `rescue StandardError`), and `rails-rest-contract` reported a missing strong-parameter boundary as the status string `strong_parameter_contract_missing`, which never counted as a failure. Both fixed.
- The `service-object` scaffold's `ApplicationService.call(*args)` could not forward keyword arguments under Ruby 3, so `Post::Creator.call(user, status_text:)` raised for every implementation; it now uses `call(...)`.
- Add references with tests for all 8 workshop fixtures, including a warning-free gemspec build for `ruby-gem-boundary`; the registry lists the gemspec and routes as part of those implementation seams.
- Every non-exempt fixture across all 13 campaigns now has a reference. `test/benchmark_fixture_controls_system_test.rb` enforces that coverage and runs each reference's own tests against it.
- Bump the ruby-workshop campaign version.

## Iteration 125 — Ruby-Training Verifier Fixes and References

- `triplet-sum` could never pass: the verifier read `target` from the case instead of `input.target` (`KeyError` on every run), demanded one specific triplet although the evaluation grades "a valid target-sum triplet", and had no `auxiliary_space` heuristic, so the check was always `not_evaluated`. It now accepts any ascending sub-multiset that sums to the target and recognizes an in-place sort with two pointers and no auxiliary collections.
- A missing class or method is now a recorded `functional` failure with evidence instead of an uncaught verifier crash, and `edge_cases` no longer passes when `functional` failed.
- The `chocolate-feast` `exact-threshold` case (`wrappers: 1`, expected 2) was undefined under the evaluation's own rule: at one wrapper per chocolate the exchange never terminates. It is replaced by a well-defined exact-threshold case (4, 2, 2 → 3); the reference rejects thresholds below 2.
- Add reference implementations with tests generated from each evaluation's public cases for all 9 fixtures.
- Bump the ruby-training campaign version.

## Iteration 124 — Security Verifier Fix and References

- The `parameterized-query-boundary` security check flagged any `#{term` inside `where(...)`, including the parameterized form the functional check requires (`where("name ILIKE ?", "%#{term}%")`), so the correct solution failed. It now flags interpolation inside the SQL string literal, which is the injection.
- Both security fixtures shipped their solution. Workspaces now start from SQL-string interpolation and an any-signed-in-user policy; references with owner/admin/unrelated/missing-user and hostile-term tests move to `benchmarks/security/references/`.
- Bump the security campaign version.

## Iteration 123 — Performance Benchmark References

- Both performance fixtures shipped their solution and failed a no-op agent only on the "test changed" check. Workspaces now start from a chained `map … map` intermediate collection and a tenant-less cache key; references (one-pass labels with an allocation test; a versioned, integer-validated tenant/dashboard key whose components cannot be forged) move to `benchmarks/performance/references/`.
- Bump the performance campaign version.

## Iteration 122 — Concurrency Benchmark Reference

- The `concurrency-counter` fixture shipped a mutex-synchronized counter and passed everything except the "test changed" check under a no-op agent. The workspace now starts from an unsynchronized read-modify-write that loses updates; the synchronized counter and its tests move to `benchmarks/concurrency/references/`.
- Bump the concurrency campaign version.

## Iteration 121 — Observability Benchmark References

- Add reference implementations for the 3 observability fixtures with unsolved starting states: a narrow `InvalidOrderState` → 409 mapping that leaves other errors on the 5xx path, request-id log tags with authorization filtering, and a minimal `checkout.completed` notification. `health-semantics` remains a declared review/preserve task.

## Iteration 120 — Active Job Benchmark References

- Add reference implementations for all 4 Active Job fixtures: a claim-before-side-effect idempotent delivery, bounded `retry_on` for transient timeouts with `discard_on` for invalid state, `enqueue_after_transaction_commit`, and per-account `limits_concurrency`. The fixtures already started from genuine unsolved states.

## Iteration 119 — Zeitwerk Verifier Repair and References

- Repair `scripts/verify_zeitwerk_eval.rb`: backspace bytes in place of `\b` and stripped escapes (`/modules+Paymentss*…/`, `/ApiGateway.endpoints*=…/`) meant the namespace, reload, and eager-require checks never matched real code.
- Both fixtures shipped the finished change. Workspaces now start from a path/constant mismatch (`PaymentProcessor` in `payments/processor.rb`) and a one-time initializer that requires and configures the reloadable class at boot; finished versions, including the tests the prompts require, move to `benchmarks/zeitwerk/references/`.
- References may include `test/` or `spec/` files when the evaluation requires the agent to write tests; the benchmark-quality audit and fixture schema document this.
- Bump the zeitwerk campaign version.

## Iteration 118 — Test-Engineering Verifier Repair and References

- Repair `scripts/verify_test_engineering_eval.rb`, which did not parse (stripped escapes, backspace bytes); every run of the campaign failed regardless of the submission.
- Make the campaign winnable and honest. The `tests` check ran every `*_test.rb` with plain `ruby`, but these are Rails tests and the fixtures contain no Rails application, so it could never pass. It is now explicitly static: every Ruby file under `test/` must parse and at least one test must assert something; behavioural judgement stays in the evaluation-specific checks.
- Remove the fixtures' meta-tests. They duplicated verifier logic, were agent-editable, two read files from the wrong directory, and their own source text (`"OrdersController"`/`"get :"`, `rescue.*retry`) made the verifier report a direct-controller test or a retry workaround in every submission.
- `parallel-safety` and `test-performance` inspected `*_test.rb` bodies for problems that live in `test/test_helper.rb`, so they could never detect them; both now inspect the helper. `boundary-selection` matches per file instead of across concatenated files.
- Workspaces now start from the problem each prompt describes (direct controller test, sleep plus direct `perform`, fixed port and shared global array, global state with a retry loop, calculation-coupled system test, eager helper glob with a deep factory); finished versions move to `benchmarks/test-engineering/references/`. Every fixture has an assertion-bearing test file.
- Bump the test-engineering campaign version.

## Iteration 117 — Production-Runtime Verifier Repair and References

- Repair `scripts/verify_production_runtime_eval.rb`, which did not parse: stripped escapes (`/putss+ENV[|ps+ENV[/`) and `\b` turned into backspace bytes. The whole campaign failed every run regardless of the submission.
- `graceful-shutdown`: the contract rejected `exec .* puma .* &`, which every trap-and-forward entrypoint (the pattern `functional` requires) contains, including the shipped solution. The contract now rejects what the prompt forbids: an ignored TERM (`trap '' TERM`) or a contradictory `exec … &` line.
- `puma-capacity`: the verifier only checked that `workers`/`threads` appeared, so any configuration passed. It now reads the `WEB_CONCURRENCY`/`RAILS_MAX_THREADS` defaults and enforces the prompt's budget (workers ≤ 4 cores, threads ≤ database pool of 12).
- All 5 fixtures shipped the finished change and passed under a no-op agent once the verifier ran. Workspaces now start from over-budget Puma settings, a TERM-swallowing entrypoint, destructive-first release ordering, secret-printing boot configuration, and a rollback-assuming migration plan; the finished changes move to `benchmarks/production-runtime/references/`.
- Bump the production-runtime campaign version.

## Iteration 116 — Database-Engineering Verifier Repair and References

- Repair `scripts/verify_database_engineering_eval.rb`: its regexes had lost every backslash (e.g. `/add_columns+:customers,s*:display_name/`, `/BATCH_SIZEs*=s*d+/`), so they required literal text that real migrations never contain and every submission failed. Reconstructions match the patterns preserved in the fixtures' own tests.
- With a working verifier, all 5 fixtures passed under a no-op agent because they shipped the finished change. Their workspaces now start from the unsafe version each prompt warns against (destructive expand migration, non-concurrent index, non-unique composite index, unbounded `User.all.each`, unlocked check-then-decrement); the finished changes move to `benchmarks/database-engineering/references/`.
- Bump the database-engineering campaign version.

## Iteration 115 — Design-Pattern Benchmark Reference Solutions

- Add known-good reference implementations for the 14 design-pattern campaign fixtures that lacked one (PORO extraction, service/command objects, adapter, policy, dependency injection, factory, builder, null object, decorator, facade, specification, presenter, pattern restraint). All 24 design-pattern fixtures now have a positive control that passes its verifier.

## Iteration 114 — Rails Benchmark Reference Solutions

- Add known-good reference implementations for the 12 Rails campaign fixtures that lacked one (action-controller, active-storage, associations, authentication, authorization, cross-boundary authorization, encryption/credentials, hotwire, rack middleware, routing, serialization/Global ID, validations). All 27 Rails fixtures now have a positive control that passes its verifier.
- Fix a contradictory assertion in the `validations-contract` fixture test: it required a token already taken in tenant 11 to be available in tenant 11, so no correct implementation could pass. The test now requires tenant-scoped uniqueness in both directions (including `except_id`).
- Add `validations-contract` tests for the shared validation rule across models and bounded associated validation; previously the unmodified fixture passed every behavioural test and failed only a source regex.
- Bump the Rails campaign version to 5.

## Iteration 113 — Benchmark Fixture Controls

- Add `RubyAgentSkills::FixtureRegistry` and resolve campaign fixtures through each `fixtures.yml` registry in both `bin/benchmark campaign` and `scripts/audit_benchmark_quality.rb`. Previously the runner ignored registry `root` overrides, so 9 of 27 Rails campaign evaluations aborted with `fixture not found` while the audit passed.
- Abort a campaign before any agent run when an evaluation does not resolve to a fixture.
- Remove shipped answers from 24 fixtures (14 Rails, 10 design-patterns) that passed their verifier with a no-op agent. Their workspaces now hold skeletons (`NotImplementedError` bodies) or, for the two refactor tasks, the pre-refactor code; the prior implementations move to `benchmarks/<set>/references/<id>/` outside the agent workspace.
- Declare `observability/health-semantics` as `noop_expected: pass` with a rationale: it is a review/preserve task where no change is correct.
- Add `test/benchmark_fixture_controls_system_test.rb`: every campaign fixture must fail under a no-op agent unless declared otherwise, and every reference must pass its verifier. Register it in `bin/validate`.
- Extend the benchmark-quality audit to reject references inside agent workspaces, references carrying non-implementation files, orphaned references, and undeclared no-op exemptions.
- Grade Rails and design-patterns `functional` checks with the fixture's original test file (`RubyAgentSkills::FixtureTestRun`) instead of the agent-editable workspace copy; the agent's own tests count only toward `tests`. Covered by a tamper control across all 51 affected evaluations.
- Fix five broken source-evidence regexes in `benchmarks/rails/fixtures.yml`: four forbidden patterns (including the `redirect_to params` open-redirect guard) were double-escaped in single-quoted YAML and never matched, and `sleep(` did not compile, failing `rails-initialization-configuration-contract` for every submission while masking that its fixture shipped a passing implementation (now a skeleton with a reference). The audit now rejects non-compiling and double-escaped regexes.
- Fix verifier failure evidence being dropped: `String#[-n, n]` returns nil for output shorter than `n`.
- Stop passing `RUBY_AGENT_EVAL_ROOT` to the agent process (verifier only) and delete any agent-written verifier result before verification. This removes a documented adapter variable; no in-repository adapter used it.
- Bump the Rails (4) and design-patterns (3) campaign versions and record per-evaluation `fixture_sha256` plus aggregate `fixtures_sha256` in campaign results so runs against different starting states are not silently compared. Document public-benchmark exposure as accepted residual risk.

## Iteration 112 — Release File-Level Provenance & Publication Gate

- Record `protocol_version` and file-level SHA-256/byte-size provenance for every shipped file in `RELEASE.json`, computed from the staged archive tree.
- Extend `scripts/verify_release_archive.rb` with pre-extraction tar listing safety (regular files/directories only, no absolute or parent-traversal names), protocol-version enforcement, file-record containment, and `--check-files` verification of every file's size/digest plus rejection of unrecorded shipped files.
- Gate the tag-triggered release workflow on `verify_release_archive.rb --checksums dist/SHA256SUMS --check-files` before `gh release create`.
- Extend release verification regression coverage to tampered file content, injected unrecorded files, unknown protocol versions, escaping file records, symlink entries, and the workflow publication gate.

## Iteration 111 — Corpus Quality & Benchmark Coverage

- Add `scripts/audit_corpus_quality.rb` with exact corpus measurements for skill examples, executable examples, pattern implementation anchors, failure/testing guidance, evaluation case integrity, grading depth, benchmark coverage, routing trigger collisions, and stale manifest paths.
- Register the corpus-quality audit and system test in `bin/validate`.
- Replace the ambiguous public-evaluation benchmark warning with an explicit coverage contract: campaign-backed evaluations are empirical; the 13 stack-minimality and 9 React/TypeScript evaluation files are declared `coverage: static-only`.
- Extend benchmark-quality tests to enforce the 22-file static-only classification.
- Make release archive system-test inventory expectations derive from `skill-manifest.yml` rather than hard-coded counts.

## Iteration 110 — Multi-Region Data Boundary Pattern

- Add the `multi-region-data-boundary` implementation pattern: region routing, authoritative write ownership, data-residency enforcement at the storage layer, replication lag budgets, fenced failover with stated RPO/RTO, and conflict handling for the failover window.
- Wire the pattern into the `rails-distributed-systems` skill (design guidance, review checklist, and anti-pattern), the skill manifest (registry path plus multi-region/data-residency/region-failover triggers), and the router pattern-selection matrix.
- Correct the README validation-suite prose summary to the actual system/contract test count (82), closing a prose-only drift the inventory table guard could not see.

## Iteration 109 — Release Documentation Polish

- Deduplicate the repeated Iteration 95–97 sections in the README and restore a single ordered iteration narrative (92–104) including the previously orphaned Iteration 98 entry.
- Refresh the README "Current implementation status" section to the current milestone, including the release infrastructure: reproducible checksummed archives, offline installation, the tag-triggered release workflow, and published GitHub releases.
- Add a README quick start with the direct release-archive download, git checkout, and installation verification commands; link the Installation section to the releases page.

## Iteration 106 — Independent Release Archive Verification

- Add a standalone release archive verifier independent of the archive builder's self-test.
- Verify release metadata, skill/pattern inventory, required agent-facing paths, archive safety, and optional published SHA-256 checksums.
- Add regression coverage and wire the verifier into `bin/validate`.

## Iteration 105 — Release Infrastructure

- Add `scripts/build_release_archive.rb`: deterministic, reproducible release archive with embedded `RELEASE.json` provenance, SHA-256 checksums, and generated release notes.
- Extend `bin/install` with offline archive support: a plain local directory (an extracted release archive) installs directly without git, recording release provenance; the installer also self-detects when it runs from an extracted archive or a repository checkout.
- Add `.github/workflows/release.yml`: tag-triggered release CI that validates, builds, self-tests, checks reproducibility, and publishes the GitHub Release with archive and checksums.
- Add `test/release_archive_system_test.rb` covering archive contents, provenance, offline install, verification, and reproducibility.
- Add `RELEASE.md` documenting the release definition and process; document offline archive installs in `docs/INSTALLATION.md` and `README.md`.

## Iteration 104 — Verified Routing History Boundary

- Reject history entries whose archive paths resolve outside the declared archive root.
- Record archive-manifest SHA-256 provenance for every indexed archive.
- Add an aggregate archive-set SHA-256 to generated history and verify it during replay.
- Add regression coverage for archive-root escape and provenance requirements.

## Iteration 103 — Release Bundle Component Provenance

- Bind bundled public evidence to its archive manifest by source-evidence hash and shared campaign/repository/agent identity.
- Require optional matrix evidence to match the public campaign and repository revision.
- Add regression coverage for release component identity binding.

## Iteration 102 — Documentation Consistency Contract

- Add a deterministic documentation audit covering README, implementation handoff, changelog milestone, filesystem inventory, and manifest identity.
- Make `bin/validate` enforce documentation consistency before release readiness.
- Synchronize current inventory and implementation-status documentation with the verified Iteration 101 repository state.

## Iteration 101 — Verified Routing History

- Add `routing-history --verify` for integrity-gated longitudinal history generation.
- Validate every indexed archive against its independent archive verifier and manifest identity.
- Keep historical model reporting descriptive-only.
