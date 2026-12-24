# Rails Architecture Standards

**Status:** Proposed cross-skill baseline  
**Catalog version:** 1.0  
**Applies to:** Ruby/Rails repositories consuming this pack  
**Owners:** rails-architecture, rails-design-decision, rails-executable-architecture

## Purpose and authority

This document converts the architecture knowledge consolidated in Passes 5A–5T into a compact, reviewable set of standards. It is a cross-skill index and decision contract; it is **not a replacement for the owning skills** and does not create a second architecture skill family.

The owning skill remains authoritative for implementation details. This catalog states the invariant, points to the owner, and explains what evidence is expected. Where an accepted ADR or existing repository convention is stricter, follow it unless it conflicts with a higher-order security, data-integrity, or correctness requirement.

These standards do not mandate a particular service-object, repository, engine, queue, cache, API, or deployment library.

## Normative language

- **MUST**: required for changes within the stated applicability. A departure requires a documented reason and appropriate approval.
- **SHOULD**: the default recommendation. A different choice is acceptable when supported by concrete repository or workload evidence.
- **MAY**: an optional technique; use only when it solves a demonstrated problem.

## Severity and verification

Severity describes the consequence of a violation, not whether a check is automatically enforceable.

| Severity | Meaning |
|---|---|
| **BLOCKER** | Can violate security, data integrity, financial correctness, or irreversible production safety |
| **MAJOR** | Can cause significant coupling, reliability, compatibility, or operational risk |
| **REVIEW** | Design trade-off requiring evidence and judgment |
| **INFO** | Guidance or optimization opportunity |

Verification modes:

- **Deterministic**: a static or runtime check can decide pass/fail without architectural judgment (for example ArchSpec, Packwerk, schema constraints, or a version check).
- **Hybrid**: tooling supplies evidence, but a reviewer interprets it (for example query plans, security scanner results, dependency graphs, or performance profiles).
- **Agent review**: inspect code and explain the evidence; a human may be required for consequential trade-offs.
- **Approval**: an S2/S3 decision or risk acceptance requires the sign-off specified by repository governance.

A rule is not automatically enforced merely because it appears here. Only claim a deterministic gate when the consuming repository actually configures and runs it.

## Standards catalogue

### RA-001 — Repository and runtime context first

**Norm:** MUST · **Severity:** BLOCKER · **Verification:** Deterministic preflight + agent review

Before selecting an architecture or using a framework API, inspect the repository: Ruby and Rails versions, lockfile, database adapter/version, application topology, local conventions, owning skills, accepted ADRs, schema, and release/CI constraints. Version-sensitive examples MUST be checked against the application's resolved dependencies and supported runtime.

**Evidence:** Relevant version/profile, local precedent, ADRs, and compatibility constraints. Do not infer support from the latest Rails guide alone.

**Owners:** rails-architecture, rails-design-decision, then the focused domain skill.

### RA-002 — Respect capability ownership; do not duplicate skill boundaries

**Norm:** MUST · **Severity:** MAJOR · **Verification:** Agent review

Route each concern to its existing owner. A cross-layer change may compose several skills, but must not copy their detailed guidance into a new catch-all abstraction. Keep framework concerns, domain ownership, integration boundaries, and operations with their current owners.

**Evidence:** Identify the primary owning skill(s) and explain any cross-skill composition.

**Owners:** rails-architecture and the owning domain skills.

### RA-003 — Keep dependencies directed and boundaries acyclic

**Norm:** MUST · **Severity:** MAJOR · **Verification:** Deterministic where configured; otherwise agent review

New dependencies MUST follow the repository's declared layer and domain direction. Do not introduce cycles, reach through another module's private implementation, or make lower-level domain/persistence code depend on HTTP, presentation, or infrastructure details. Use ArchSpec for vertical boundaries and Packwerk for horizontal package boundaries when the application has adopted them.

**Evidence:** Dependency path, owning boundary, public entry point, and relevant ArchSpec/Packwerk output when configured.

**Owners:** rails-architecture, rails-executable-architecture, rails-zeitwerk.

### RA-004 — Make cross-boundary contracts explicit

**Norm:** MUST · **Severity:** MAJOR · **Verification:** Agent review; deterministic contract checks where available

When a caller crosses a domain, engine, process, persistence, or trust boundary, expose a narrow, intention-revealing contract. Do not expose internal Active Record associations, arbitrary constants, or implementation classes as accidental public APIs. Make input, output, error, ownership, authorization, and compatibility semantics explicit.

**Evidence:** Public API or interface, data flow, compatibility obligations, and allowed callers.

