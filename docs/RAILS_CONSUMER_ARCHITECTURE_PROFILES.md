# Rails Consumer Architecture Adoption Profiles

**Status:** Proposed consumer adoption guide  
**Catalog version:** 1.0  
**Machine-readable companion:** `data/architecture/consumer-profiles.yml`  
**Explicit declaration schema:** `data/architecture/consumer-profile-config.schema.json`  
**Automatic resolver:** [Rails Architecture Profile Resolution](RAILS_ARCHITECTURE_PROFILE_RESOLUTION.md)  
**Related catalogs:** [Standards](RAILS_ARCHITECTURE_STANDARDS.md), [Decisions](RAILS_ARCHITECTURE_DECISION_CATALOG.md), [Enforcement](RAILS_ARCHITECTURE_ENFORCEMENT_MATRIX.md)

## Purpose

These profiles apply the 20 RA-* architecture standards to common Rails application shapes. They provide a practical adoption baseline without forcing every application to install the same infrastructure or adopt the most complex architecture.

There are four **base architecture shapes** and one **capability overlay**:

1. Vanilla Rails monolith
2. Layered Rails application
3. Modular monolith
4. Distributed Rails system
5. Rails API / integration platform (overlay)

Select exactly one base shape for the dominant application architecture. Apply the API/integration overlay independently when the application exposes public APIs, consumes external APIs, processes webhooks, or publishes integration contracts. Feature-specific conditional rules may apply regardless of the selected base profile.

These are not maturity levels. A vanilla monolith is not inferior to a distributed system; it may be the safer and more maintainable design for the workload.

## Universal baseline

Every profile inherits these two requirements:

- **RA-001 — Repository and runtime context first.** Inspect the actual repository, Ruby/Rails/database versions, lockfile, conventions, and accepted decisions before proposing changes.
- **RA-002 — Respect capability ownership.** Route detailed implementation guidance to the existing owner skills; do not create duplicate catch-all capabilities.

For persisted Rails applications, apply **RA-007** (durable data invariants) and **RA-011** (authorization at relevant data/execution boundaries) wherever their subjects exist. A rule may be marked `not_applicable` only with a concrete reason; absence of a tool or control is not a reason to mark a rule N/A.

## Requirement vocabulary

| Level | Meaning |
|---|---|
| **Required** | Must be addressed for an application that selected the profile. If the underlying feature is genuinely absent, record why it is not applicable. |
| **Recommended** | Default engineering practice; deviation needs workload/repository evidence. |
| **Conditional** | Becomes required when the stated feature or risk is present. |
| **Not implied** | The profile does not require the feature or its infrastructure. |

Profile requirements are additive. In the machine-readable registry, each profile lists only the standards it contributes; its `extends` parents are accumulated recursively and duplicate IDs are removed. The API/integration overlay contributes requirements to whichever base profile is selected. A selected profile never weakens the universal baseline or an accepted ADR.

## Profile selection

Choose the base shape based on enforceable architecture and runtime ownership, not folder names:

- **Vanilla monolith:** conventional Rails application; domain behavior mostly follows Rails conventions; no deliberate package/engine boundary is being enforced.
- **Layered application:** presentation, application, domain and infrastructure responsibilities have explicit dependency direction, even if they remain in one Rails process.
- **Modular monolith:** multiple bounded contexts have named owners and explicit public interfaces; dependency restrictions are enforced or have a concrete adoption plan.
- **Distributed system:** the feature crosses independently deployed processes/services or independent persistence/broker boundaries, so network failure, partial success, consistency, and operational ownership are first-class concerns.
- **API/integration overlay:** the application is a producer or consumer of versioned HTTP/event/webhook contracts. An internal controller returning JSON does not automatically make the whole system an integration platform; assess consumers and compatibility obligations.

Evidence for selection should include the current call/dependency graph, persistence topology, deployment/process boundaries, public contracts, ownership, and relevant ADRs. Do not select Modular merely because `app/services/` exists, or Distributed merely because Redis or a job adapter is installed.

