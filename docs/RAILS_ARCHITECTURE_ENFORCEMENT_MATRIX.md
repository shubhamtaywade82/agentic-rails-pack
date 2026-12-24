# Rails Architecture Enforcement Matrix

**Status:** Proposed enforcement map  
**Catalog version:** 1.0  
**Depends on:** [Rails Architecture Standards](RAILS_ARCHITECTURE_STANDARDS.md) and [Decision Catalog](RAILS_ARCHITECTURE_DECISION_CATALOG.md)

## Purpose

This matrix maps each RA-* standard to existing controls, expected consuming-repository configuration, CI placement, failure semantics, and known blind spots.

It deliberately distinguishes:

1. **Pack capability** — a skill, reference, pattern, evaluation, script, or tool catalog is present in agentic-rails-pack.
2. **Consumer adoption** — the application repository has installed/configured the tool and wired it into its own CI or developer workflow.
3. **Observed enforcement** — the relevant command actually ran against the target application and its result was recorded.

A pack capability is not evidence that a consuming application has adopted it. A green check in this pack's own CI is not evidence that an arbitrary Rails application satisfies the rule.

## Enforcement classifications

| Classification | Meaning |
|---|---|
| **Opt-in deterministic** | Existing tooling can return a machine-readable pass/fail result after the consuming app configures it. |
| **Runtime invariant** | The runtime or database rejects an invalid operation once the invariant is implemented there; this does not prove every required invariant exists. |
| **Project contract** | The application needs a project-specific contract/check (for example API, job, cache, or reconnect behavior). |
| **Hybrid evidence** | Tools detect or measure part of the problem; an agent/reviewer must interpret the result. |
| **Human decision** | The rule concerns ownership, trade-offs, or approval that cannot be safely reduced to a static check. |
| **Pack governance only** | The pack can validate its own routing/catalog/metadata but does not enforce the consuming application's runtime architecture. |

## Evidence status vocabulary

Every consuming-application check recorded against an RA-* rule uses one of these outcomes:

| Outcome | Meaning | Counts as passed? |
|---|---|---|
| `passed` | The named command/control ran against the recorded target revision and met its stated acceptance condition | Yes |
| `failed` | The control ran and found a violation or unmet condition | No |
| `not_configured` | The consuming repository has not adopted the control | No; report as a gap |
| `skipped` | The control was applicable but was not run for this change | No; report as unverified |
| `unavailable` | The control could not run because of missing tools, infrastructure, or access | No; report the blocker |
| `not_applicable` | The rule does not apply to this change, with a reason | Not applicable; retain the rationale |
| `risk_accepted` | An authorized owner accepted a documented residual risk/exception | Not a pass; it is an approved exception |
| `not_assessed` | The profile resolver mapped a control but no consuming-repository check has been executed yet | No; it is an initial planning state, not an observed outcome |

The profile resolver emits `not_assessed` in its initial enforcement plan. Replace it only after the consumer control runs and its evidence is recorded; do not treat resolver output as an enforcement result.

A check record should contain at least: rule ID, target repository and revision, tool/version, exact command or review artifact, outcome, result/evidence location, skipped/unavailable reason, owner, and exception reference where applicable. Never convert `not_configured`, `skipped`, or `unavailable` into `passed`.

Example review record:

```yaml
rule_id: RA-003
target:
  repository: example/rails-app
  revision: 0123456789abcdef
control:
  name: archspec
  version: "resolved from Gemfile.lock"
  command: bundle exec archspec check --check-todo
outcome: passed
evidence: artifacts/architecture/archspec.txt
owner: application-architecture
```

`risk_accepted` requires the exception fields defined in the standards catalog; an agent cannot approve its own exception.

## At-a-glance matrix

