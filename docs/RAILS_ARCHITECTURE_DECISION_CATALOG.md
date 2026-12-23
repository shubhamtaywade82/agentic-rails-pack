# Rails Architecture Decision Catalog

**Status:** Proposed decision guide  
**Catalog version:** 1.0  
**Owner:** rails-design-decision  
**Cross-layer owner:** rails-architecture  
**Related standards:** [Rails Architecture Standards](RAILS_ARCHITECTURE_STANDARDS.md)

## How to use this catalog

Use this catalog after repository inspection and before introducing a new abstraction or infrastructure boundary. It supplies default choices and the evidence that should change them; it does not override an accepted ADR, local convention, or explicit task requirement.

For consequential choices, record the selected option, rejected alternatives, trade-offs, owner, compatibility constraints, and rollback/reversal path in an IDD/ADR. Follow the S0–S3 process in rails-design-decision.

## Decision matrix

| ID | Decision | Default | Choose an alternative when | Owner skills |
|---|---|---|---|---|
| DEC-RA-001 | Domain method vs application service | Keep a cohesive invariant/behavior with its owning domain object | A use case coordinates multiple objects, transaction/authorization context, or side effects | rails-architecture, rails-active-record, ruby-service-objects, ruby-domain-modeling |
| DEC-RA-002 | Scope vs query object | Use a composable scope or direct Active Record relation | The read has a stable named contract, multiple inputs, complex projection/aggregation, or reuse beyond one model | rails-active-record, rails-performance |
| DEC-RA-003 | Callback vs explicit workflow | Use callbacks for local lifecycle invariants only | Work coordinates multiple objects, external operations, jobs, or business steps | rails-active-record, rails-database-engineering, rails-active-job |
| DEC-RA-004 | Concern/module vs composed collaborator | Use a cohesive module for a stable shared role; otherwise keep behavior with one object | Behavior owns state, lifecycle, dependencies, replaceability, or an independent responsibility | rails-architecture, ruby-modules-mixins, ruby-object-composition |
| DEC-RA-005 | Repository abstraction vs Active Record | Use Active Record and Relation directly when persistence is conventional and local | Multiple persistence implementations or an explicit persistence port is a real volatility boundary | rails-active-record, ruby-dependency-injection, rails-distributed-systems |
| DEC-RA-006 | Model validation vs database constraint | Use application validation for feedback and database constraints for durable invariants | A rule is purely contextual/presentation-specific and cannot be represented as a database invariant | rails-data-modeling, rails-validations, rails-database-engineering |
| DEC-RA-007 | Transaction vs outbox/saga | Use a transaction for atomic writes on one connection | Publication or workflow crosses independent stores, providers, or transaction boundaries | rails-database-engineering, rails-event-driven-messaging, rails-distributed-systems |
| DEC-RA-008 | Synchronous request vs background job/event | Keep bounded work synchronous when the response needs its result | Work is slow, retryable, scheduled, bursty, or independently observable | rails-active-job, rails-event-driven-messaging, rails-reliability-engineering |
| DEC-RA-009 | Single DB vs multiple DB / replica / shard | Start with one primary database and explicit data ownership | Measured read load, data residency, tenant scale, workload isolation, or failure isolation justifies added topology | rails-database-engineering, rails-distributed-systems, rails-production-runtime |
| DEC-RA-010 | Fix query vs add cache | Fix incorrect/inefficient queries or computation first | Repeated expensive reads remain after measurement and freshness/invalidation can be defined | rails-performance, rails-caching, rails-database-engineering |
| DEC-RA-011 | Namespace/module vs Rails Engine vs microservice | Use in-process modules and explicit public APIs | Engine packaging/isolation or independent deployment/scaling/ownership creates measurable benefit | rails-architecture, rails-engines-railties-engineering, rails-executable-architecture, rails-distributed-systems |
| DEC-RA-012 | Add API version vs evolve existing contract | Prefer backward-compatible additive evolution | Wire semantics cannot remain compatible or consumers require independently supported contracts | rails-api-integration |
| DEC-RA-013 | Active Storage attachment vs document domain model | Use Active Storage for bytes and ordinary attachment mechanics | Approval, ownership, retention, classification, versioning, legal hold, or audit creates a domain lifecycle | rails-active-storage, rails-data-modeling, rails-security |
| DEC-RA-014 | Action Cable vs polling / SSE / Turbo | Choose the simplest transport satisfying interaction and freshness needs | Bidirectional low-latency interaction, one-way streaming, server-rendered updates, or connection scale changes the trade-off | rails-action-cable, rails-hotwire, rails-production-runtime |
| DEC-RA-015 | UTC instant vs date/local appointment/recurrence | Store globally meaningful events as instants; date-only facts as dates | Future local wall-clock intent requires local date/time, IANA zone, and explicit DST policy | rails-i18n, rails-data-modeling, rails-api-integration |