## 1. Vanilla Rails monolith

**Use when:** One Rails application is the primary deployable unit, conventional Rails organization is sufficient, and no enforced domain-package boundary is needed.

### Standards

| Level | Rules | Application |
|---|---|---|
| Universal | RA-001, RA-002 | Always |
| Required | RA-003 | Keep new dependencies directed even in a conventional Rails monolith |
| Required when persisted/resource-bearing | RA-007, RA-011 | Durable database invariants and authorization at relevant access boundaries |
| Recommended | RA-014 | Measure query/runtime cost and optimize from workload evidence |
| Conditional | RA-008 | A production schema change affects live tables or old/new application versions overlap |
| Conditional | RA-009 | Multiple DB connections, replicas, shards, or independent stores |
| Conditional | RA-010 | Jobs, external side effects, webhooks, or retryable workflows |
| Conditional | RA-012 | Outbound integrations, untrusted URLs, file processors, or provider boundaries |
| Conditional | RA-013 | Public/partner API, webhook, or event contracts |
| Conditional | RA-015 | Any application/shared cache |
| Conditional | RA-016 | Active Storage or other user-controlled file/object storage |
| Conditional | RA-017 | WebSocket, SSE, or other realtime delivery |
| Conditional | RA-018 | Production deployment or a production-impacting change |
| Conditional | RA-019 | Time-zone-sensitive schedules, localized data, currency, or financial arithmetic |
| Conditional | RA-020 | A deliberate move to packages, engines, shards, or separate services |

### Minimum controls

- Repository/runtime preflight and the existing consumer quality gate.
- Database constraint review for persisted invariants.
- Authorization review for every resource-bearing entry point.
- Security/dependency review for the application's actual trust boundaries.
- Migration safety review for production schema changes.
- Production-impacting changes identify a diagnostic and recovery owner.

### Tool adoption

- Keep the repository's existing Rails conventions and quality-gate command.
- Consider ArchSpec for a small number of important layer prohibitions; do not introduce Packwerk without actual domain packages.
- Use `strong_migrations` where its supported version and migration workflow fit the application.
- Use Bullet/strict loading or query-plan tools for measured N+1/query risks; do not make a profiler mandatory on every project.
- Do not add Redis, a service-object framework, an engine, a message broker, or a second database merely to satisfy this profile.

### Avoid

- Creating a service class for every model method.
- Adding repository wrappers that only forward Active Record calls.
- Treating callbacks as workflow orchestration.
- Adding cache or distributed infrastructure before measuring the need.

**Primary owners:** rails-architecture, rails-active-record, rails-data-modeling, rails-security, rails-authorization, rails-database-engineering.

## 2. Layered Rails application

**Use when:** The application has intentional presentation/application/domain/infrastructure boundaries and dependencies must point in a declared direction, while deployment remains one application.

### Standards

| Level | Rules | Application |
|---|---|---|
| Universal | RA-001, RA-002 | Always |
| Required (cumulative) | RA-003, RA-004 | Directed layers and explicit cross-layer contracts |
| Required when persisted/resource-bearing | RA-007, RA-011 | Durable invariants and authorization from the universal applicability baseline |
| Recommended | RA-005, RA-006, RA-014 | Responsibility allocation, abstraction restraint, and workload evidence |
| Conditional | RA-008 | A production schema change affects live tables or old/new application versions overlap |
| Conditional | RA-009 | Multiple DB connections, replicas, shards, or independent stores |
| Conditional | RA-010 | Jobs, events, webhooks, or retryable side effects |
| Conditional | RA-012 | External trust/provider boundaries |
| Conditional | RA-013 | Public API or event contracts |
| Conditional | RA-015 | Shared/application caching |
| Conditional | RA-016 | File/object storage |
| Conditional | RA-017 | Realtime transport |
| Conditional | RA-018 | Production deployment or a production-impacting change |
| Conditional | RA-019 | Time-zone, locale, currency, or financial semantics |
| Conditional | RA-020 | Packages, engines, shards, or service extraction |

### Minimum controls