| Rule | Enforcement classification | Existing mechanism | Consumer adoption required? | Primary stage |
|---|---|---|---|---|
| RA-001 Runtime and repository context | Pack governance only / preflight evidence | Compatibility metadata, lockfile/runtime inspection, design-decision procedure | Yes | Preflight |
| RA-002 Capability ownership | Pack governance only | Skill manifest, routing contract and routing audit | Yes, agent routing | Preflight / review |
| RA-003 Dependency direction | Opt-in deterministic | ArchSpec, Packwerk, Zeitwerk checks | Yes | PR |
| RA-004 Explicit boundary contracts | Project contract | API/event schemas, request/consumer contracts, engine public APIs | Yes | PR |
| RA-005 Domain responsibility | Hybrid evidence | Reek, Flay, Flog/RubyCritic plus architecture review | Yes, for analyzers | PR / review |
| RA-006 Least-power abstraction | Human decision | S0–S3 IDD and S3 ADR/sign-off | Yes, process adoption | Design |
| RA-007 Database invariants | Runtime invariant + hybrid review | DB constraints, schema inspection, migration controls | Yes | Migration / runtime |
| RA-008 Production schema safety | Opt-in deterministic + hybrid | strong_migrations, migration status, expand/contract review | Yes | PR / release |
| RA-009 Transaction/concurrency semantics | Hybrid evidence | DB isolation/lock inspection, query/transaction evidence, concurrency contracts | Yes | Design / PR |
| RA-010 Replay-safe effects | Project contract + runtime invariant | Unique idempotency records, outbox/inbox, Active Job and messaging controls | Yes | PR / runtime |
| RA-011 Authorization boundaries | Hybrid evidence | Brakeman, authorization scopes/policies, abuse-case contracts | Yes | PR |
| RA-012 External trust/failure boundaries | Hybrid evidence | Brakeman, bundler-audit, API client contracts, SSRF review | Yes | PR |
| RA-013 API/event compatibility | Project contract | OpenAPI/Apipie artifacts, consumer contracts, schema/version review | Yes | PR / release |
| RA-014 Workload-based optimization | Hybrid evidence | Bullet, strict_loading, EXPLAIN, profilers and benchmarks | Yes | PR / performance |
| RA-015 Cache correctness/isolation | Project contract + hybrid review | Cache key/freshness contracts, targeted cache checks | Yes | PR / runtime |
| RA-016 File/object-storage lifecycle | Hybrid evidence | Active Storage boundary checks, Brakeman, provider/lifecycle review | Yes | PR / runtime |
| RA-017 Real-time recovery | Project contract | Action Cable contracts, reconnect/reconciliation checks | Yes | PR / runtime |
| RA-018 Operations and recovery | Hybrid evidence | Health endpoints, logs/metrics/traces, SLOs and runbooks | Yes | Release / runtime |
| RA-019 Time/locale/money correctness | Project contract + hybrid review | I18n and temporal/decimal contracts, database types | Yes | PR |
| RA-020 Modules/engines/shards/services | Hybrid evidence + human decision | ArchSpec, Packwerk, Zeitwerk, IDD/ADR | Yes | Design / PR |

## Rule-by-rule enforcement contracts

### RA-001 — Repository and runtime context first

**Classification:** Pack governance only / preflight evidence  
**Existing pack mechanisms:** `skill-manifest.yml` declares pack runtime compatibility; `rails-design-decision` requires repository inspection; `rails-production-runtime` and domain skills require version discovery. The pack compatibility checker validates pack compatibility, not every consuming application's Ruby/Rails support matrix.

**Consumer gate:**
- Record Ruby, Rails, database adapter/server, and relevant integration versions from the real checkout and lockfiles.
- Compare them with the app's declared support policy and the APIs used by the change.
- Run version-sensitive checks in the application's supported matrix.

**Fail policy:** Fail preflight when the runtime is unsupported or a proposed API is unavailable. Missing version evidence is **unverified**, not a pass.

**Blind spot:** A version number alone cannot prove that a particular API or adapter behavior is configured correctly.

### RA-002 — Respect capability ownership; do not duplicate skill boundaries

**Classification:** Pack governance only  
**Existing pack mechanisms:** `skill-manifest.yml`, `router/ROUTING.md`, routing cases and `scripts/audit_skill_routing.rb` govern the pack's skill routing. These do not inspect arbitrary Rails application source for capability duplication.

**Consumer gate:**
- Route the task to existing owner skills before editing.
- Record primary and supporting skill owners in the task plan/IDD.
- Keep framework details in their focused owner skill; compose skills rather than creating another catch-all layer.

**Fail policy:** Agent review should reject an unexplained duplicate skill/pattern boundary. A new capability requires an ownership and migration rationale.

**Blind spot:** No static tool can infer all organizational ownership or whether two abstractions represent the same business capability.

### RA-003 — Keep dependencies directed and boundaries acyclic

**Classification:** Opt-in deterministic  
**Existing pack mechanisms:** `rails-executable-architecture` documents ArchSpec for vertical layer constraints and Packwerk for horizontal package constraints; the pack includes the configuration template.