## Decision notes

### DEC-RA-001 — Domain behavior and orchestration

Do not extract a service object because a model method has a certain line count. First identify who owns the invariant. Keep a domain decision with that owner; move coordination to an application service when it sequences collaborators, transaction boundaries, authorization, or side effects. Object construction should not trigger surprise network or persistence actions.

### DEC-RA-002 — Relation scope and query object

A scope should remain composable and relation-oriented. A query object is justified when a read operation has a stable name and contract, several inputs, complex projection/aggregation, or reuse outside one model. Avoid a class wrapper around a one-line query unless the boundary has value.

### DEC-RA-003 — Callback and explicit workflow

Callbacks are appropriate for local invariant maintenance that must hold for every path through the model lifecycle. They are poor hidden orchestrators for charging cards, delivering messages, sending mail, or coordinating other aggregates. Use explicit orchestration and commit-aware durable handoff for critical side effects.

### DEC-RA-004 — Module, concern, and composition

A concern is not a folder for unrelated code. Require a coherent role and explicit host assumptions. If behavior needs independent state, lifecycle, dependencies, or replacement, prefer a collaborator object. Use inheritance for genuine specialization, not merely code reuse.

### DEC-RA-005 — Repository abstraction

Rails already provides Active Record relations and persistence semantics. Add a repository abstraction only when it isolates a real volatility or ownership boundary (for example, multiple storage implementations or a domain port that must remain persistence-agnostic). Avoid a pass-through repository that only renames find, where, and save.

### DEC-RA-007 — Atomicity and durable publication

A database transaction cannot atomically commit an unrelated broker, HTTP provider, or second database. If a state change and event publication must be coupled, persist the event/outbox record in the same database transaction and publish asynchronously. Consumers remain idempotent; delivery can be repeated.

### DEC-RA-009 — Database topology

Do not add replicas, shards, or multiple primary databases before identifying the limiting workload and consistency requirement. Replicas trade freshness for read capacity; shards introduce routing, data movement, cross-shard query and transaction limitations. A read-after-write requirement may need the writer connection or a consistency token.

### DEC-RA-011 — Modularity and extraction

A module boundary needs an owner, public interface, allowed dependency direction, data ownership, and migration path. An Engine adds Rails packaging and integration semantics; a microservice adds a network and operational failure boundary. Do not choose a heavier boundary when in-process modularity solves the problem.

### DEC-RA-013 — File bytes and document lifecycle

Active Storage owns attachment mechanics and bytes. A domain-level Document model is justified when the file has a lifecycle or business meaning independent of its raw blob (approval, retention, classification, versioning, legal hold, audit). Authorization is always separate from the signed blob reference.

### DEC-RA-014 — Real-time transport

Action Cable/WebSockets are suitable for bidirectional persistent interactions. Server-Sent Events suit one-way server-to-client streaming; Turbo Streams suit server-rendered UI updates; polling can be sufficient for low-frequency state. None should be assumed to provide durable delivery. Reconcile the client from authoritative state after reconnect.

### DEC-RA-015 — Temporal modeling

Do not collapse all temporal values into timestamps. Date-only facts are not UTC-midnight instants. A future appointment may require local wall-clock time, an IANA time-zone identifier, and a gap/fold policy. Recurring local schedules must be recalculated in the named zone rather than by adding fixed UTC durations.

## Approval and recording

- S0/S1 choices follow the existing rails-design-decision policy and need no heavyweight ADR.
- S2 requires a complete IDD with rejected alternatives and a verification plan.
- S3 requires IDD, accepted ADR, and an executable architecture constraint where the chosen boundary can be enforced.
- A decision that changes a public API, data ownership, authorization, financial correctness, or production migration strategy must name affected consumers and a rollback or forward-recovery plan.