**Owners:** rails-architecture, rails-api-integration, rails-engines-railties-engineering, rails-distributed-systems.

### RA-005 — Keep domain invariants with their owner; keep orchestration at the use-case boundary

**Norm:** SHOULD · **Severity:** MAJOR · **Verification:** Agent review

Domain objects should own the invariants and behavior that define them. Application workflows should coordinate multiple collaborators, transactions, and side effects. Controllers adapt HTTP; jobs adapt queue execution; neither should become an unbounded home for domain rules. Do not turn Active Record models into universal workflow containers or extract every method into a service object.

**Evidence:** Responsibility map for the changed behavior and why each operation belongs at its chosen boundary.

**Owners:** rails-architecture, rails-active-record, ruby-domain-modeling, ruby-service-objects, rails-action-controller, rails-active-job.

### RA-006 — Use the least powerful abstraction that solves the demonstrated problem

**Norm:** SHOULD · **Severity:** REVIEW · **Verification:** Agent review / IDD for S2–S3

Do not introduce repositories, command buses, factories, concerns, engines, policy frameworks, or microservices solely because a pattern exists. Prefer the smallest design that satisfies current requirements and likely change pressure. Record the concrete variation, coupling, lifecycle, or ownership problem the abstraction resolves; if no realistic second use or boundary exists, prefer the direct implementation.

**Evidence:** Existing alternatives considered, the concrete problem being solved, and the cost of the new abstraction.

**Owners:** rails-architecture, rails-design-decision, ruby-object-composition, rails-structural-analysis.

### RA-007 — Enforce durable data invariants at the database boundary

**Norm:** MUST · **Severity:** BLOCKER · **Verification:** Deterministic schema inspection + agent review

Application validations provide useful feedback but MUST NOT be the only protection for invariants that must survive concurrency, bulk writes, console scripts, jobs, imports, and alternate write paths. Use appropriate NOT NULL, unique, foreign-key, check, and other database constraints. Model true data ownership and null semantics before adding constraints.

**Evidence:** Invariant-to-constraint mapping, schema/index definition, rollout plan, and behavior for constraint violations.

**Owners:** rails-data-modeling, rails-validations, rails-associations, rails-database-engineering.

### RA-008 — Evolve production schemas compatibly

**Norm:** MUST · **Severity:** BLOCKER · **Verification:** Hybrid migration review and release gate

For live systems, schema changes MUST account for old and new application instances coexisting during deployment. Use expand/deploy/backfill/verify/enforce/contract when needed; batch large backfills, bound lock impact, and plan invalid-index or failed-migration recovery. Reversibility in development does not prove production safety.

**Evidence:** Table size/workload assumptions, lock/scan impact, backfill strategy, mixed-version compatibility, deployment order, recovery path, and version-specific migration behavior.

**Owners:** rails-database-engineering, rails-production-runtime, rails-release-engineering.

### RA-009 — State transaction scope and concurrency guarantees honestly

**Norm:** MUST · **Severity:** BLOCKER · **Verification:** Agent review; database-specific evidence

A Rails transaction is scoped to its database connection. Do not claim atomicity across independent databases, shards, remote APIs, object storage, or message brokers unless a real distributed protocol guarantees it. Select isolation and locking based on the invariant; handle deadlocks and serialization failures with bounded, whole-transaction retry where safe.

**Evidence:** Connection/database scope, isolation/locking choice, concurrent-write analysis, and partial-failure/reconciliation plan.

**Owners:** rails-database-engineering, rails-distributed-systems, rails-reliability-engineering.

### RA-010 — Make asynchronous work and side effects replay-safe

**Norm:** MUST · **Severity:** MAJOR (BLOCKER for irreversible/high-value effects) · **Verification:** Hybrid

Assume jobs, webhooks, events, and delivery attempts can be duplicated, delayed, retried, or interrupted. Use stable operation/message identity, durable deduplication or idempotency, explicit retry classification, bounded backoff, and recovery/reconciliation. Use a transactional outbox when a committed database change must be durably coupled to publication. Do not promise exactly-once effects from an at-least-once transport.

**Evidence:** Delivery semantics, idempotency key or unique constraint, transaction-to-enqueue boundary, retry/discard policy, and replay behavior.

**Owners:** rails-active-job, rails-event-driven-messaging, rails-distributed-systems, rails-database-engineering, rails-api-integration.

### RA-011 — Authorize at every execution and data-access boundary

**Norm:** MUST · **Severity:** BLOCKER · **Verification:** Hybrid security/authorization review