- Write down the layer map and allowed dependency direction.
- Use ArchSpec or an equivalent executable rule for critical vertical boundaries.
- Use focused contracts for cross-layer public interfaces.
- Inspect Zeitwerk/eager-load behavior when namespaces or autoload paths change.
- Keep application services and domain objects distinct by responsibility, not merely by directory.
- Keep the base profile's database, authorization, migration and production safeguards.

### Tool adoption

- **ArchSpec:** recommended and expected for stable layer rules; baseline legacy violations and reject new violations.
- **Packwerk:** not required unless the application also has independently owned domain packages.
- **Zeitwerk check:** run when changing file/constant organization; use the application's resolved Rails/Zeitwerk version.
- Structural analyzers provide evidence, not architectural verdicts.

### Avoid

- Creating layers that merely forward calls.
- Requiring every model operation to pass through a service object.
- Allowing domain code to depend on HTTP/controller concerns.
- Treating the existence of folders as proof of dependency enforcement.

**Primary owners:** rails-architecture, rails-executable-architecture, rails-zeitwerk, ruby-domain-modeling, ruby-object-composition.

## 3. Modular monolith

**Use when:** A single deployable Rails application contains multiple bounded contexts with distinct data ownership, public interfaces, and controlled dependencies.

### Standards

| Level | Rules | Application |
|---|---|---|
| Universal | RA-001, RA-002 | Always |
| Required (cumulative) | RA-003, RA-004, RA-020 | Acyclic boundaries, explicit public interfaces, and justified modularization |
| Required when persisted/resource-bearing | RA-007, RA-011 | Durable invariants and authorization from the universal applicability baseline |
| Recommended (cumulative) | RA-005, RA-006, RA-014 | Ownership, abstraction discipline, and workload evidence |
| Conditional | RA-008 | A production schema change affects live tables or old/new application versions overlap |
| Conditional | RA-009 | Multiple connections/databases/shards or cross-store workflows |
| Conditional | RA-010 | Cross-module events, background jobs, outbox/inbox, or retryable side effects |
| Conditional | RA-012 | A context crosses an external provider/network trust boundary |
| Conditional | RA-013 | Cross-context public contracts or external APIs/events |
| Conditional | RA-015 | Cached data crosses context, actor, or tenant scopes |
| Conditional | RA-016 | Contexts own file/object-storage lifecycles |
| Conditional | RA-017 | Realtime subscriptions or event delivery cross contexts |
| Conditional | RA-018 | Production deployment or a production-impacting change |
| Conditional | RA-019 | Temporal, locale, currency, or financial data crosses context boundaries |

### Minimum controls

- Each bounded context has an accountable owner and named public API.
- Cross-context dependencies are declared and acyclic.
- Data ownership and permitted write paths are explicit.
- Shared-kernel scope is deliberately small; local duplication is acceptable when it avoids volatile coupling.
- ArchSpec enforces vertical layer rules; Packwerk enforces package-level constant-reference/dependency rules where configured.
- Cross-module jobs/events have stable contracts and replay semantics.
- Database constraints remain authoritative even when modules share one database.

### Tool adoption

- **ArchSpec:** expected for vertical layer invariants.
- **Packwerk:** expected when the application has package boundaries and the repository accepts its constant-reference/privacy model.
- **Zeitwerk:** required checks when adding engines/namespaces or changing load paths.
- **Rails Engines:** optional; use when route, namespace, middleware, asset, generator, or packaging isolation has a clear benefit. A module/package does not need to become an engine.
- Keep a shrink-only baseline when adopting boundaries in a legacy application.

### Avoid

- Cross-module access to private constants, associations, or tables as an informal API.
- Circular dependencies and a shared `Common`/utils package that becomes a dependency sink.
- Assuming Packwerk or engines create database transaction/security isolation automatically.
- Extracting a microservice solely to make the diagram look modular.

**Primary owners:** rails-architecture, rails-executable-architecture, rails-engines-railties-engineering, rails-distributed-systems, rails-database-engineering.

## 4. Rails API / integration platform (overlay)