**Consumer gate:**
- For vertical boundaries, declare and run ArchSpec rules, including the shrink-only `archspec_todo.yml` baseline.
- For multi-domain packages, declare Packwerk dependencies/privacy and run `bundle exec packwerk check`.
- Run the applicable architecture checks in CI after ordinary static validation.

**Commands when installed/configured:**
```bash
bundle exec archspec check --check-todo
bundle exec packwerk check
```

**Fail policy:** New violations fail the PR. A legacy baseline may only shrink; do not expand it to excuse new violations.

**Blind spots:** ArchSpec and Packwerk enforce only declared rules. Packwerk core constant-reference analysis can miss duck-typed interactions and does not by itself provide engine/load-path/data isolation.

### RA-004 — Make cross-boundary contracts explicit

**Classification:** Project contract  
**Existing pack mechanisms:** `rails-api-integration`, `rails-event-driven-messaging`, `rails-engines-railties-engineering`, contract patterns and public-API guidance.

**Consumer gate:**
- Identify the boundary and owner.
- Define accepted input, output, error, authorization, compatibility and version semantics.
- Use the repository's API/event schema or contract test mechanism where one exists.
- For engines/packs, declare public APIs and reject private implementation reach-through.

**Fail policy:** PR review blocks an undocumented externally consumed or cross-domain contract change. Automated contract checks fail when the declared schema/consumer contract is violated.

**Blind spots:** A schema cannot fully establish domain ownership, permission semantics, or whether an error is meaningful to consumers.

### RA-005 — Keep domain invariants with their owner; orchestration at the use-case boundary

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** `rails-structural-analysis` covers Reek, Flay, Flog and RubyCritic; `rails-architecture` owns responsibility mapping and boundary review.

**Consumer gate:**
- Run configured structural analyzers on the relevant change or branch.
- Treat findings as candidates, not automatic proof of poor design.
- In review, identify who owns each invariant and whether the code coordinates multiple collaborators, transactions or side effects.

**Fail policy:** A structural score alone should not block a change. Block when the review establishes responsibility leakage or a configured branch-delta quality regression.

**Blind spots:** Metrics and smells do not determine the correct domain owner. Rails DSLs and conventional code can produce false positives.

### RA-006 — Use the least powerful abstraction that solves the demonstrated problem

**Classification:** Human decision  
**Existing pack mechanisms:** `rails-design-decision` defines S0–S3 scope, IDD reports, rejected alternatives, deterministic tie-breaking, two-cycle revision cap, and S3 ADR/ArchSpec requirements.

**Consumer gate:**
- S0/S1 follow the lightweight process defined by the skill.
- S2 requires the IDD before implementation.
- S3 requires the IDD, accepted ADR and applicable executable architecture update.
- Capture the concrete change pressure and why a simpler alternative is insufficient.

**Fail policy:** Do not begin an S2/S3 architectural implementation without its required approved design artifact.

**Blind spot:** The appropriateness of an abstraction depends on realistic variation, team ownership and reversal cost; no complexity score can safely decide it alone.

### RA-007 — Enforce durable data invariants at the database boundary

**Classification:** Runtime invariant + hybrid review  
**Existing pack mechanisms:** Active Record/database engineering guidance, database-constraint patterns, schema/constraint reviews, optional `db_validator` for legacy-row findings.

**Consumer gate:**
- Map each durable invariant to the applicable NOT NULL, unique, foreign-key, check or other database constraint.
- Audit existing rows before constraint rollout.
- Verify the database rejects invalid writes through every writer path.
- Keep model validation for useful application feedback; it is not a substitute for the database constraint.

**Fail policy:** Missing database enforcement for a required cross-writer invariant is a blocker. A constraint rollout that can lock or scan a large live table follows RA-008.

**Blind spots:** Database constraints only enforce invariants that have actually been modeled. `db_validator` compares persisted rows with model validations; it is not a universal business-rule inference tool.

### RA-008 — Evolve production schemas compatibly

**Classification:** Opt-in deterministic + hybrid  
**Existing pack mechanisms:** `rails-database-engineering`, `rails-git-hooks`, `rails-quality-gate`, the optional `strong_migrations` integration and expand/contract references.

**Consumer gate:**
- Add `strong_migrations` where appropriate and run its migration checks in the consumer's migration workflow.
- Review table size, locks, scans, index build strategy, backfill batching, mixed-version deploy overlap and forward recovery.
- Run schema/migration status checks in the release pipeline.
- Require explicit review for destructive/contract steps.