Authentication does not imply permission. Scope resource lookup to the authorized tenant/context, then authorize the requested action. Re-check permissions at service, job, webhook, Action Cable, download, and other execution boundaries where relevant. A signed URL, cache key, client-provided identifier, enqueue-time check, or hidden UI control is not authorization.

**Evidence:** Actor, action, resource, tenant/context, execution boundary, denial behavior, and delegated service identity where relevant.

**Owners:** rails-security, rails-authorization, rails-active-storage, rails-action-cable, rails-active-job.

### RA-012 — Treat external systems as explicit failure and trust boundaries

**Norm:** MUST · **Severity:** MAJOR · **Verification:** Hybrid

Outbound HTTP, providers, webhooks, file processors, and other integrations require explicit authentication, input validation, timeouts, retry eligibility, rate-limit handling, error translation, secret protection, and observability. Validate untrusted destinations against SSRF controls. Do not retry ambiguous non-idempotent operations without provider-supported idempotency or reconciliation.

**Evidence:** Trust boundary, allowed destinations/protocols, timeout, retry matrix, error mapping, credential handling, and recovery procedure.

**Owners:** rails-api-integration, rails-security, rails-distributed-systems, rails-active-storage.

### RA-013 — Preserve API and event compatibility deliberately

**Norm:** MUST · **Severity:** MAJOR · **Verification:** Hybrid contract review

Treat public HTTP APIs, webhooks, and event payloads as compatibility contracts. Prefer additive evolution; identify breaking changes to field types, meaning, ordering, pagination, errors, authentication, or delivery behavior. Document consumer migration/deprecation windows and support coexistence during rollout.

**Evidence:** Current contract, compatibility impact, schema/version policy, consumer inventory, deprecation path, and examples.

**Owners:** rails-api-integration, rails-event-driven-messaging, rails-distributed-systems.

### RA-014 — Optimize queries and runtime from workload evidence

**Norm:** SHOULD · **Severity:** MAJOR when a performance target or regression is at risk · **Verification:** Hybrid

Measure a representative workload, identify the bottleneck, make the smallest targeted change, and re-measure. Distinguish database execution from pool wait, network time, rendering, allocations, and queueing. Choose eager loading, indexes, batching, pagination, and concurrency based on actual query plans and cardinality—not generic rules.

**Evidence:** Baseline, workload/data volume, slow-query trace or query plan, expected trade-off, and before/after measurement.

**Owners:** rails-performance, rails-database-engineering, rails-observability, ruby-performance.

### RA-015 — Treat caches as derived, scoped, disposable data

**Norm:** MUST · **Severity:** BLOCKER when authorization/tenant/financial data is involved; otherwise MAJOR · **Verification:** Hybrid

A cache is not the source of truth or an authorization boundary. Define key dimensions, versioning, freshness, invalidation, eviction, stampede behavior, and store-failure behavior. Include tenant, actor, permission, locale, currency, or other context whenever it changes the result. Prefer fixing a bad query or unnecessary computation before adding a cache.

**Evidence:** Cached value and source of truth, key contract, freshness bound, invalidation path, and cross-tenant/user isolation analysis.

**Owners:** rails-caching, rails-authorization, rails-performance.

### RA-016 — Protect file and object-storage lifecycle

**Norm:** MUST · **Severity:** BLOCKER for private/sensitive data; otherwise MAJOR · **Verification:** Hybrid security review

File handling must define ownership, attachment authorization, size and content validation, server-generated storage identity, safe serving, processing limits, retention, deletion, and orphan cleanup. Do not trust browser MIME/filename metadata, and do not treat a signed blob identifier as permission to attach or retrieve a file.

**Evidence:** Upload/download authorization, content verification, scanning/processing controls where warranted, retention/deletion policy, and backup/provider consistency.

**Owners:** rails-active-storage, rails-security, rails-authorization, rails-production-runtime.

### RA-017 — Do not confuse real-time transport with durable state delivery

**Norm:** MUST for critical state transitions; otherwise SHOULD · **Severity:** MAJOR · **Verification:** Agent review / runtime evidence

WebSocket and Turbo broadcasts are delivery optimizations, not durable event logs. Define authorization for subscriptions and streams, message identity/version, ordering expectations, reconnect behavior, and a way to resynchronize from authoritative state or replay durable events. Presence must expire or reconcile rather than rely on a permanent online flag.

**Evidence:** Connection/subscription authorization, transport guarantees, client recovery path, and authoritative state source.

**Owners:** rails-action-cable, rails-hotwire, rails-event-driven-messaging, rails-observability.

### RA-018 — Design for operations, diagnosis, and recovery

**Norm:** MUST for production-impacting changes · **Severity:** MAJOR · **Verification:** Hybrid