**Use when:** The Rails application exposes a supported API to external consumers, consumes external APIs, receives webhooks, or publishes integration events. This profile can be combined with any of the four base shapes.

### Standards

| Level | Rules | Application |
|---|---|---|
| Universal | RA-001, RA-002 | Always |
| Required (overlay contribution) | RA-004, RA-011, RA-012, RA-013 | Explicit contracts, authorization, trust/failure boundaries and compatibility; combine with the selected base profile |
| Required when persisted | RA-007 | Database invariants for durable API state |
| Recommended | RA-010, RA-014 | Idempotency/replay and workload evidence |
| Conditional | RA-008 | A production schema change affects live tables or old/new application versions overlap |
| Conditional | RA-009 | Multi-database or cross-store workflows |
| Conditional | RA-015 | Cached API representations or shared cached results |
| Conditional | RA-016 | File upload/download or object storage API |
| Conditional | RA-017 | Realtime subscriptions/broadcasts |
| Conditional | RA-018 | Production deployment or a production-impacting change |
| Conditional | RA-019 | Dates, times, locale, currency or financial representation |
| Conditional | RA-020 | Multiple domain teams/modules or independent integration ownership |

### Minimum controls

- Define API/event schemas and supported compatibility/deprecation policy.
- Authenticate callers and authorize each resource/action independently.
- Validate signatures, timestamps and replay controls for signed webhooks.
- Bound and rate-limit inbound API traffic where exposed; apply timeouts, provider rate-limit handling, error translation and retry eligibility to outbound calls.
- Use idempotency keys or durable deduplication for operations that can be retried.
- Do not expose Active Record models as accidental wire contracts.
- Treat API documentation as a contract artifact, not proof that consumers are compatible.

### Tool adoption

- Use the repository's existing API/serialization conventions; do not install a second serializer or auth stack without a decision.
- OpenAPI/Apipie or equivalent contract artifacts are recommended when there are supported external consumers.
- Brakeman and dependency audit should run through the existing authoritative quality/security gate.
- Add consumer contract checks where consumer schemas and compatibility guarantees are available.
- Do not mandate GraphQL, OAuth2, API versioning, or a specific documentation generator solely because this profile is selected; choose them based on actual consumer and security requirements.

### Avoid

- Treating strong parameters as authorization.
- Retrying ambiguous non-idempotent provider calls without provider idempotency or reconciliation.
- Breaking API/event semantics in a deploy that overlaps old consumers/producers.
- Using a signed URL or webhook path as a substitute for authorization/signature verification.

**Primary owners:** rails-api-integration, rails-security, rails-authorization, rails-event-driven-messaging, rails-distributed-systems.

## 5. Distributed Rails system

**Use when:** Business workflows cross independently deployed processes/services, multiple databases, brokers, or other independently failing systems. Merely using a background-job adapter or Redis does not make the application distributed.

### Standards

| Level | Rules | Application |
|---|---|---|
| Universal | RA-001, RA-002 | Always |
| Required (cumulative) | RA-003, RA-004, RA-009, RA-010, RA-012, RA-013, RA-018, RA-020 | Dependency ownership, contracts, consistency, replay safety, integration safety, operations and justified boundaries |
| Required when persisted/resource-bearing | RA-007, RA-011 | Durable invariants and authorization from the universal applicability baseline |
| Recommended (cumulative) | RA-005, RA-006, RA-014, RA-015, RA-017 | Responsibility/abstraction discipline, workload evidence, scoped caching, and realtime recovery guidance where relevant |
| Conditional | RA-008 | A production schema change affects live tables or old/new application versions overlap |
| Conditional | RA-016 | Files/object storage cross a process, service, or trust boundary |
| Conditional | RA-019 | Schedules, local-time rules, locale, currency, or financial values cross services |

### Minimum controls