**Fail policy:** Dangerous migration findings fail the migration gate until a safe rollout is implemented or an authorized exception is recorded. A successful strong_migrations check is not a deployment-safety certification.

**Blind spots:** Tool coverage depends on the installed version/configuration. It cannot know all production data volumes, traffic patterns, deploy ordering or business rollback constraints.

### RA-009 — State transaction scope and concurrency guarantees honestly

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** Database engineering covers transactions, isolation, row locks, deadlocks and pools; distributed-systems guidance covers partial failure and reconciliation.

**Consumer gate:**
- Name the database connection/transaction boundary.
- Identify the invariant and concurrent writers.
- Inspect isolation/locking behavior for the target adapter/version.
- For multiple stores or providers, document partial-success handling and recovery; do not describe a local transaction as global atomicity.

**Fail policy:** Block claims of global atomicity without a real distributed protocol. Require a reviewed consistency/recovery model for cross-store operations.

**Blind spots:** Static inspection cannot prove runtime concurrency safety without workload and database-specific execution evidence.

### RA-010 — Make asynchronous work and side effects replay-safe

**Classification:** Project contract + runtime invariant  
**Existing pack mechanisms:** Active Job, event-driven messaging, distributed-systems, database engineering and idempotency/outbox patterns.

**Consumer gate:**
- Define message/operation identity and delivery semantics.
- Enforce deduplication with durable storage/unique constraints where appropriate.
- Couple committed state and event publication with an outbox where required.
- Define retry classification, bounded backoff, discard/dead-letter and reconciliation.
- Verify duplicate, delayed, interrupted and replayed execution using the application's behavior checks.

**Fail policy:** Irreversible or high-value side effects must not proceed without an idempotency/reconciliation contract.

**Blind spots:** Static code checks cannot prove all provider responses, retry interleavings or transport delivery guarantees. Exactly-once effects must not be inferred from job/broker names.

### RA-011 — Authorize at every execution and data-access boundary

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** Brakeman and bundler-audit are integrated in the pack's security workflow; `rails-authorization` owns policy/scope/tenant boundaries; security evaluation cases cover authorization and tenant-isolation review.

**Consumer gate:**
- Run Brakeman and dependency auditing in CI.
- Trace actor, action, resource and tenant scope through controllers, services, jobs, webhooks, downloads and Action Cable.
- Add application-specific negative/abuse-case verification at every exposed execution boundary.
- Review cache and signed-URL paths separately.

**Fail policy:** Confirmed authorization bypass, cross-tenant access or sensitive-resource exposure is a blocker. Scanner warnings require triage; suppressions need evidence.

**Blind spots:** Static scanners cannot generally prove object-level authorization or tenant isolation for all runtime data paths.

### RA-012 — Treat external systems as explicit failure and trust boundaries

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** Brakeman, bundler-audit, API integration/security skills, webhook and outbound-client patterns, SSRF threat-modeling guidance.

**Consumer gate:**
- Identify user-controlled input flowing to network, file, shell, redirect or provider sinks.
- Define outbound destination/protocol policy, DNS/IP and redirect handling where SSRF is relevant.
- Configure timeouts, bounded retries, provider idempotency, error normalization, rate limits and credential filtering.
- Run scanners and review findings in context.

**Fail policy:** Unbounded outbound access from untrusted input, missing authentication/signature verification, or unsafe retries of ambiguous non-idempotent operations block release.

**Blind spots:** Brakeman and dependency scanners do not replace egress controls, provider contract review, DNS-rebinding analysis or runtime network tests.

### RA-013 — Preserve API and event compatibility deliberately

**Classification:** Project contract  
**Existing pack mechanisms:** `rails-api-integration`, API/event schema patterns, Apipie as an optional documentation/validation tool, webhook and event compatibility guidance.

**Consumer gate:**
- Keep API/event schemas or explicit examples under version control.
- Compare changed schemas and semantics with known consumers.
- Verify additive evolution and deprecation windows.
- For asynchronous events, maintain compatibility during producer/consumer rolling deployment and message retention.

**Fail policy:** Breaking changes require an approved version/deprecation/migration plan. A docs-only change is not proof that consumers remain compatible.

**Blind spots:** Documentation generators do not necessarily detect semantic changes or enumerate unknown external consumers.