A production capability needs actionable logs/metrics/traces where appropriate, correlation, meaningful health/readiness semantics, capacity assumptions, failure signals, and a recovery/runbook path. Avoid making liveness depend on optional downstream services; ensure telemetry failure does not break primary application behavior.

**Evidence:** Signals/alerts, correlation fields, capacity/limit changes, health semantics, recovery/rollback path, and owner.

**Owners:** rails-observability, rails-production-runtime, rails-reliability-engineering, rails-incident-engineering.

### RA-019 — Model time, locale, and money using their real semantics

**Norm:** MUST when relevant · **Severity:** BLOCKER for financial or scheduling correctness · **Verification:** Hybrid

Distinguish date-only facts, globally ordered instants, local appointments, time-of-day rules, durations, and recurring civil-time schedules. Use named IANA zones for regional intent and define daylight-saving gap/fold behavior. Use exact decimal or integer-minor-unit money, carry currency identity, and specify rounding. Do not silently assume server time zone or currency.

**Evidence:** Domain type, storage representation, zone/currency context, API representation, rounding policy, and DST/recurrence behavior.

**Owners:** rails-i18n, rails-active-record, rails-data-modeling, rails-api-integration.

### RA-020 — Introduce modules, engines, shards, and services only for real boundaries

**Norm:** SHOULD · **Severity:** REVIEW · **Verification:** IDD/ADR + agent review

A directory split is not a boundary. An engine, pack, shard, separate database, or microservice requires explicit ownership, public interface, dependency direction, data/transaction semantics, operational responsibility, and a reason the simpler option is insufficient. A modular monolith is the default when independent deployment or scaling is not required.

**Evidence:** Bounded context, ownership, dependency graph, interface, data lifecycle, extraction costs, and rejected alternatives.

**Owners:** rails-architecture, rails-engines-railties-engineering, rails-executable-architecture, rails-distributed-systems, rails-design-decision.

## Enforcement map

| Enforcement class | Suitable mechanisms | Limits |
|---|---|---|
| Dependency direction / package privacy | ArchSpec, Packwerk, dependency graph audits | Only checks rules actually declared; cannot decide domain ownership |
| Schema/data integrity | Database constraints, migration review, schema audits | Cannot infer every business invariant automatically |
| Static security / dependency risks | Brakeman, dependency audits, secret scanners | Findings need triage; a clean scan is not a security guarantee |
| Performance | Query logs, EXPLAIN, profiler, benchmark, production metrics | Requires representative workload; no universal index rule |
| Runtime correctness | Focused behavior checks and the repository's existing quality gates | The consuming repository's chosen test framework remains authoritative |
| Architecture trade-offs | IDD/ADR and human review | Not reducible to one universal score |

For rule applicability by application shape, see [Rails Consumer Architecture Adoption Profiles](RAILS_CONSUMER_ARCHITECTURE_PROFILES.md). For rule-by-rule controls, consumer setup, CI placement, failure policy, and blind spots, see the [Rails Architecture Enforcement Matrix](RAILS_ARCHITECTURE_ENFORCEMENT_MATRIX.md) and its machine-readable companion at `data/architecture/enforcement.yml`.

Do not add a tool or CI gate solely because it appears in this table. Inspect the consuming repository, estimate false-positive and maintenance costs, baseline legacy violations, and ratchet only new violations where appropriate.

## Exception and change policy

- A local exception MUST identify the rule ID, affected boundary, reason, risk, compensating control, owner, and expiry/revisit condition.
- An exception MUST NOT weaken a security, tenant-isolation, financial-integrity, or production data-safety invariant without explicit authorized risk acceptance.
- S2/S3 architectural decisions follow rails-design-decision: IDD before implementation; S3 adds an ADR and executable architecture update where applicable.
- Standards change through a reviewed PR. Update the Markdown standard, machine-readable catalog, decision catalog, owner-skill links, and applicable gates in the same change.
- The repository's accepted ADR and executable governance take precedence over this general catalog, except where they conflict with critical security or correctness requirements.

## Source provenance and limits

This catalog synthesizes architecture passes 5A–5T and the uploaded sources: *Practical Object-Oriented Design*, *Clean Ruby*, *Design Patterns in Ruby*, *Pro Active Record*, *Learn Rails 6*, and *The Ruby Workshop*. It maps those principles onto existing agentic-rails-pack owner skills and current framework boundaries.

Book guidance is design input, not proof of modern framework behavior. Rails/Ruby/database APIs remain version-sensitive; verify them against the consuming application's lockfile and official documentation. This catalog is a review baseline, not a security certification, production audit, or automatically enforced policy.