- Name the authoritative writer/owner for each mutable invariant.
- Define service-to-service contracts, compatibility, authentication and authorization.
- Document transaction boundaries; do not claim global ACID across independent systems.
- Use outbox/inbox, idempotency, retry classification and reconciliation for reliable side effects.
- Define partial-success, timeout, circuit-breaker/bulkhead and load-shedding behavior where the failure model requires them.
- Establish observability, ownership, alerting, runbooks, recovery and deployment rollback/forward-fix paths for every production service.
- Define consistency and read-after-write expectations for replicas and distributed reads.
- Version event schemas and support mixed-version deployments.

### Tool adoption

- ArchSpec/Packwerk or equivalent should enforce in-process boundaries; API/event contracts enforce process boundaries.
- Use a broker only when asynchronous decoupling, durable delivery, fan-out or throughput requirements justify it.
- Use multiple databases, replicas or shards only with an explicit consistency/data-ownership need.
- Observability vendors and tracing systems are selected by operational/privacy requirements; this profile requires useful signals and recovery ownership, not one vendor.
- Run resilience/load/failure-injection exercises for critical cross-service workflows according to their risk; do not treat a unit-level retry check as a production resilience drill.

### Avoid

- Distributed transactions assumed from local Rails transaction blocks.
- Dual writers for the same invariant without explicit coordination.
- Blind retries, unbounded queues, or non-idempotent consumers.
- A distributed monolith with synchronous chains and no independent operational ownership.
- Treating a green service health endpoint as proof of end-to-end workflow correctness.

**Primary owners:** rails-distributed-systems, rails-event-driven-messaging, rails-active-job, rails-database-engineering, rails-reliability-engineering, rails-observability, rails-production-runtime.

## Adoption workflow

1. **Discover:** run the repository/runtime preflight; inspect deployment topology, DB connections, dependencies, APIs, job queues, storage, caching and existing ADRs.
2. **Select:** choose one base shape; add the API/integration overlay when applicable. Record evidence, not just the label.
3. **Resolve rules:** combine universal baseline, profile required/recommended rules and activated conditional rules. Record non-applicable items with a reason.
4. **Inspect controls:** use the enforcement matrix to distinguish pack availability from consumer adoption. Do not add tools already covered by the repository.
5. **Baseline:** identify legacy violations before enabling strict enforcement; baseline only existing debt and ratchet it down.
6. **Enforce new changes:** apply deterministic controls to new/changed code where supported; use agent/human review for contextual decisions.
7. **Record evidence:** for each applicable RA-* control, record target revision, tool/version, exact command or review artifact, outcome, evidence location and owner. Use the matrix's evidence vocabulary.
8. **Reassess:** change profile only when the application's actual architecture changes (new deployable process, data boundary, public contract, or enforced package boundary).

## Command and test-runner ownership

This catalog defines architecture applicability, not command argv or a test-runner choice. The stack-pack manifest/profile remains the source of truth for pack commands and tool detection. The consuming repository's own test framework, CI command and accepted conventions remain authoritative. Do not duplicate command lists here or alter the consumer's test configuration merely to select a profile.

## Related owner skills

- Repository context and architecture: `rails-architecture`, `rails-design-decision`
- Deterministic boundaries: `rails-executable-architecture`, `rails-zeitwerk`
- Persistence and migrations: `rails-database-engineering`, `rails-data-modeling`, `rails-associations`
- Security and identity: `rails-security`, `rails-authorization`
- Jobs and distributed behavior: `rails-active-job`, `rails-event-driven-messaging`, `rails-distributed-systems`, `rails-reliability-engineering`
- APIs and integration: `rails-api-integration`
- Operations and performance: `rails-observability`, `rails-production-runtime`, `rails-performance`, `rails-caching`
- Files, realtime and temporal concerns: `rails-active-storage`, `rails-action-cable`, `rails-hotwire`, `rails-i18n`
- Modularity: `rails-engines-railties-engineering`

## Explicit non-goals

- No new Rails skill family.
- No mandatory service-object, repository, engine, microservice, Redis, broker, serializer, API versioning, or observability vendor.
- No command or test-framework selection.
- No claim that pack CI proves consumer adoption.
- No automatic architecture profile selection from one folder or dependency.