### RA-014 — Optimize queries and runtime from workload evidence

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** Bullet, Active Record strict loading, EXPLAIN/EXPLAIN ANALYZE, StackProf, ruby-prof, Benchmark/benchmark-ips, memory profiling and request/SQL attribution tools are documented in owning skills/data catalogs.

**Consumer gate:**
- Capture a representative baseline.
- Use query-count/N+1 detection for applicable endpoints.
- Inspect query plans for database bottlenecks.
- Profile CPU, wall time, allocations or memory when relevant.
- Re-measure after the change and record workload assumptions.

**Fail policy:** Performance targets fail only against agreed workload-specific budgets. Do not impose universal query-count or latency thresholds without a representative baseline.

**Blind spots:** A clean Bullet run covers only exercised paths and fixtures. EXPLAIN ANALYZE executes the query and needs a safety plan; benchmark values are environment-specific.

### RA-015 — Treat caches as derived, scoped, disposable data

**Classification:** Project contract + hybrid review  
**Existing pack mechanisms:** `rails-caching` defines key identity, freshness, invalidation, stampede, failure and tenant isolation; `rails-performance` requires evidence before caching.

**Consumer gate:**
- Record source of truth, key dimensions, freshness bound and invalidation trigger.
- Include every result-changing tenant/user/permission/locale/currency dimension.
- Define store miss/failure, stampede and mixed-version deploy behavior.
- Add app-specific checks for cross-tenant/user isolation and stale-state correctness.

**Fail policy:** A cache that can bypass authorization or return another tenant's/scope's data is a blocker. Undefined freshness for financially or operationally critical state is a blocker.

**Blind spots:** There is no general static proof that every cache key includes every semantic dependency.

### RA-016 — Protect file and object-storage lifecycle

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** `rails-active-storage` owns attachments, direct uploads, private delivery, processing, purge, mirrors and storage security; Brakeman supports static security review.

**Consumer gate:**
- Verify resource authorization before upload, attach, download and purge.
- Inspect provider ACLs, bucket policies, CORS, signed URL expiry, content validation, processing limits, retention and deletion.
- Verify reconciliation of orphaned attachments/uploads and storage migration where applicable.

**Fail policy:** Private data accessible without owner authorization, public storage accidentally enabled, or unbounded unsafe file processing blocks release.

**Blind spots:** A Rails code review cannot prove bucket IAM, CDN caching, lifecycle policies or provider durability without infrastructure evidence.

### RA-017 — Do not confuse real-time transport with durable state delivery

**Classification:** Project contract  
**Existing pack mechanisms:** `rails-action-cable`, Action Cable authorization/broadcast/reconciliation patterns, Action Cable evaluation fixture and observability guidance.

**Consumer gate:**
- Authorize connection identity and every subscription/stream.
- Version and minimize payloads; do not broadcast secrets or assume stream names authorize access.
- Define reconnect, missed-message recovery and authoritative state reconciliation.
- Use durable event storage when replay or delivery guarantees are required.

**Fail policy:** Critical state changes with no authoritative recovery path block release. Best-effort UI notifications may document their loss semantics.

**Blind spots:** A passing Action Cable contract fixture does not prove production connection capacity, adapter durability or client reconnection behavior.

### RA-018 — Design for operations, diagnosis, and recovery

**Classification:** Hybrid evidence  
**Existing pack mechanisms:** `rails-observability`, `rails-production-runtime`, `rails-reliability-engineering`, health/runtime tools and incident/runbook guidance.

**Consumer gate:**
- Define service-specific health/readiness semantics.
- Verify structured logs and correlation context while filtering sensitive values.
- Define SLIs/SLOs, actionable alerts, dashboards and runbooks for production-impacting features.
- Verify shutdown, recovery and rollback behavior where runtime topology changes.

**Fail policy:** A production-impacting feature without an owner, diagnostic signal or recovery path requires explicit risk review. Do not treat a basic boot endpoint as proof that all dependencies are ready.

**Blind spots:** Presence of instrumentation code does not prove that telemetry reaches a working backend, alerts are actionable, or an operator can recover the service.

### RA-019 — Model time, locale, and money using their real semantics

**Classification:** Project contract + hybrid review  
**Existing pack mechanisms:** `rails-i18n` owns locale resolution/propagation and formatting; Active Record/data-modeling/API skills own persistence and contract boundaries.

