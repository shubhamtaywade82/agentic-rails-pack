## Current work — Iteration 206

- [x] Iteration 206 landed: RFC 0001 Phase 5 — the repository renamed to agentic-rails-pack (all old URLs redirect; v1.6.0 line intact), current-facing identity switched, both companion packs re-pinned with tests green, and the evolution complete.

- [x] Iteration 205 landed: RFC 0001 Phase 4 — the staged evaluation harness (fresh-session boundary, Stage-3 failure-mode assertions, smoke campaign green end to end); inventory 642 evaluation cases / 127 system/contract tests.

- [x] Iteration 204 landed: RFC 0001 Phase 3 — the Rails AI operating-discipline skills (`rails-agents-md`, `acceptance-contracts`, `cross-session-memory`) registered with manifest entries, routing rows, and static-only contract evals; inventory 107 skills / 635 evaluation cases.

- [x] Iteration 203 landed: RFC 0001 adopted (Phase 0, PR #132) — the in-place evolution into agentic-rails-pack proceeds as the six-phase plan; the rename itself stays gated as Phase 5.
- [x] Phase 1 landed (PR #133): stack-pack manifest v1 + pack-side schema audit + contract test + docs/STACK_PACK_SCHEMA.md; system/contract tests 124 -> 125.
- [x] Phase 2 landed (PR #134): SDK conformance self-check (bin/stack-pack-verify, executable) + two-class conformance system test + the stack-pack-contract CI job; 11/11 CI checks green on the 3.2/3.3/3.4 matrix; system/contract tests 125 -> 126.

- [x] Iteration 184 landed: the `event-driven-messaging` campaign merged as PR #102 (four fixtures, controls green through the real verifier, main CI green on the merge commit).
- [x] Iteration 185 landed: the `distributed-systems` and `reliability` campaigns merged as PR #103 (seven fixtures, controls green through the real verifiers, main CI green on the merge commit).
- [x] Promote the seven Tier 2 contracts from `coverage: static-only` to campaign coverage (114 -> 121 campaign-covered evaluation files; static-only drops to 28 files / 66 cases).
- [x] Promote `isolation-level` into the `database-engineering` campaign (Iteration 186: fixture + pristine reference + registry-driven verifier grading; 121 -> 122 campaign-covered evaluation files). The corpus now has zero unbenchmarked evaluation files — every file is campaign-covered or explicitly static-only.
- [x] Run a real model campaign with an external agent adapter (Iteration 187, recorded-agent transport): seven evaluations across ruby-toolchain, ruby-gem-development, and database-engineering in both paired configurations, graded by the real verifiers through the ordinary campaign runner, with prompt/workspace/selection integrity guards and provenance recorded in `agent-recordings/recorded-model-campaign-v1/recording-set.yml`. The acting model is the repository's maintaining model, so the run validates the end-to-end protocol rather than neutral model difficulty; campaign coverage is a protocol, and this is the first real-model evidence for it.
- [x] Iteration 202 landed: the first full end-to-end pack review executed and all 66 findings (12 P1, 19 P2, 35 P3) fixed across skills, docs, manifest, router, MCP policy, installer, harness, and CI; the review log is `docs/E2E_REVIEW_2026-12.md`.
- [x] Iteration 202 follow-ups closed: `bin/cross-pack-verify` validates cross-pack seam `eval_cases` paths and its standalone default-root resolution was corrected (off-by-one found during clean-tree verification); `reusable-ruby-ci.yml` now tests Ruby 3.2, 3.3, and 3.4 after Ruby 3.2.9 was verified green locally.
- [ ] Run a recorded or live campaign with a neutral third-party model before claiming neutral model performance for any family; the Iteration 187 recordings are maintainer-model evidence by construction.
- [ ] Extend real-model recordings to the remaining campaign families (rails, design-patterns, ruby-workshop, event-driven-messaging, distributed-systems, reliability, isolation-level).
- [x] Recheck messaging, distributed-systems, reliability, and transaction-isolation coverage against the owning skills and patterns; do not create duplicate skills where existing routing ownership is clear. Done in Iteration 211: `rails-event-driven-messaging`, `rails-distributed-systems`, `rails-reliability-engineering`, and `rails-database-engineering` retain ownership. Six existing evals gained the missing registered-pattern references, and `evals/distributed-systems/distributed-lock-lease.yml` (5 cases, static-only) covers `distributed-lock`. The two remaining patterns, `structured-event-reporting` (observability) and `tenant-isolation-review` (security), gained static-only contract evaluations in Iteration 212.

# TODO

Historical recheck notes from Iterations 149–174 are retained below. Current repository state was refreshed for Iteration 183; do not treat historical branch/PR statuses in older entries as current.

Legend:
- `[x]` done. Items marked "on branch" are committed here and reach `main` when PR #100 merges.
- `[ ]` open. Each open item says whether it is blocked and by what.

## Main branch health

- [x] PR #100 is merged into `main` (verified from GitHub; Iteration 180 is present in the current changelog).
- [x] Current main has progressed through Iteration 182; the current inventory and evaluation families must be taken from the manifest and current validation output, not the older iteration notes.
- [ ] Run the full local validation gate against the Iteration 183 branch and preserve the result in the pull request. This execution environment can edit GitHub files but does not provide the repository checkout and runtime needed to claim `bin/validate` passed.

## PR #80 (Iterations 144–148)

- [x] Treat PR #80 as closed, not open. Verified closed and unmerged; its 233 commits are not on `main`.
- [x] Decide whether to re-land Iterations 144–148. Decision: superseded, not re-landed. All 43 files it touches exist on `main`. The 20 identical files and the 23 changed ones carry its added lines, or later replacements of them. The Iteration 144–148 entries are in `docs/ITERATIONS.md` and `CHANGELOG.md`.
- [x] If re-landed, run the full gate. Not applicable: nothing was re-landed.

## Validation coverage and documentation

- [x] Register or retire the two unscheduled tests. Done on branch. `test/react_agent_skills_deprecation_test.rb` and `test/version_constraint_test.rb` are in `bin/validate`. `audit_repository_completeness.rb` now requires every `test/*_test.rb` file to be invoked.
- [x] Remove the duplicate `bin/validate` invocations. Done on branch. No duplicate `ruby` commands remain, and `test/validation_gate_integrity_system_test.rb` rejects new ones.
- [x] Update stale README counts. Done on branch. README now says 450 patterns, 506 cases, and 108 system tests.
- [x] Update stale `docs/IMPLEMENTATION_HANDOFF.md` line 27. Done on branch. It now says 139 files / 506 cases, with the unbenchmarked exception stated.
- [ ] Do a manual provenance review. Partly done: a scan of the README, `RELEASE.md`, `docs/INSTALLATION.md`, `docs/PUBLISHING.md`, and `docs/SOURCE_COVERAGE.md` for present-tense claims found no stale ones. The handoff's Iteration 155 bullet now carries the v1.2.0 archive follow-up. Still open: the Iteration-level prose in `docs/ITERATIONS.md` and `CHANGELOG.md` is historical and was not reviewed line by line.

## Scheduled recheck

- [ ] Confirm the "Recheck Ruby Agent Skills" scheduled task is active. Blocked: `CronList` reports no jobs and no enabled routines are listed. The task may be stored by the Cowork desktop app, which these tools don't list. Check it in that app.

## Release record

- [x] Correct the Iteration 162 changelog entry. Done on branch. A follow-up bullet records that the v1.2.0 archive and `SHA256SUMS` were published on 2026-10-09. The original text is kept.

## Cross-pack documentation

- [x] Correct the `docs/INSTALLATION.md` collision wording. Done on branch. It now names the eight pinned collisions and the two deprecated skills that do not collide.

## Coding adapters (Iteration 173)

- [x] P1: Gate the unsafe coding defaults. Done on branch. Cursor, Antigravity, and OpenCode coding adapters refuse to start unless `RUBY_AGENT_UNSANDBOXED_CODING=1` is set exactly. The check runs before any CLI process starts. The bypass flags are unchanged inside the gate. Making coding use the providers' sandboxed modes is open: it needs live CLI verification (see the live smoke-test item).
- [x] P1: Document the disposable-environment requirement and residual risk. Done on branch in `docs/LOCAL_BENCHMARKING.md`, with a per-provider table, and linked from `docs/AGENT_ADAPTER_PROTOCOL.md`.
- [x] P1: Add tests for the safety gate. Done on branch. Tests assert that coding refuses without the opt-in, that the opt-in must be exactly `1`, and that refusal happens before the CLI is invoked. The tests do not prove filesystem confinement, which no adapter-level test can establish.
- [ ] P1: Run one-case live smoke tests for each provider. Blocked: this sandbox has `claude` but not `cursor`, `agent`, `agy`, or `opencode`, and no provider is authenticated here. Run it where those CLIs are installed and logged in, and preserve CLI version, model id, invocation, exit status, sanitized output, validation result, and verifier-isolation evidence.

## Routing output validation (Iteration 173)

- [x] P2: Validate response shape before normalization. Done on branch. `lib/ruby_agent_skills/headless_selection.rb` requires a non-empty string primary skill, an array of strings for secondary skills, and a non-empty reason. It replaces the `Array(...).map(&:to_s)` coercion.
- [x] P2: Add malformed-response regression tests for every provider. Done on branch. Eight malformed cases run against cursor, antigravity, and opencode, and each must fail without writing a result file.

## Provenance

- [ ] P2: Pin the `addyosmani/agent-skills` commit SHA. Blocked: the external pack is not installed in this sandbox (`~/.agents/skills` is absent), and no SHA is recorded anywhere in the repository. The SHA has to come from wherever the pack was installed.

## Benchmark integrity (Iteration 174)

- [x] Link the modeled bulk-import behavior to official Rails documentation. Done on branch. The eval's provenance comment cites the Rails 8.1.4 guide, "Active Record Callbacks", section "Skipping Callbacks", which names `insert_all`. The API reference page I checked does not document `insert_all`, so I did not link to it.
- [ ] After PR #100 merges, confirm the negative controls and the scope wording on `main`. Blocked on the merge. On the branch, the per-condition test passes: reference passes both conditions, naive fails both, and partial fails only `import_skips_hooks`. The eval title and prompt state successful-path scope only.

## Roadmap (issue #94)

- [x] P0: Build the repository fact gate. Done on branch. `lib/ruby_agent_skills/fact_manifest.rb` evaluates the four fact classes and blocks on task-critical inferred or unknown facts. `skills/agent-workflow/references/fact-gate.md` documents the contract. Limit: the library enforces the rule when a manifest is evaluated. Nothing in this repository makes an agent run it.
- [x] P0: Write the unified execution-control contract. Done on branch as `skills/agent-workflow/references/execution-control.md`, with six sections, each giving contract, mechanism, and evidence. It states which mechanisms this repository does not enforce, such as token budgets and host isolation.
- [x] P0: Add the six remaining adversarial fixtures. Done in Iteration 213: unsafe migration, context/schema hallucination, RSpec isolation failure, STI/polymorphic boundary, replica/shard consistency, and agent context gate. Each has a reference solution, withheld production-condition test, naive negative control, eval contract, campaign/registry/manifest registration, and count updates. Evaluation files rise from 178 to 184; evaluation cases rise from 684 to 696."
- [ ] P2: Run the real routing and coding campaigns, baseline-versus-skills experiments, the multi-model campaign, and the hidden benchmark. Blocked: this needs authenticated provider CLIs and model access, which this environment does not have.

## Review proposals (Iteration 201)

Source: the Rails AI evaluation review and the ci-agent continuous-maintenance proposal. Items are recorded with their actual status. "Blocked" names what is missing.

### Done on branch

- [x] Correct stale inventory counts in README (450 patterns and 557 cases), CLAUDE.md (120 system tests), PUBLISHING (446 patterns, 33 × 3 routing decisions), and the Rails coverage doc (28 evaluations, 268 cases). Current values: 454 patterns, 624 cases, 124 system/contract tests, 47 × 3 = 141 routing decisions, 29 Rails evaluations and 273 cases. `audit_documentation_consistency.rb` now computes these claims and fails on drift.
- [x] Declare `execution_model` for the 29 Rails fixtures (all `plain_ruby_model`) and enforce it in `audit_benchmark_quality.rb`. The Rails coverage doc states that these fixtures do not boot Rails, Active Record, Active Support or a database.
- [x] Make the Rails verifier's `tests` check fail when an agent-editable fixture test removes, edits or reorders an original assertion. Verified by a regression test: the previous verifier passed a weakened workspace test. Scope: Rails verifier only.
- [x] RA-001: deterministic review-unit selector, `bin/skill-review-next`. It selects exactly one registered skill per run and never calls a model. Limit: it reads the manifest and skill directories, and it does not run in CI.
- [x] RA-002 (partial): decision recorded. Finding classification, deduplication of unchanged findings, and a dedicated CI state branch for the ledger remain unspecified by the proposal, so they are not implemented as speculative APIs. The deterministic selector, ledger schema validation, and record-after-verification helper are implemented in `lib/ruby_agent_skills/skill_review.rb` and `lib/ruby_agent_skills/skill_review_ledger.rb`. Implement them only when the ci-agent finding schema is available.
- [x] Fix the Iteration 46 repository completeness inventory heading, which read as current. It is now labelled a historical snapshot.

### Open in this repository (not blocked)

- [x] Resolve overlapping ownership: `rails-security` / `rails-security-engineering`, and `rails-authorization` / `rails-cross-boundary-authorization-security`. Resolved by consolidation in Iteration 202: `rails-security-engineering` and `rails-cross-boundary-authorization-security` were folded into owning skill references and retired, with routing and manifest ownership kept in `rails-security` and `rails-authorization`.
- [x] Declare Rails compatibility floors for version-gated patterns. Done for 13 patterns whose code uses an API that appears in the introduced records: `>= 7.1` (password-recovery-contract, action-view-partial-contract, action-view-strict-locals), `>= 8.0` (active-storage-direct-upload, validation-error-contract, rest-resource, request-flow, active-model-validation-contract, action-controller-callback-contract, api-authorization-boundary, turbo-form-contract), `>= 8.1` (authorization-audit-composition), and `>= 7.2` (transactional-job-enqueue, whose boolean form needs 8.0 and whose `:always` form needs 7.2). Each floor follows a fenced code example that uses the API. The three patterns that already declared 8.1 are unchanged. Not declared, on purpose: `strong-parameters-contract` (it says "use `params.expect` where supported; otherwise require plus permit", so any floor would reject its own fallback), `scaffold-lifecycle` (convention prose), and `security-boundary-review` (a checklist table cell).
- [x] Declare Rails/Ruby compatibility for skills. Decision recorded: do not add whole-skill or per-section compatibility floors. Skills span multiple supported versions, so a whole-skill floor would incorrectly mark them unsupported; version-specific guidance remains labelled by section (`## Rails 8.1 current framework considerations`), and version-gated patterns retain their existing `compatibility` floors. The manifest does not support per-section floors, so none are added. Ruby floors: `Data.define` needs Ruby 3.2+, verified in the Ruby 3.2.0 announcement under "Other notable changes since 3.1". Six patterns that use it in code declare `ruby: ">= 3.2"`, enforced by the `ruby-data-value-object` record. Other Ruby language features are not yet recorded.
- [x] Add positive framework-version records to `framework-drift.yml`, with an `introduced:` section. Six records, each checked against the official Rails release notes, cite a section heading: `generates_token_for` (7.1, §2.3), strict locals (7.1, §2.10), `params.expect` (8.0, §5.3 Action Pack), `ActiveJob::Continuable` (8.1, §2.1), `Rails.event` (8.1, §2.2), and `credentials:fetch` (8.1, §2.5). One removed record: `config.active_job.enqueue_after_transaction_commit` (8.1 release notes §12.1). Enforcement (`FrameworkIntroducedCheck`) rejects contradictions only: a pattern whose frontmatter declares a Rails floor below the version of an introduced API it uses. Files that declare no floor are not flagged, because whether guidance needs a version is a judgment. Covered by `test/framework_introduced_records_test.rb`. Two records were not added because the release notes do not state them: `assert_queries_count` and Active Record Encryption (no body text in the 6.1 to 8.1 notes). `add_check_constraint` (6.1) is claimed by skills but is not in the 6.1 notes either, so it is unverified.
- [x] Defect found while verifying: `patterns/rails/transactional-job-enqueue.md` set `config.active_job.enqueue_after_transaction_commit = true` under a "Rails 7.2+" label. Rails 8.1 removed that key, and the 8.1 railtie excludes it from applied options, so the example is silently ignored and enqueue falls back to immediate. Rewritten as the per-job boolean (Rails 8.0+; 7.2 needs `:always`). The 7.2.0 source treats boolean `true` as adapter-dependent, not forced. `mailer-delivery-semantics.md` said "Rails 7.2+ default"; `load_defaults "7.2"` sets `:default`, which is adapter-dependent, so the comment now says so.
- [x] Grader fix: `scripts/verify_active_job_eval.rb` accepted any `enqueue_after_transaction_commit = true`, which includes the removed `config.active_job.` form (silently ignored on Rails 8.1). It now requires the per-job `self.enqueue_after_transaction_commit = true` in the source and fails the removed form explicitly. `test/active_job_transactional_enqueue_verifier_test.rb` has four cases; the two removed-form cases fail against the previous verifier. End to end, the benchmark reference workspace passes the functional check and the unsolved fixture fails it.
- [x] Extend the weakened-test check to the other verifiers that call `FixtureTestRun`. All seven fixture-graded verifiers (design-patterns, database-engineering, distributed-systems, event-driven-messaging, reliability, ruby-gem-development, ruby-toolchain) now fail their `tests` check when the workspace fixture test drops or alters an original assertion. Positive controls: replacing the first assertion of any fixture's workspace test is flagged in every one of the 38 fixtures in these families (0 misses). The reference controls caught a real collision: thirteen reference directories ship their own `test/test_solution.rb` at the fixture's path, so the controls overlay replaced the fixture test with a test that did not keep the original assertions. Each of those thirteen reference files now keeps the unchanged fixture test as a prefix and appends its reference test class, so the reference still runs and the rule holds; `test/benchmark_fixture_controls_system_test.rb` passes with the new check. Regression: `test/fixture_verifier_weakening_test.rb` runs each verifier on one representative fixture and fails against the previous verifiers. Database-engineering applies the rule only to `isolation-level`, the one fixture it grades with `FixtureTestRun`.
- [x] Real Rails application fixtures for `active-record-contract` and `authorization-contract`: bootable Rails 8.1.4.1 applications with their own Gemfile and lockfile, a verifier path that runs under `bundle exec`, and `execution_model: rails_application`, done in Iteration 210. The default `bin/validate` gate skips them unless `RUBY_AGENT_RAILS_FIXTURES=1`; the `rails-fixtures` CI job runs that gate and passed on GitHub Actions (run 49111931385).
- [x] Plain-Rails fixture conversion status: the current registry has five intentionally plain fixtures (`asset-build-contract`, `repository-completeness-contract`, `staff-principal-architecture-contract`, `application-bootstrap-contract`, `rails-node-backend-seam`), each with an explicit `execution_model_justification`. They do not need database-backed conversion; convert only if a future claim requires a booted framework.
- [x] Owner decision: whether to bump the Rails campaign id `rails-framework-public-v2` now that two fixtures changed content. Decision recorded: keep the existing campaign id and preserve content hashes in campaign evidence; no new campaign id is needed for the fixture conversions.
- [x] Decided: the `rails-fixtures` CI job installs Bundler 4.0.18 explicitly (commit `9ab42871`). The step fails if the installed Bundler differs or either fixture lockfile records another version. The job passed on GitHub Actions with Bundler 4.0.18 (run 49111931385).
- [x] Multi-session (Rails Stage 3-style) campaign: implemented by `bin/staged-campaign`, `evals/staged/multi-ticket-contract.yml`, and `test/staged_harness_system_test.rb`, with a fresh session per ticket, durable handoff, and the fresh-session boundary enforced by the harness.
- [x] Composed `rails-production-readiness` evaluation: implemented as `evals/rails/production-readiness-contract.yml`, referencing the domain owners (`rails-security`, `rails-database-engineering`, `rails-active-job`, `rails-production-runtime`, `rails-observability`, `rails-reliability-engineering`, `rails-test-engineering`) without adding a new large skill.
- [x] Context-consumption metrics: implemented in `lib/ruby_agent_skills/skill_pack.rb` and `lib/ruby_agent_skills/eval_runner.rb` (`skills_loaded`, `tokens_loaded`, `unused_context`), with coverage in `spec/eval_runner_encoding_system_spec.rb`.
- [x] Confirm whether Iteration 187's grading output exists. It does, but not in the repository: it is the CI artifact `recorded-model-campaign-v1` (112 KB, not expired) from the successful `recorded-campaign` run `39551480542` on `main`, and `agent-recordings/recorded-model-campaign-v1/` holds only `recording.json` files by design. Its `summary.json` reports all seven evaluations complete, with 3/3 passes on every dimension in both the baseline and skills-enabled conditions. Both arms are at ceiling, so this set shows no skill effect and cannot discriminate. Its provenance text names the acting model as "Z.ai GLM", while `docs/ITERATIONS.md` and the TODO describe it as the repository's maintaining model. That conflict needs an owner decision before the run is cited as maintainer-model evidence. Committing the grades to the repository is a separate decision and is not made here.
- [x] LeMans evaluated against its README (`github.com/rails/lemans`, MIT). Decision: not adopted. Its README requires Ruby 3.4+; this repository targets Ruby 3.3. Restoring test files is opt-in: the sample `restore: [test, bin]` line is commented out, and the README does not say what is restored by default or how the snapshot is taken. Our fixture-restore design already protects the functional grade, so adopting it would add a second grading path without closing a gap. The proposal's citation of `genai-io/awesome-agent-evals` as LeMans is wrong and should not be repeated.
- [x] RA-004 (partial): decided not to add the weekly `skill-quality-audit.yml`. Reason: push and PR CI already runs `bin/validate`, the Agent Skills spec check, and the governance audit on every change, so a weekly run would repeat the same checks. A schedule becomes justified only when a check depends on something that changes without a commit, such as an upstream spec pin or an external source. Revisit if that appears.

### Blocked: other repositories

- [ ] CA-001 (ci-agent): run the source-disclosure authorization check before any model request, and reject any proposed patch path outside the set of files shown to the model. Must be complete before any scheduled autofix is enabled. Blocked: `ci-agent` is not attached to this session, and GitHub access here is limited to `shubhamtaywade82/ruby-agent-skills`.
- [ ] CA-002 (ci-agent): generic `artifact-review` mode with a strict structured-finding schema. Blocked: same as CA-001.
- [ ] RA-003: weekly approved-issue correction through `fix-issue`. Blocked on CA-001, CA-002, and the path policy in the proposal.
- [ ] RA-004 (workflows): `skill-review.yml` and `skill-autofix.yml`. Blocked on CA-002, a pinned action commit SHA, and a short-lived GitHub App token. Do not use a personal access token.
- [ ] RA-005: paired multi-model review and correction evaluation, recording model tag, prompt version, tokens, latency, and accepted findings. Blocked: Ollama Cloud credentials, and the decision below.
- [ ] Deterministic finding classifier (eligibility by category, confidence, and file scope). Blocked on the CA-002 finding schema.
- [x] RFE and agentic-sdlc-kit integration, pack side: `rfe-mcp` (rails-flow-explorer) is catalogued in skills/agent-workflow/references/ruby-rails-mcp-tools.md (introspection alternatives, install-scope table, upstream source), eleven `rfe_*` tools are classified read-only in mcp/permissions.yml and `rfe_refresh_graph` is classified `filesystem_write` (approval-gated), mirroring agentic-sdlc-kit's code_index.refresh gate, and ruby_rails_mcp_companion_ecosystem_system_test.rb guards the entry. Verified the kit side too: agentic-sdlc-kit's registry and packages/core/src/stacks/skills-pack.ts stage mappings reference only skills that exist in this pack.
- [ ] agent-memory-kit integration. Still open; outside this repository.

### Decisions needed from the owner

- Attach `ci-agent` to this session so CA-001 can start?
- Approve sending public skill content to Ollama Cloud for review? The proposal's data policy assumes yes for this public repository, but that needs explicit approval. Until then, no model call is made.
- Provide Ollama Cloud credentials through the session's credential form when RA-005 starts.