**Consumer gate:**
- Classify each value as date-only, instant, local appointment, duration or recurring civil-time rule.
- Preserve named IANA zones when regional intent matters and define DST gap/fold policy.
- Use decimal or integer-minor-unit arithmetic, explicit currency identity and rounding rules.
- Verify serialization and calculations against the consuming domain's supported zones/currencies.

**Fail policy:** Floating-point money, silent timezone assumptions, or undefined DST behavior for critical scheduling/financial operations block approval.

**Blind spots:** Static scans rarely infer whether a field represents an instant, wall-clock time, date or monetary amount correctly.

### RA-020 — Introduce modules, engines, shards, and services only for real boundaries

**Classification:** Hybrid evidence + human decision  
**Existing pack mechanisms:** ArchSpec/Packwerk, Zeitwerk checks, Rails Engines skill and templates, architecture fitness patterns, S0–S3 IDD/ADR governance.

**Consumer gate:**
- Establish bounded-context ownership, public API, allowed dependency direction, data ownership and transaction model.
- Use ArchSpec/Packwerk for enforceable dependency constraints and Zeitwerk/eager-load checks for loading contracts.
- Require IDD and ADR for S3 boundary creation; include operational and migration/reversal costs.
- Do not interpret an engine or pack as an automatic database/security boundary.

**Fail policy:** A new engine, pack, shard or service without an owner, public contract and accepted design rationale is blocked by the S3 process. Configured dependency violations fail CI.

**Blind spots:** Static dependency graphs cannot decide whether a business boundary is correct or whether a service split is worth its operational cost.

## Applying enforcement by consumer profile

Use [Rails Consumer Architecture Adoption Profiles](RAILS_CONSUMER_ARCHITECTURE_PROFILES.md) to determine which RA-* rules apply to the target application shape. Select exactly one base architecture profile and optionally compose the API/integration overlay. Requirements are accumulated through profile inheritance; a child can promote an inherited conditional rule but cannot weaken a parent's requirement. Conditional rules activate when their feature/risk is present. Profile selection does not make an unconfigured control pass and does not select command argv or a test framework.

## CI and lifecycle placement

| Stage | Required activity | Typical outcome |
|---|---|---|
| **Preflight** | Resolve runtime, inspect repository/ADR/owner skills, classify task scope | Stop if required context is missing or unsupported |
| **Design** | Produce S2/S3 IDD; obtain S3 ADR approval; map RA-* applicability | Approval gate for consequential decisions |
| **Edit loop** | Run the smallest applicable lint/static/loader checks | Fast feedback; avoid running every production diagnostic per edit |
| **Pull request** | Run the consumer's canonical quality gate, configured ArchSpec/Packwerk, security/dependency scans, migration checks, and project contract checks | Fail on new deterministic violations; triage evidence tools |
| **Release** | Re-check migration ordering, compatibility, secrets/configuration, readiness and rollback/forward recovery | No release with unresolved blocker risks |
| **Runtime** | Observe SLI/SLO, queue/db saturation, errors, cache, storage, replica/consumer lag and recovery | Alert and reconcile based on service-specific policy |

The consuming app should expose one authoritative quality-gate command and make local hooks call that command rather than duplicating the lint/security logic. The CI run remains authoritative because hooks can be skipped.

## Legacy adoption and exception policy

1. Inventory current violations before enabling a new architecture gate.
2. Establish a reviewed baseline only for existing debt; do not baseline new violations.
3. Enforce the standard for new/changed code immediately where the tool supports changed-code or shrink-only behavior.
4. Shrink legacy baselines over time. A baseline that grows is not a valid remediation.
5. Treat missing tool installation, skipped jobs, or absent telemetry as **unverified**, not passed.
6. Every exception records rule ID, affected path/boundary, rationale, evidence, residual risk, compensating control, accountable owner, approver where required, and expiry/revisit condition.
7. Security, tenant isolation, financial integrity, and production data safety exceptions require explicit authorized risk acceptance; an agent cannot self-approve them.

## Current pack-level coverage versus consumer enforcement

The repository contains the relevant owner skills, references, patterns, selected evaluations/fixtures, tool catalogs, and CI governance. Some pack-level governance and security checks run in this repository's own CI. Those checks validate this pack's assets and test fixtures; they do not automatically install or run ArchSpec, Packwerk, strong_migrations, Brakeman, Bullet, application contract checks, production SLO monitoring or provider policies in a consuming application.

Use the owner skill to configure the relevant control in the target application, then record the actual command, target revision, output and skipped controls in the change evidence. Do not report an unrun control as clean.
