# Skill Routing

This file defines how an agent should select and compose skills.

## Global policy

1. Inspect the repository before implementing.
2. Resolve the Ruby/Rails version before using version-sensitive APIs.
3. Select the smallest set of skills that covers the task.
4. Add `ruby-clean-code` for non-trivial implementation/review work.
5. Add `ruby-tdd-refactoring` for behavior changes, bugs or refactors.
6. Prefer repository evidence over generic assumptions.
7. Apply stack-minimality as a cross-cutting modifier; it never overrides explicit requirements or required guarantees.
8. Never claim verification that was not actually run.

## Routing matrix

| Task | Primary | Secondary |
|---|---|---|
| Runtime/version compatibility | ruby-runtime-compatibility | ruby-core, ruby-gems-io-services, ruby-debugging |
| Ruby toolchain/environment setup | ruby-toolchain | ruby-runtime-compatibility, ruby-gems-io-services, ruby-debugging |
| Ruby/Rails MCP server selection, health preflight, tool permission profiles, or integration | agent-workflow | ruby-toolchain, ruby-debugging, rails-test-engineering, rails-security, rails-security-engineering, rails-api-integration |
| Companion MCP ecosystem (rails-ai-context, coatepec, hitch-rails, Postgres MCP Pro, Playwright MCP, GitHub MCP, Sentry MCP, Context7, Sequential Thinking, web-dev-mcp-gateway, fast-mcp, mcp SDK) selection, classification, or trust boundaries | agent-workflow | rails-database-engineering, rails-observability, rails-authorization, rails-release-engineering, ruby-llm-integration |
| Create a Rails application / `rails new` | rails-application-bootstrap | ruby-toolchain, ruby-runtime-compatibility, rails-architecture, rails-generators |
| Ruby gem authoring/packaging/release | ruby-gem-development | ruby-toolchain, ruby-gems-io-services, ruby-tdd-refactoring, pattern:ruby-gem |
| Skill-system maintenance, completeness, registry, routing, or audit | agent-workflow | ruby-clean-code, ruby-tdd-refactoring |
| Ruby syntax/semantics | ruby-core | ruby-clean-code |
| Ruby values/data representation | ruby-data-types | ruby-core, ruby-clean-code |
| Regular-expression matching, captures, and string extraction/replacement | ruby-data-types | ruby-core, ruby-tdd-refactoring |
| Branches/loops/boolean logic | ruby-control-flow | ruby-core, ruby-clean-code |
| Arrays/hashes/Enumerable | ruby-collections | ruby-enumerables, ruby-data-types, ruby-clean-code |
| Blocks/Procs/lambdas | ruby-blocks-procs-lambdas | ruby-method-design, ruby-tdd-refactoring |
| Public Ruby API contract | ruby-api-design | ruby-method-design, ruby-oop, ruby-tdd-refactoring |
| Plain Ruby object extraction | ruby-poro | ruby-oop, ruby-object-composition, ruby-tdd-refactoring |
| Application workflow | ruby-service-objects | ruby-poro, ruby-api-design, ruby-tdd-refactoring, pattern:service-object |
| Business concept/invariant modeling | ruby-domain-modeling | ruby-poro, ruby-oop, ruby-clean-code, ruby-tdd-refactoring |
| Replaceable/external collaborator | ruby-dependency-injection | ruby-poro, ruby-api-design, pattern:dependency-injection, ruby-tdd-refactoring |
| Inheritance/coupling refactor | ruby-object-composition | ruby-oop, ruby-dependency-injection, pattern:composition-over-inheritance, ruby-tdd-refactoring |
| Complex boolean predicates | ruby-boolean-logic | ruby-control-flow, ruby-method-design, ruby-clean-code |
| New/refactored method | ruby-method-design | ruby-clean-code, ruby-tdd-refactoring |
| Class/domain design | ruby-oop | ruby-method-design, ruby-clean-code |
| Shared behavior/namespaces | ruby-modules-mixins | ruby-oop, ruby-clean-code |
| Reflection/metaprogramming | ruby-metaprogramming | ruby-clean-code, ruby-tdd-refactoring |
| File/CSV/HTTP/dependency boundary | ruby-gems-io-services | ruby-api-design, ruby-debugging, ruby-tdd-refactoring, pattern:external-api-client |
| Runtime failure/exception | ruby-debugging | ruby-tdd-refactoring |
| Rails application structure | rails-architecture | ruby-clean-code, stack-minimality |
| Ruby/Rails + React + PostgreSQL implementation minimality | stack-minimality | relevant domain skill, ruby-clean-code, ruby-tdd-refactoring |
| Full AI code review of a generated or human-authored diff | ai-code-review | change-review, relevant domain skill, ruby-clean-code, rails-test-engineering; stack-minimality-review after correctness/security |
| Branch/PR/diff review for standards and spec fidelity | change-review | stack-minimality-review, rubocop, relevant domain skill |
| Stress-test a plan or design with the user | planning-interview | ruby-domain-modeling |
| Write a spec from a discussed feature | planning-spec | planning-tracker, owning domain skill |
| Create or maintain a feature's test-first acceptance contract whose green criteria change only through a change log | acceptance-contracts | planning-spec, planning-tracker, change-review |
| Break a spec or plan into tickets | planning-tickets | planning-tracker, rails-database-engineering (schema expand–contract) |
| Chart an effort larger than one session | planning-wayfinder | planning-interview, planning-tracker |
| Read, create, link, or validate planning items | planning-tracker | the planning skill that owns the item |
| Establish or maintain the project's normative agent entry (`AGENTS.md`) with per-tool files referencing it | rails-agents-md | agent-workflow, ruby-clean-code |
| Carry bounded, secret-free state across agent sessions for a multi-session effort | cross-session-memory | planning-wayfinder, planning-tracker, rails-agents-md |
| Over-engineering review | stack-minimality-review | relevant domain review skill |
| Whole-repository minimality audit | stack-minimality-audit | stack-minimality |
| Deliberate simplification debt | stack-minimality-debt | stack-minimality |
| Minimality measurement/evidence | stack-minimality-evidence | relevant performance or dependency skill |
| Minimality help/reference | stack-minimality-help | stack-minimality |
| Rails routes | rails-routing | rails-action-controller, rails-test-engineering |
| Rails Routing deep engineering | rails-routing | rails-action-controller, rails-authentication, rails-security, rails-i18n, rails-api-integration, rails-observability, rails-test-engineering |
| Rails controller action | rails-action-controller | rails-routing, ruby-method-design, rails-test-engineering |
| Rails Action Controller HTTP boundary | rails-action-controller | rails-routing, rails-authentication, rails-security, rails-api-integration, rails-observability, rails-caching, rails-active-storage, rails-test-engineering |
| Rails view/form | rails-action-view | rails-action-controller, rails-test-engineering |
| Model/migration/query | rails-active-record | rails-architecture, rails-test-engineering |
| Rails data modeling: what the schema represents (facts, keys, normalization, hierarchies, JSON boundary, history, denormalization) | rails-data-modeling | rails-associations, rails-database-engineering, rails-active-record, ruby-domain-modeling |
| Rails Active Record deep engineering | rails-active-record | rails-associations, rails-validations, rails-database-engineering, rails-performance, rails-security, rails-test-engineering |
| Active Record association | rails-associations | rails-active-record, rails-test-engineering |
| Rails Association deep engineering | rails-associations | rails-active-record, rails-database-engineering, rails-validations, rails-security, rails-active-job, rails-active-storage, rails-performance, rails-test-engineering |
| Validation/invariant | rails-validations | rails-active-record, rails-test-engineering |
| Rails Validation deep engineering | rails-validations | rails-active-record, rails-active-model, rails-associations, rails-database-engineering, rails-action-controller, rails-action-view, rails-api-integration, rails-i18n, rails-security, rails-performance, rails-test-engineering |
| Authentication/session | rails-authentication | rails-action-controller, rails-test-engineering, session-fixation-rotation |
| Rails test design | rails-test-engineering | relevant implementation skill, ruby-tdd-refactoring |
| Rails generator/scaffold | rails-generators | relevant Rails skill, rails-test-engineering, pattern:scaffold-lifecycle |
| `rails new` versus generator | rails-application-bootstrap | rails-generators, ruby-toolchain, ruby-runtime-compatibility |
| Rails REST resource | rails-routing | rails-action-controller, rails-authentication, rails-test-engineering, pattern:rest-resource |
| Route precedence/shadowing | rails-routing | rails-action-controller, rails-test-engineering, pattern:route-precedence-contract |
| Nested/shallow route design | rails-routing | rails-associations, rails-authentication, rails-test-engineering, pattern:nested-route-boundary |
| Route scopes/namespaces/constraints | rails-routing | rails-action-controller, rails-security, rails-test-engineering, pattern:route-scope-namespace-contract, pattern:route-constraint-contract |
| URL helper/polymorphic routing | rails-routing | rails-action-view, rails-action-mailer, rails-i18n, rails-test-engineering, pattern:route-helper-contract |
| Routing concerns/direct/resolve | rails-routing | rails-test-engineering, pattern:route-concern-contract, pattern:direct-route-resolution |
| Mounted Rack/engine endpoint | rails-routing | rails-security, rails-test-engineering, pattern:mounted-endpoint-boundary |
| Catch-all/redirect fallback routing | rails-routing | rails-action-controller, rails-security, rails-test-engineering, pattern:catch-all-route-boundary |
| Rails Authentication engineering | rails-authentication | rails-action-controller, rails-security, rails-security-engineering, rails-api-integration, rails-observability, rails-test-engineering |
| Rails Authorization engineering | rails-authorization | rails-authentication, rails-security, rails-security-engineering, rails-active-record, rails-active-job, rails-action-cable, rails-api-integration, rails-database-engineering, rails-test-engineering, pattern:authorized-scope-boundary, pattern:tenant-isolation-authorization |
| Rails Hotwire engineering | rails-hotwire | rails-action-controller, rails-action-view, rails-authentication, rails-authorization, rails-security, rails-i18n, rails-action-cable, rails-caching, rails-test-engineering, pattern:turbo-frame-contract, pattern:stimulus-controller-boundary |
| Rails Asset and Build Infrastructure engineering | rails-asset-build-engineering | rails-hotwire, rails-production-runtime, rails-release-engineering, rails-security-engineering, ruby-runtime-compatibility, rails-test-engineering |
| Rails deployment/hosting | rails-release-engineering | rails-architecture, ruby-debugging |
| Rails performance/scalability | rails-performance | ruby-performance, rails-active-record, rails-database-engineering, rails-active-job, rails-observability, ruby-concurrency, rails-test-engineering |
| Rails caching engineering | rails-caching | rails-performance, ruby-performance, rails-active-record, rails-database-engineering, rails-active-job, rails-observability, rails-security, rails-security-engineering, rails-test-engineering |
| Rails email / Action Mailer | rails-action-mailer | rails-active-job, rails-api-integration, rails-security, rails-security-engineering, rails-observability, rails-test-engineering, rails-distributed-systems |
| Rails Active Storage / file attachments | rails-active-storage | rails-security, rails-security-engineering, rails-active-job, rails-api-integration, rails-performance, rails-caching, rails-observability, rails-production-runtime, rails-test-engineering |
| Rails Action Cable / realtime WebSockets | rails-action-cable | rails-security, rails-security-engineering, rails-active-job, rails-event-driven-messaging, rails-distributed-systems, rails-reliability-engineering, rails-performance, ruby-performance, ruby-concurrency, rails-production-runtime, rails-release-engineering, rails-observability, rails-test-engineering |
| External stream ingestion (consuming provider feeds/WebSockets) | rails-external-stream-ingestion | ruby-concurrency, rails-reliability-engineering, rails-caching, rails-api-integration, rails-observability, rails-production-runtime, rails-test-engineering, rails-action-cable |
| Domain state machines / durable workflow state | rails-state-machine-engineering | rails-active-record, rails-database-engineering, rails-distributed-systems, rails-event-driven-messaging, rails-external-stream-ingestion, rails-api-integration, rails-observability, rails-test-engineering |
| Trading execution safety / order placement through brokers | trading-execution-safety | rails-state-machine-engineering, rails-api-integration, ruby-financial-data-integrity, trading-market-data-and-backtesting, rails-external-stream-ingestion, rails-reliability-engineering, rails-observability, rails-test-engineering |
| Financial data integrity / money and ledger arithmetic | ruby-financial-data-integrity | rails-database-engineering, trading-execution-safety, rails-state-machine-engineering, rails-api-integration, rails-active-record, rails-observability, rails-test-engineering |
| Market data and backtesting integrity | trading-market-data-and-backtesting | trading-execution-safety, ruby-financial-data-integrity, rails-external-stream-ingestion, rails-database-engineering, ruby-tdd-refactoring, rails-observability |
| LLM integration / model calls in Ruby applications | ruby-llm-integration | ruby-dependency-injection, rails-api-integration, rails-security, rails-observability, trading-execution-safety, rails-active-job, ruby-tdd-refactoring |
| Rails I18n / localization | rails-i18n | rails-routing, rails-action-view, rails-validations, rails-api-integration, rails-action-mailer, rails-active-job, rails-caching, rails-security, rails-test-engineering, ruby-concurrency |
| Rails Action Text / rich text | rails-action-text | rails-action-view, rails-active-record, rails-validations, rails-active-storage, rails-security, rails-security-engineering, rails-i18n, rails-caching, rails-performance, ruby-performance, rails-api-integration, rails-active-job, rails-test-engineering |
| Rails API and integration architecture | rails-api-integration | rails-routing, rails-action-controller, rails-authentication, rails-security, rails-observability, rails-active-job, ruby-api-design, ruby-gems-io-services, ruby-dependency-injection, rails-test-engineering |
| Distributed systems and service architecture | rails-distributed-systems | rails-api-integration, rails-active-job, rails-database-engineering, ruby-concurrency, rails-observability, rails-production-runtime, rails-security, rails-test-engineering |
| Event-driven messaging architecture | rails-event-driven-messaging | rails-distributed-systems, rails-active-job, rails-api-integration, rails-observability, rails-production-runtime, ruby-concurrency, rails-security, rails-test-engineering |
| Reliability engineering and resilience | rails-reliability-engineering | rails-observability, rails-performance, rails-api-integration, rails-distributed-systems, rails-event-driven-messaging, rails-production-runtime, rails-active-job, ruby-concurrency, rails-database-engineering, rails-security, rails-test-engineering |
| Incident response and operational debugging | rails-incident-engineering | rails-observability, rails-reliability-engineering, rails-production-runtime, rails-active-job, rails-event-driven-messaging, rails-distributed-systems, rails-security, rails-security-engineering, rails-performance, rails-test-engineering |
| Release engineering and release readiness | rails-release-engineering | rails-production-runtime, rails-database-engineering, rails-reliability-engineering, rails-incident-engineering, rails-security-engineering, rails-api-integration, rails-active-job, rails-event-driven-messaging, rails-test-engineering |
| Security engineering and threat modeling | rails-security-engineering | rails-security, rails-authentication, rails-api-integration, rails-distributed-systems, rails-event-driven-messaging, rails-reliability-engineering, rails-database-engineering, rails-test-engineering |
| Rails code-quality review | rails-architecture | relevant Rails skill, ruby-clean-code, rails-test-engineering, pattern:rails-best-practice-review |
| Code review/refactor | ruby-clean-code | ruby-method-design, ruby-tdd-refactoring |
| RuboCop/linting review | rubocop | ruby-clean-code, relevant implementation skill, pattern:rubocop-review |
| Quality gate, lint gate, CI gate, or verification entrypoint setup | rails-quality-gate | rubocop, rails-security, rails-security-engineering, rails-test-engineering |
| RuboCop baseline, ratchet, or .rubocop_todo.yml enforcement | rails-quality-gate | rubocop, rails-architecture |
| Agent config security, rules poisoning, hidden unicode, or CODEOWNERS for agent files | rails-agent-config-security | rails-security, rails-security-engineering, rails-quality-gate |
| ArchSpec, Packwerk, architecture specification, layer boundaries, or domain boundaries | rails-executable-architecture | rails-architecture, rails-quality-gate, stack-minimality |
| Flay, Reek, Flog, RubyCritic, structural duplication, OO smells, or complexity pain | rails-structural-analysis | rails-quality-gate, stack-minimality, ruby-clean-code |
| Scope tier classification, IDD report, design decision, or mixed-architecture tie-breaking | rails-design-decision | planning-spec, rails-executable-architecture, stack-minimality |
| Host adapter hooks, agent hooks for Claude Code, Cursor, OpenCode, Codex, or Antigravity | rails-host-adapters | rails-quality-gate, rails-agent-config-security |
| Sorbet, RBS, Steep, gradual typing, or type signatures for Rails seams | rails-gradual-typing | rubocop, rails-executable-architecture |
| Git hooks, lefthook, strong_migrations, Bullet, or N+1 detection wiring | rails-git-hooks | rails-quality-gate, rails-database-engineering, rails-performance |
| Test-driven change | ruby-tdd-refactoring | relevant implementation skill |
| Primitive with domain behavior | ruby-data-types | ruby-oop, pattern:value-object |
| Multi-step application workflow | ruby-service-objects | ruby-poro, ruby-domain-modeling, pattern:service-object, pattern:application-service, ruby-tdd-refactoring |
| Explicit application command | ruby-service-objects | ruby-api-design, pattern:command-object, ruby-tdd-refactoring |
| Reusable business decision | ruby-domain-modeling | pattern:policy-object, pattern:specification, ruby-tdd-refactoring |
| Interchangeable implementation | ruby-object-composition | ruby-dependency-injection, pattern:strategy-object, pattern:factory, ruby-tdd-refactoring |
| External boundary | ruby-dependency-injection | pattern:adapter, pattern:dependency-injection, pattern:external-api-client |
| Complex object construction | ruby-object-composition | pattern:factory, pattern:builder, ruby-tdd-refactoring |
| Optional collaborator with safe no-op | ruby-object-composition | pattern:null-object, ruby-tdd-refactoring |
| Layer behavior around stable interface | ruby-object-composition | pattern:decorator, ruby-tdd-refactoring |
| Complex subsystem interface | ruby-object-composition | pattern:facade, ruby-tdd-refactoring |
| Complex persistence abstraction | ruby-domain-modeling | pattern:repository, rails-active-record, rails-test-engineering |
| Repeated state-specific behavior | ruby-domain-modeling | pattern:state-object, ruby-tdd-refactoring |
| Rails presentation transformation | rails-action-view | pattern:presenter, rails-test-engineering |
| Interchangeable algorithm/policy | ruby-oop | pattern:strategy-object |
| Replace inheritance with collaborators | ruby-oop | pattern:composition-over-inheritance |
| External/legacy API boundary | ruby-gems-io-services | ruby-api-design, pattern:external-api-client, pattern:adapter, ruby-debugging |
| Reusable Ruby gem/library | ruby-gems-io-services | ruby-api-design, pattern:ruby-gem |
| Complex/read-oriented Rails query | rails-active-record | pattern:query-object, rails-test-engineering |
| Multi-model/input validation boundary | rails-action-controller | pattern:form-object, rails-validations |
| Authorization boundary | rails-authentication | pattern:policy-boundary, rails-test-engineering |
| Atomic multi-write workflow | rails-active-record | pattern:transaction-boundary, rails-test-engineering |
| End-to-end Rails endpoint | rails-architecture | pattern:request-flow, rails-test-engineering |
| Bug regression coverage | ruby-debugging | pattern:regression-test, ruby-tdd-refactoring |
| Pair-search on sorted data | ruby-collections | pattern:two-pointers, ruby-tdd-refactoring |
| Repeated membership/counting | ruby-collections | pattern:frequency-map, ruby-tdd-refactoring |

## Runtime compatibility

```text
ruby-runtime-compatibility
  + relevant Ruby/Rails skill
  + ruby-tdd-refactoring (when upgrading behavior)
  + rubocop (when lint/tooling compatibility changes)
```

Resolve runtime evidence before using version-sensitive APIs. Do not choose between conflicting authoritative sources without clarification.

## Composition patterns

### Endpoint + persistence

```text
rails-routing
  + rails-action-controller
  + rails-active-record
  + rails-validations (when invariants change)
  + rails-test-engineering
  + ruby-clean-code
```

### Bug fix

```text
ruby-debugging
  + relevant implementation skill
  + ruby-tdd-refactoring
```

### RuboCop review

```text
rubocop
  + relevant implementation skill
  + ruby-clean-code
  + pattern:rubocop-review
  + ruby-tdd-refactoring (behavior changes)
```

Select plugins from `data/rubocop/plugins.yml` only when repository dependencies or the task justify them.

### Rails quality review

```text
rails-architecture
  + relevant Rails implementation skill
  + ruby-clean-code
  + rails-test-engineering
  + pattern:rails-best-practice-review
```

Treat analyzer findings as signals. Translate historical rules to the actual Rails version and repository contract.

### Change review

```text
change-review
  + owning skill(s) of each touched boundary (their change contracts are Standards sources)
  + rubocop (report whether it ran; do not repeat its findings)
  + stack-minimality-review (only when size or simplicity is in question)
```

Report the Standards and Spec axes separately; never re-rank findings across them.

### Planning layer

```text
planning-wayfinder   (effort larger than one session: map of decisions)
  -> planning-interview  (settle each decision with the user)
  -> planning-spec       (write up the destination, with agreed test seams)
  -> planning-tickets    (vertical slices with blocking edges)
  -> agent-workflow      (implement one ticket per session)
  -> change-review       (standards and spec axes before merge)
planning-tracker underlies every step: local Markdown by default, or GitHub Issues.
```

Skip steps the work does not need: a small, clear change goes straight to `planning-spec` or implementation. Planning skills produce decisions and items, never code.

### Cross-cutting refactor

```text
ruby-clean-code
  + affected implementation skill(s)
  + ruby-tdd-refactoring
```

## Routing quality contract

Routing cases in router/ROUTING_CASES.yml are executable design contracts for overlap-heavy tasks. They document intended **Primary skill** ownership and supporting **Secondary skill** composition.

A **routing case** is not a keyword classifier. The agent must inspect the task and repository before applying it.

For authentication and authorization, keep identity establishment separate from permission decisions. Cross-boundary authorization must compose the authoritative authorization skill with the execution boundary rather than treating a controller check as sufficient.

When a task spans boundaries, route to the dominant owner first and add dependent skills only when they contribute an actual constraint, implementation boundary, or verification requirement.

## Conflict resolution

When skills appear to disagree:

1. explicit user requirement wins
2. existing observable behavior and tests come next
3. project conventions next
4. source-backed skill guidance next
5. generic preferences last

When evidence is insufficient, inspect more of the repository instead of guessing.

## Agent execution loop

```text
classify task
  -> resolve version
  -> inspect repository
  -> select skills
  -> state intended change
  -> implement smallest coherent patch
  -> run focused verification
  -> run regression checks
  -> inspect diff
  -> report changed/verified/not-verified
```

## Pattern selection

Patterns are selected **after** skills classify the task.

Use this sequence:

```text
classify task
  -> select skill(s)
  -> inspect repository
  -> check whether an existing local pattern already solves the shape
  -> apply the smallest suitable pattern
  -> adapt names/structure to repository conventions
  -> verify behavior
```

Patterns are optional implementation shapes, not architecture mandates. Book-derived patterns are selected only when the repository/task shape justifies them.

### Pattern restraint

A pattern must not be introduced solely because a trigger matches. Before selecting one, ask whether the direct implementation is already clear, whether the abstraction has a stable responsibility, and whether it reduces coupling or improves testability. Negative design cases are intentional: sometimes the correct architecture is no new object.

### Design-pattern selection matrix

| Problem shape | Candidate pattern |
|---|---|
| Meaningful immutable value | value-object |
| One application workflow | service-object / command |
| Shared service entry-point convention | application-service |
| Reusable business decision | policy-object / specification |
| Interchangeable algorithm | strategy-object |
| External interface mismatch | adapter |
| Add behavior around stable interface | decorator |
| Hide complex subsystem | facade |
| Vary object construction | factory |
| Complex staged construction | builder |
| Safe no-op collaborator | null-object |
| Complex persistence boundary | repository / query-object |
| State-specific behavior | state-object |
| Presentation transformation | presenter |
| Replaceable collaborator | dependency-injection |

Pattern choice is a candidate, not an automatic verdict. Prefer the smallest abstraction supported by repository evidence.

### Pattern composition examples

#### Service workflow

```text
ruby-oop
  + ruby-method-design
  + ruby-gems-io-services (when external boundaries exist)
  + pattern:service-object
  + ruby-tdd-refactoring
```

#### Rails endpoint

```text
rails-routing
  + rails-action-controller
  + rails-authentication (when protected)
  + rails-active-record
  + pattern:request-flow
  + rails-test-engineering
```

#### Complex query

```text
rails-active-record
  + rails-associations
  + pattern:query-object
  + rails-test-engineering
```

#### Bug fix

```text
ruby-debugging
  + relevant implementation skill
  + pattern:regression-test
  + ruby-tdd-refactoring
```

Do not use a pattern simply because it exists. If a direct implementation is clearer and fits the repository, prefer the direct implementation.


## Book Integration v2 routing examples

### External API client

    ruby-gems-io-services
      + ruby-api-design
      + pattern:external-api-client
      + pattern:adapter (when provider/legacy transport needs isolation)
      + ruby-tdd-refactoring discipline

### Rails REST resource

    rails-routing
      + rails-action-controller
      + rails-authentication (when protected)
      + pattern:rest-resource
      + pattern:request-flow
      + rails-test-engineering

### Rails scaffold cleanup

    rails-generators
      + pattern:scaffold-lifecycle
      + relevant resource skills
      + rails-test-engineering

### Ruby gem extraction

    ruby-gems-io-services
      + ruby-api-design
      + pattern:ruby-gem
      + ruby-tdd-refactoring

## Concurrency

```text
shared mutable state / concurrent I/O / Thread / Queue / Mutex / deadlock
  -> ruby-concurrency
  -> ruby-runtime-compatibility when runtime-sensitive
  -> ruby-dependency-injection when collaborators require isolation
  -> ruby-debugging + ruby-tdd-refactoring for concurrency defects
  -> bounded-concurrency only when capacity and lifecycle justify it
```

Do not activate concurrency merely because code is slow. First establish the workload, bottleneck, ownership model, and existing Rails/repository executor infrastructure.
## Security

```text
authentication / authorization / untrusted input / scanner finding / secrets / injection / webhook / tenant isolation
  -> rails-security
  -> ruby-runtime-compatibility when version-sensitive
  -> relevant Rails skill (controllers, Active Record, authentication, testing)
  -> security-boundary-review when a concrete trust boundary needs review
  -> ruby-debugging when diagnosing a security defect
```

Security findings are reviewed as trust-boundary/data-flow evidence. Do not reduce security work to a style/lint pass.
## Performance

```text
slow endpoint / job / query / memory / allocations / benchmark / profiler / cache
  -> ruby-performance
  -> rails-active-record when DB/query work is involved
  -> ruby-concurrency when concurrency/capacity is involved
  -> rails-security when cache/auth/tenant boundaries are security-sensitive
  -> performance-investigation when a measured bottleneck needs a concrete optimization
  -> cache-boundary when introducing or reviewing cache semantics
```

Do not activate performance guidance merely because code could theoretically be optimized. Require a workload, symptom, or explicit measurable target.

## Rails Performance

```text
slow Rails endpoint / Active Record N+1 / query plan / cache stampede /
connection pool / Puma capacity / job throughput / Rails memory
  -> rails-performance
  -> ruby-performance for profiling, allocations, GC, or benchmark methodology
  -> rails-active-record for query implementation
  -> rails-database-engineering for index, lock, pool, and database capacity changes
  -> rails-active-job for background-job execution semantics
  -> rails-observability for telemetry and production evidence
  -> ruby-concurrency for thread/worker contention and capacity reasoning
  -> rails-test-engineering for regression and deterministic performance tests
```

Require a workload or measurable symptom. Inspect actual Rails/database/runtime configuration before changing concurrency, caching, query shape, or indexes.

## Rails API and integration architecture

```text
API contract / versioning / serialization / external HTTP / webhook /
idempotency / retry / rate limit / provider adapter / integration test
  -> rails-api-integration
  -> rails-routing for dispatch
  -> rails-action-controller for HTTP orchestration
  -> rails-authentication for identity/session
  -> rails-security for trust boundaries/secrets
  -> rails-observability for correlation/diagnostics
  -> rails-active-job for asynchronous processing
  -> ruby-api-design for public Ruby contracts
  -> ruby-gems-io-services for transport/dependency boundaries
  -> ruby-dependency-injection for replaceable clients/transports
  -> rails-test-engineering for contract/integration tests
```

Classify the boundary first. Preserve existing API/auth/versioning conventions and make retry, idempotency, replay, and error semantics explicit.

### Integration pattern selection

| Problem shape | Pattern |
|---|---|
| API consumers must survive a contract change | pattern:api-contract-versioning |
| Provider client needs bounded timeout/retry behavior | pattern:resilient-http-client |
| Provider sends signed callbacks | pattern:webhook-ingestion |
| Mutation may arrive more than once | pattern:idempotent-request |

### GraphQL (graphql-ruby)

A GraphQL schema is an API contract, so `rails-api-integration` owns it and loads `references/graphql.md`. The policy decision stays with `rails-authorization`, and batching evidence with `rails-performance`.

| Task | Primary | Secondary |
|---|---|---|
| Add or change a GraphQL type, field, mutation, or resolver | rails-api-integration | rails-authorization, rails-test-engineering |
| Protect GraphQL objects, fields, mutations, or lists | rails-authorization | rails-api-integration, rails-security-engineering |
| N+1 queries in GraphQL resolvers or Dataloader sources | rails-performance | rails-api-integration, rails-active-record |
| Limit GraphQL query depth, complexity, or introspection | rails-api-integration | rails-security-engineering, rails-performance |

## Zeitwerk / autoloading

```text
constant/file-path/load/reload/eager-load/namespace/inflection issue
  -> rails-zeitwerk
  -> ruby-runtime-compatibility
  -> rails-architecture when application structure changes
  -> ruby-debugging for loader failures
  -> zeitwerk-structure-review for concrete structural review
```

Do not add arbitrary `require` or `require_dependency` calls before identifying the expected constant, loader root, namespace, and inflection.


## Active Job / background jobs

```text
background job / Active Job / ApplicationJob / perform_later / retry / discard / queue / Solid Queue
  -> rails-active-job
  -> ruby-runtime-compatibility
  -> ruby-tdd-refactoring
  -> rails-active-record when persistence or transaction boundaries are involved
  -> ruby-concurrency when overlap/capacity/concurrency is involved
  -> rails-security when authorization, secrets, or tenant isolation is involved
  -> idempotent-job when repeated side effects must be safe
  -> job-retry-policy when exception semantics need explicit retry/discard design
  -> transactional-job-enqueue when commit timing affects correctness
  -> concurrency-controlled-job when per-resource overlap must be bounded
```

Do not treat "runs in the background" as sufficient design. Resolve serialization, idempotency, retry, transaction, concurrency, observability, and recovery semantics.


## Rails request lifecycle / observability

```text
API error handling / Rails.error / error reporting / request ID / logging /
ActiveSupport::Notifications / instrumentation / health / liveness / readiness
  -> rails-observability
  -> rails-action-controller
  -> ruby-debugging
  -> rails-security when sensitive-data or trust-boundary concerns exist
  -> ruby-performance when logging/instrumentation has measurable overhead
  -> request-error-boundary for stable exception-to-HTTP mappings
  -> request-observability for correlation/logging/metrics
  -> health-endpoint for liveness/readiness semantics
  -> instrumentation-event for stable application events
```

Prefer an existing framework/request boundary over introducing duplicate middleware or controller callbacks.


## Rails data modeling

```text
new tables / normalization / keys / STI vs delegated types vs polymorphic /
JSON column vs relational columns / snapshots / soft deletion /
denormalization / legacy schema mapping
  -> rails-data-modeling (decide what the schema represents and which constraints it needs)
  -> rails-associations (declare the relationships)
  -> rails-database-engineering (migrate, backfill, and roll out constraints safely)
  -> rails-active-record (query and persistence semantics)
  -> ruby-domain-modeling when the Ruby domain object model is also changing
```

Decide the model before writing migrations; the database constraint, not the validation, is the integrity guarantee.

## Rails database engineering

```text
migration / schema / index / constraint / backfill / transaction /
locking / isolation / deadlock / connection pool / query plan /
zero-downtime database change
  -> rails-database-engineering
  -> rails-active-record
  -> rails-test-engineering
  -> ruby-concurrency when contention/capacity is involved
  -> ruby-performance when query/index/pool performance is the measured problem
  -> ruby-runtime-compatibility for version-sensitive database APIs
  -> rails-security when database changes affect tenant isolation or sensitive data
  -> expand-contract-migration for rolling-deploy compatibility
  -> production-index for live index changes
  -> database-constraint for cross-writer invariants
  -> batched-backfill for production data transformation
  -> transaction-lock-boundary for concurrent state transitions
```

Do not treat a Rails migration as an isolated file. Inspect data volume, deployment overlap, database/adapter behavior, locks, and recovery semantics.


## Rails production runtime

```text
Puma / production process model / workers / threads / graceful shutdown /
zero-downtime release / Solid Queue topology / container lifecycle /
runtime configuration / release ordering / rollback
  -> rails-production-runtime
  -> rails-release-engineering
  -> rails-database-engineering when schema/migration is involved
  -> rails-active-job when queued work or Solid Queue is involved
  -> rails-observability for readiness/health/diagnostics
  -> ruby-concurrency for process/thread/fiber capacity
  -> ruby-performance for measured capacity/resource problems
  -> rails-security for secrets/configuration boundaries
```

Do not select worker counts, restart modes, or deployment sequencing from generic defaults. Inspect the actual platform/runtime configuration.


## Rails test engineering

```text
test boundary / request test / integration / system test / job test /
test isolation / flaky test / parallel tests / transactional tests /
test performance / CI test execution / fixtures / factories
  -> rails-test-engineering
  -> rails-test-engineering
  -> ruby-tdd-refactoring
  -> ruby-concurrency when thread/process concurrency is involved
  -> ruby-performance for measured test-runtime problems
  -> rails-active-job when job queue semantics are tested
  -> rails-database-engineering when test behavior depends on DB transactions/locks
  -> rails-security when security boundaries are the contract under test
```

Use the repository's existing test framework and helpers. Do not introduce a second testing stack merely because it offers a different style.


## Distributed systems and service architecture

```text
cross-process/service boundary / queue / broker / event / outbox / inbox /
eventual consistency / saga / distributed lock / replay / reconciliation /
multi-region / data residency / region failover
  -> rails-distributed-systems
  -> rails-api-integration for synchronous APIs/webhooks and contract compatibility
  -> rails-active-job for asynchronous execution/retry/concurrency
  -> rails-database-engineering for transaction/constraint/locking ownership
  -> ruby-concurrency for in-process coordination and capacity
  -> rails-observability for correlation/causation and state transitions
  -> rails-production-runtime for process topology and rollout/shutdown
  -> rails-security for cross-service trust and credentials
  -> rails-test-engineering for deterministic failure/replay coverage
```

Classify the failure model before selecting a mechanism. Prefer local atomicity over distributed coordination when one owner can enforce the invariant.

### Distributed pattern selection

| Problem shape | Pattern |
|---|---|
| Independent service/data ownership | pattern:distributed-service-boundary |
| Database commit must hand off a message atomically | pattern:outbox-publication |
| At-least-once consumer needs durable deduplication | pattern:inbox-deduplication |
| Delivery/ack/replay semantics need explicit contract | pattern:message-delivery-contract |
| Workflow spans independent transactions | pattern:saga-orchestration |
| Cross-process exclusion is unavoidable | pattern:distributed-lock |
| Writes or residency span regions | pattern:multi-region-data-boundary |
| Consumers observe asynchronous propagation | pattern:eventual-consistency |


## Event-driven messaging architecture

```text
event/command / broker / queue / stream / topic / partition / consumer group /
schema evolution / dead letter / replay / lag / message tracing / capacity
  -> rails-event-driven-messaging
  -> rails-distributed-systems for ownership, consistency, and failure model
  -> rails-api-integration for synchronous boundaries and provider contracts
  -> rails-active-job for Rails-managed asynchronous execution
  -> rails-observability for correlation and message lifecycle
  -> rails-production-runtime for consumer process/shutdown topology
  -> ruby-concurrency for bounded consumer concurrency
  -> rails-security for trust, permissions, and secrets
  -> rails-test-engineering for deterministic message/failure tests
```

Classify the message before designing transport mechanics. Keep broker-specific types at the handler boundary and treat replay as a production capability.

### Messaging pattern selection

| Problem shape | Pattern |
|---|---|
| Shared message metadata/identity contract | pattern:event-envelope |
| Old/new producers and consumers coexist | pattern:event-schema-evolution |
| Ordering and parallel consumer topology | pattern:consumer-group-partitioning |
| Poison-message containment and replay | pattern:dead-letter-replay |
| End-to-end message lifecycle diagnostics | pattern:message-observability |
| Lag/backpressure/downstream capacity | pattern:broker-capacity |
| Isolate broker mechanics from domain logic | pattern:message-handler-boundary |


## Reliability engineering and resilience

```text
SLO/SLI / error budget / dependency failure / circuit breaker / bulkhead /
load shedding / graceful degradation / overload / cascading failure /
RTO/RPO / failover / restore / reconciliation / resilience testing
  -> rails-reliability-engineering
  -> rails-observability for user-impact telemetry, health, correlation, alerts
  -> rails-performance for workload, saturation, throughput, and capacity evidence
  -> rails-api-integration for timeout/retry/fallback around synchronous dependencies
  -> rails-distributed-systems for cross-service failure, consistency, and recovery
  -> rails-event-driven-messaging for queue lag, retries, DLQ, and consumer capacity
  -> rails-production-runtime for process lifecycle, shutdown, rollout, and recovery
  -> rails-active-job for job retry/concurrency semantics
  -> ruby-concurrency for bounded execution and resource isolation
  -> rails-database-engineering for DB capacity, replicas, locking, and recovery state
  -> rails-security for fail-safe authorization/tenant boundaries
  -> rails-test-engineering for deterministic resilience verification
```

Start with the user-visible reliability objective and failure model. Choose the smallest containment or recovery mechanism that is justified by evidence.

### Reliability pattern selection

| Problem shape | Pattern |
|---|---|
| Define service-level reliability target and budget | pattern:slo-error-budget |
| Classify a dependency's criticality and failure behavior | pattern:dependency-failure-boundary |
| Stop repeated calls into an unhealthy dependency | pattern:circuit-breaker |
| Isolate shared capacity between workloads | pattern:bulkhead-isolation |
| Protect critical work under overload | pattern:load-shedding |
| Preserve useful behavior during dependency failure | pattern:graceful-degradation |
| Define restore/failover/reconciliation targets | pattern:recovery-objectives |
| Verify failure containment and recovery | pattern:resilience-testing |


## Security engineering and threat modeling

```text
threat model / trust boundary / asset / attacker capability /
authorization matrix / tenant isolation / secret management / SSRF /
dependency supply chain / defense in depth / abuse case / residual risk
  -> rails-security-engineering
  -> rails-security for Rails-specific security controls and scanners
  -> rails-authentication for identity/session mechanisms
  -> rails-api-integration for API/webhook/provider boundaries
  -> rails-distributed-systems for cross-service trust and consistency
  -> rails-event-driven-messaging for message trust/replay boundaries
  -> rails-reliability-engineering for failure-safe degradation and recovery
  -> rails-database-engineering for database-enforced invariants
  -> rails-test-engineering for executable security contracts
```

Start from assets and trust boundaries. Use the narrowest existing security control that owns the decision, then add defense in depth only for a distinct failure mode.

### Security pattern selection

| Problem shape | Pattern |
|---|---|
| Formal security architecture review | pattern:threat-model |
| New or changing trust relationship | pattern:trust-boundary |
| Complex role/resource/tenant permissions | pattern:authorization-matrix |
| Cross-tenant access review | pattern:tenant-isolation-review |
| Credential/secret lifecycle | pattern:secret-management-boundary |
| Arbitrary outbound URL/network access | pattern:ssrf-outbound-boundary |
| Gem/CI/build/release dependency risk | pattern:dependency-supply-chain |
| Turn a security finding into durable test coverage | pattern:security-regression |


## Rails incident engineering

```
production incident / incident response / triage / alert / runbook /
diagnostic context / timeline / mitigation / recovery verification /
post-incident review / operational debugging
  -> rails-incident-engineering
  -> rails-observability for telemetry, correlation, error reporting, and health semantics
  -> rails-reliability-engineering for SLI/SLO, failure containment, overload, and recovery objectives
  -> rails-production-runtime for deploy/process lifecycle and rollback mechanics
  -> rails-active-job for job execution/retry state
  -> rails-event-driven-messaging for broker/consumer/replay evidence
  -> rails-distributed-systems for cross-service ownership and consistency
  -> rails-security / rails-security-engineering for secure incident access and trust boundaries
  -> rails-performance when latency, saturation, or capacity evidence is the incident signal
```

Incident response starts from affected user/system contract and evidence, not from the loudest exception. Prefer existing telemetry and reversible mitigation before state-changing intervention.

### Incident pattern selection

| Problem shape | Pattern |
|---|---|
| Establish incident scope, onset, and hypothesis | pattern:incident-triage |
| Create an executable operator procedure | pattern:operational-runbook |
| Make paging signals actionable | pattern:alert-actionability |
| Preserve correlation context across boundaries | pattern:diagnostic-context |
| Build a factual incident timeline | pattern:incident-timeline |
| Debug production safely | pattern:safe-production-debugging |
| Prove recovery beyond process health | pattern:recovery-verification |
| Convert an incident into durable engineering change | pattern:post-incident-review |


## Rails release engineering

```
release readiness / CI-CD release / artifact promotion / release gate /
progressive delivery / canary / staged rollout / environment parity /
rollback / roll-forward / release health / release evidence
  -> rails-release-engineering
  -> rails-release-engineering for basic hosting/deployment mechanics
  -> rails-production-runtime for process lifecycle, readiness, shutdown, and runtime compatibility
  -> rails-database-engineering for migration/schema compatibility
  -> rails-reliability-engineering for SLI/SLO and recovery objectives
  -> rails-incident-engineering for failed-release operational response
  -> rails-security-engineering for supply-chain/provenance and security-sensitive release controls
  -> rails-api-integration / rails-event-driven-messaging / rails-active-job for cross-boundary compatibility
  -> rails-test-engineering for executable release-contract tests
```

Release engineering owns change propagation and evidence. Reuse existing runtime and deployment primitives instead of creating duplicate release mechanisms.

### Release pattern selection

| Problem shape | Pattern |
|---|---|
| Proportional risk classification | pattern:release-risk-classification |
| Source-to-artifact identity | pattern:artifact-provenance |
| Evidence-backed promotion gate | pattern:deployment-gate |
| Controlled production exposure | pattern:progressive-delivery |
| Staging/production drift | pattern:environment-parity |
| Rollback versus forward recovery | pattern:rollback-rollforward |
| Post-deploy success verification | pattern:release-health-verification |
| Durable release audit trail | pattern:release-evidence |
```


## Rails caching engineering

```
cache key / freshness / invalidation / fragment cache / low-level cache /
response cache / cache store / stampede / hot key / cache warming /
cache failure / eviction / cache capacity / tenant cache isolation
  -> rails-caching
  -> rails-performance for workload, baseline, bottleneck, and re-measurement
  -> ruby-performance for Ruby runtime/cache serialization cost
  -> rails-active-record for source query and persistence semantics
  -> rails-database-engineering for authoritative state and transaction boundaries
  -> rails-active-job for warming/invalidation work
  -> rails-observability for cache telemetry and diagnostics
  -> rails-security / rails-security-engineering for authorization and tenant isolation
  -> rails-test-engineering for deterministic cache contract tests
```

Caching is a correctness boundary. Define identity, freshness, invalidation, failure, and capacity before optimizing hit rate.

### Cache pattern selection

| Problem shape | Pattern |
|---|---|
| Basic cache correctness boundary | pattern:cache-boundary |
| Tenant/user/authorization key isolation | pattern:cache-key-isolation |
| Domain-owned invalidation | pattern:cache-invalidation-contract |
| Stampede/concurrent recomputation | pattern:cache-stampede-control |
| Cache-store outage/failure semantics | pattern:cache-failure-boundary |
| Bounded prewarming | pattern:cache-warming-strategy |
| Cache capacity/eviction review | pattern:cache-capacity-review |
## Rails Active Support

~~~
Active Support / ActiveSupport / ActiveSupport::Concern /
ActiveSupport::CurrentAttributes / ActiveSupport::Notifications /
ActiveSupport::Callbacks / class_attribute / core extensions /
Active Support instrumentation / Time.zone / safe_constantize /
Active Support inflection / reusable Rails concern
  -> rails-active-support
  -> rails-observability for production telemetry, logging, metrics, health, and diagnostics
  -> ruby-concurrency for thread/fiber safety and context isolation
  -> rails-zeitwerk for autoloading and constant-loading ownership
  -> rails-active-model / rails-active-record for model-specific callbacks, attributes, and persistence lifecycle
  -> rails-i18n for locale/timezone presentation contracts
  -> rails-security / rails-security-engineering for dynamic constantization, context isolation, and sensitive instrumentation payloads
  -> rails-test-engineering for state-isolated framework tests
~~~

Active Support primitives are framework infrastructure. Keep inherited configuration, request context, callbacks, and instrumentation explicit; do not turn them into hidden global state or domain-event mechanisms.

### Active Support pattern selection

| Problem shape | Pattern |
|---|---|
| Active Support require/load footprint | pattern:active-support-loading-boundary |
| Concern composition/dependencies | pattern:active-support-concern-composition |
| Inherited class configuration | pattern:active-support-class-configuration |
| Request/execution context | pattern:active-support-current-context |
| Custom instrumentation | pattern:active-support-notifications-contract |
| Generic lifecycle callbacks | pattern:active-support-callback-boundary |
| Time/date/timezone semantics | pattern:active-support-time-semantics |
| Inflection/dynamic constantization | pattern:active-support-inflection-boundary |
| State-isolated Active Support tests | pattern:active-support-testing |

## Rails Active Model

~~~
Active Model / ActiveModel / ActiveModel::Model / ActiveModel::API /
ActiveModel::Attributes / ActiveModel::Validations / ActiveModel::Dirty /
ActiveModel::Callbacks / ActiveModel::Serialization / ActiveModel::Translation /
Active Model lint / model-like object / non-persisted model / form model
  -> rails-active-model
  -> ruby-poro / ruby-domain-modeling for domain-object ownership
  -> rails-validations for validation and error semantics
  -> rails-action-controller for input boundaries
  -> rails-action-view for forms, partials, and rendering
  -> rails-routing for to_param/model_name/form routing when applicable
  -> rails-i18n for translation and locale context
  -> rails-api-integration for serialized external representations
  -> rails-security for authorization/input/output safety
  -> rails-active-record when persistence/database lifecycle is intrinsic
  -> rails-test-engineering for model protocol and consumer tests
~~~

Active Model is a Rails-facing model protocol, not a substitute for Active Record or a generic service abstraction.

### Active Model pattern selection

| Problem shape | Pattern |
|---|---|
| Decide Active Model versus PORO/Active Record | pattern:active-model-boundary |
| Typed/default transient attributes | pattern:active-model-attributes-contract |
| Non-persisted validation/error contract | pattern:active-model-validation-contract |
| Dirty-state lifecycle | pattern:active-model-dirty-lifecycle |
| Explicit model lifecycle callbacks | pattern:active-model-callback-boundary |
| Form/URL/model conversion semantics | pattern:active-model-conversion-contract |
| Explicit serialization/privacy boundary | pattern:active-model-serialization-contract |
| Deterministic model protocol tests | pattern:active-model-testing |

## Rails Associations

~~~
belongs_to / has_one / has_many / has_many :through / HABTM /
association cardinality / foreign_key / class_name / primary_key /
inverse_of / polymorphic / dependent / destroy_async / nullify /
restrict_with_exception / restrict_with_error / autosave /
nested attributes / counter_cache / touch / before_add / after_add /
before_remove / after_remove / association extension
  -> rails-associations
  -> rails-active-record for Relation/query/materialization semantics
  -> rails-database-engineering for foreign keys, uniqueness, indexes, constraints, migrations, and transaction mechanics
  -> rails-validations for association validation/error behavior
  -> rails-security for authorization and tenant ownership
  -> rails-active-job for supported asynchronous association cleanup
  -> rails-active-storage for attachment cleanup and storage lifecycle
  -> rails-performance for measured association loading and N+1 work
  -> rails-test-engineering for deterministic relationship/lifecycle tests
  -> rails-zeitwerk when namespaced association constants or polymorphic type compatibility cross loader boundaries
~~~

Associations define relationship and lifecycle mechanics, not authorization. Make cardinality, join ownership, inverse behavior, dependent semantics, and loading contracts explicit.

### Association pattern selection

| Problem shape | Pattern |
|---|---|
| Define cardinality and ownership | pattern:association-cardinality-contract |
| Preserve bidirectional/inverse semantics | pattern:association-inverse-contract |
| Join-model relationship and mutation | pattern:through-association-contract |
| Bounded polymorphic targets | pattern:polymorphic-association-boundary |
| Parent/dependent lifecycle | pattern:association-dependent-lifecycle |
| Parent/child persistence coupling | pattern:association-autosave-contract |
| Counter cache/touch coupling | pattern:association-counter-touch-contract |
| Collection mutation callbacks | pattern:association-callback-contract |
| Association loading strategy | pattern:association-loading-contract |
| Relationship regression tests | pattern:association-testing |

## Rails Active Record

~~~
Active Record / ActiveRecord / ApplicationRecord / ActiveRecord::Relation /
query composition / scopes / default_scope / preload / eager_load / includes /
strict_loading / pluck / pick / save / update / destroy / delete /
update_all / delete_all / destroy_all / upsert / after_commit / callbacks
  -> rails-active-record
  -> rails-active-record for foundational model and persistence guidance
  -> rails-associations for relationship/cardinality/dependent behavior
  -> rails-validations for validation and error semantics
  -> rails-database-engineering for schema, constraints, transactions, locking, isolation, and query-plan mechanics
  -> rails-performance for measured query cost and N+1 investigation
  -> rails-security for tenant/authorization and dynamic-query safety
  -> rails-active-storage for attachment cleanup and storage lifecycle
  -> rails-active-job / rails-event-driven-messaging for durable asynchronous effects
  -> rails-test-engineering for deterministic lifecycle and query tests
~~~

Active Record owns persisted model and Relation semantics. Do not use default_scope, model existence, or callback presence as substitutes for authorization, workflow ownership, or database guarantees.

### Active Record pattern selection

| Problem shape | Pattern |
|---|---|
| Decide model versus service/domain ownership | pattern:active-record-model-boundary |
| Preserve query result/laziness contract | pattern:active-record-query-contract |
| Compose reusable Relations | pattern:active-record-relation-composition |
| Scope/default_scope design | pattern:active-record-scope-contract |
| Save/update/destroy lifecycle | pattern:active-record-persistence-lifecycle |
| Lifecycle and transactional callbacks | pattern:active-record-callback-contract |
| Bulk update/delete/upsert | pattern:active-record-bulk-write-boundary |
| Prevent accidental lazy loading | pattern:active-record-strict-loading |
| Destroy/delete/dependent behavior | pattern:active-record-deletion-contract |
| Query/lifecycle contract tests | pattern:active-record-testing |

## Rails Action Controller

~~~
Action Controller / ActionController / params.expect / strong parameters /
session / cookies / flash / before_action / after_action / around_action /
content negotiation / respond_to / request / response / ETag / Last-Modified /
conditional GET / 304 / streaming / send_data / send_file / rescue_from
  -> rails-action-controller
  -> rails-routing for route declaration and dispatch
  -> rails-action-controller for simple action-level design and basic response ownership
  -> rails-authentication for identity/session authentication
  -> rails-security / rails-security-engineering for CSRF, authorization, redirects, tenant isolation, and abuse cases
  -> rails-api-integration for external API and stable wire-contract concerns
  -> rails-observability for request telemetry, error reporting, and correlation
  -> rails-caching for cache identity, invalidation, and shared/private cache correctness
  -> rails-active-storage for attachment/download/storage lifecycle
  -> rails-active-job for asynchronous work delegated from controllers
  -> rails-i18n for locale context
  -> rails-test-engineering for deterministic request and lifecycle tests
~~~

Action Controller owns HTTP request/response mechanics. It should translate transport input, construct the response, and enforce controller lifecycle contracts without becoming the owner of business workflows.

### Action Controller pattern selection

| Problem shape | Pattern |
|---|---|
| Translate HTTP input into an application contract | pattern:action-controller-request-boundary |
| Permit/require nested parameters | pattern:strong-parameters-contract |
| Preserve status/body/header/redirect semantics | pattern:controller-response-contract |
| Session/cookie/flash lifecycle | pattern:controller-session-cookie-boundary |
| Callback scope and lifecycle | pattern:action-controller-callback-contract |
| Multiple response formats | pattern:controller-content-negotiation |
| ETag/Last-Modified conditional responses | pattern:conditional-response-cache |
| Large downloads/streaming | pattern:controller-streaming-download |
| Expected exception to HTTP mapping | pattern:controller-exception-boundary |
| Deterministic controller contract tests | pattern:action-controller-testing |

## Rails Action View

~~~
Action View / ActionView / view rendering / templates / partials / layouts /
strict locals / locals signature / helper boundary / output safety / html_safe /
raw HTML / sanitize / localized views / collection rendering / view performance
  -> rails-action-view
  -> rails-action-view for basic presentation responsibilities, template organization, and forms
  -> rails-action-controller for render/redirect/content negotiation and response ownership
  -> rails-i18n for locale context, fallback, and localization policy
  -> rails-caching for fragment/collection cache identity and invalidation
  -> rails-performance / ruby-performance for measured rendering/query/allocation work
  -> rails-security / rails-security-engineering for escaping, sanitization, XSS, authorization, and cache privacy
  -> rails-action-text for persisted rich content and attachment rendering
  -> rails-test-engineering for deterministic rendering and security tests
~~~

Action View owns response rendering, not business authorization or persistence. Treat templates, partials, layouts, helpers, and rendered HTML as explicit contracts.

### Action View pattern selection

| Problem shape | Pattern |
|---|---|
| Reusable partial inputs and locals | pattern:action-view-partial-contract |
| Stable partial local signature | pattern:action-view-strict-locals |
| HTML escaping/sanitization/output safety | pattern:action-view-output-safety |
| Layout selection/content slots | pattern:action-view-layout-contract |
| Presentation helper responsibility | pattern:action-view-helper-boundary |
| Rendering bottleneck investigation | pattern:action-view-render-performance |
| Locale-specific template selection | pattern:action-view-localized-template |
| Deterministic rendering/security tests | pattern:action-view-testing |

## Rails Action Mailer

```text
Action Mailer / ApplicationMailer / mailer / email delivery /
deliver_later / deliver_now / mailer preview / SMTP / provider /
email security / email observability
  -> rails-action-mailer
  -> rails-active-job for asynchronous delivery, retries, queue, idempotency, and transaction semantics
  -> rails-api-integration for HTTP email providers and provider adapters
  -> rails-security / rails-security-engineering for recipient, tenant, token, secret, and privacy boundaries
  -> rails-observability for delivery telemetry and correlation
  -> rails-test-engineering for deterministic mailer and async tests
  -> rails-distributed-systems for ambiguous provider outcomes and durable delivery state
```

Action Mailer is an external side-effect boundary. Keep eligibility, authorization, and durable business state outside templates.

### Action Mailer pattern selection

| Problem shape | Pattern |
|---|---|
| Define message contract | pattern:mailer-contract |
| Choose synchronous/asynchronous semantics | pattern:mailer-delivery-semantics |
| Isolate SMTP/API provider behavior | pattern:mailer-provider-boundary |
| Review email privacy/authorization | pattern:mailer-security-boundary |
| Test mail contracts and delivery behavior | pattern:mailer-testing |
| Instrument delivery lifecycle | pattern:mailer-observability |
## Rails Active Storage

```text
Active Storage / ActiveStorage / has_one_attached / has_many_attached /
file upload / direct upload / storage service / blob / attachment /
file serving / signed blob URL / variant / preview / analysis / purge /
storage mirror / storage migration
  -> rails-active-storage
  -> rails-security / rails-security-engineering for upload authorization, tenant isolation, file access, and untrusted content
  -> rails-active-job for analysis, variants, purge jobs, retries, and worker lifecycle
  -> rails-api-integration when provider-specific HTTP/storage adapters exist
  -> rails-performance / ruby-performance for download and transformation capacity
  -> rails-caching for CDN/proxy/cache isolation decisions
  -> rails-observability for storage/processing telemetry
  -> rails-production-runtime for worker/process capacity
  -> rails-test-engineering for deterministic attachment and access tests
```

Active Storage is an external-data boundary. The domain resource owns authorization; the blob is not itself the authorization boundary.

### Active Storage pattern selection

| Problem shape | Pattern |
|---|---|
| Attachment ownership/lifecycle | pattern:active-storage-boundary |
| Upload security and tenant isolation | pattern:active-storage-upload-security |
| Browser direct upload lifecycle | pattern:active-storage-direct-upload |
| File serving/private access/CDN | pattern:active-storage-serving |
| Analysis/variants/previews | pattern:active-storage-processing |
| Deletion/purge/orphan cleanup | pattern:active-storage-purge |
| Deterministic Active Storage tests | pattern:active-storage-testing |
## Rails Action Cable

```text
Action Cable / ActionCable / WebSocket / realtime /
ApplicationCable::Connection / ApplicationCable::Channel /
subscription / stream_from / stream_for / broadcast_to /
Redis pubsub / reconnect / resubscribe / realtime capacity
  -> rails-action-cable
  -> rails-security / rails-security-engineering for connection auth, channel authorization, origins, tenant isolation, and sensitive payloads
  -> rails-active-job for asynchronous producers and background lifecycle
  -> rails-event-driven-messaging / rails-distributed-systems when realtime messages depend on durable events, outbox, replay, or cross-process delivery
  -> rails-reliability-engineering for failure/degradation and overload controls
  -> rails-performance / ruby-performance / ruby-concurrency for fan-out, serialization, memory, and connection capacity
  -> rails-production-runtime / rails-release-engineering for process lifecycle, deploy/reconnect behavior, and topology
  -> rails-observability for connection/broadcast telemetry
  -> rails-test-engineering for deterministic connection/channel/broadcast tests
```

Action Cable is an online realtime boundary, not a durable message queue. Authorization belongs at both the connection and channel/resource boundaries.

### Action Cable pattern selection

| Problem shape | Pattern |
|---|---|
| WebSocket identity/authentication | pattern:action-cable-connection-auth |
| Per-resource/channel authorization | pattern:action-cable-channel-authorization |
| Stream naming and isolation | pattern:action-cable-stream-contract |
| Payload/schema compatibility | pattern:action-cable-broadcast-contract |
| Missed updates/reconnect reconciliation | pattern:action-cable-reconciliation |
| Connection/fan-out capacity | pattern:action-cable-capacity |
| Redis/cable outage behavior | pattern:action-cable-failure-boundary |
| Deterministic realtime tests | pattern:action-cable-testing |

## External stream ingestion

```text
external WebSocket / broker feed / market data feed / provider SDK
callbacks / tick data / stream ingestion / feed health / stale feed /
feed reconnection / resubscription / feed backpressure / event gap /
event time versus processing time
  -> rails-external-stream-ingestion
  -> ruby-concurrency for thread-safe state, bounded queues, and callback threading
  -> rails-reliability-engineering for degradation budgets, circuit breaking, and unavailable-dependency semantics
  -> rails-caching for freshness-sensitive cache entries and staleness rules
  -> rails-api-integration for the same provider's request/response and historical/backfill endpoints
  -> rails-observability for feed state, rate, lag, and drop telemetry
  -> rails-production-runtime for supervised long-running daemon topology
  -> rails-test-engineering for deterministic fake-client disconnect/reconnect tests
  -> rails-action-cable only when Rails also re-broadcasts the ingested data to browsers
```

External stream ingestion owns the consuming side of an inbound provider stream; Action Cable owns Rails' own serving side. A channel that forwards ingested ticks to browsers composes both skills, but does not make feed reconnection, resubscription, or staleness an Action Cable concern.

### External stream ingestion pattern selection

| Problem shape | Pattern |
|---|---|
| Provider client boundary and injection | pattern:external-api-client |
| Inbound work hand-off shape | pattern:message-handler-boundary |
| Capacity/backpressure budgeting | pattern:broker-capacity |
| Feed state and gap telemetry | pattern:message-observability |

## Domain state machines

```text
state machine / state transitions / transition table / terminal state /
order state / payment state / approval workflow / import pipeline /
AASM / transition guard / state audit / concurrent transitions /
double transition / out-of-order events / state migration
  -> rails-state-machine-engineering
  -> rails-active-record for persistence lifecycle, transactions, and callbacks
  -> rails-database-engineering for locking, unique constraints, and constraint enforcement
  -> rails-distributed-systems when state spans services and needs saga/compensation
  -> rails-event-driven-messaging when transitions publish or consume durable events
  -> rails-external-stream-ingestion when state changes are driven by an external feed
  -> rails-api-integration for remote side-effect boundaries and idempotent execution keys
  -> rails-observability for transition telemetry and divergence alerting
  -> rails-test-engineering for the transition/race/recovery test matrix
```

A state machine is durable application state with legal-transition semantics; an AASM declaration is one implementation choice, not the contract. Cross-service orchestration stays with distributed-systems sagas; this skill owns the machine guarding one record's lifecycle.

### State machine pattern selection

| Problem shape | Pattern |
|---|---|
| Guarded transition entry point | pattern:state-transition-guard |
| Duplicate event suppression | pattern:inbox-deduplication |
| Transactional event publication | pattern:outbox-publication |
| Remote-effect intent and recovery | pattern:dead-letter-replay |
| Full transition/race/recovery test plan | pattern:state-machine-testing |

## Trading execution safety

```text
order execution / place order / submit order / broker order / order gateway /
paper trading / live trading / client order ID / ClOrdID / duplicate order /
double execution / partial fill / execution report / order acknowledgement /
cancel order / amend order / exit order / flatten position /
broker reconciliation / position reconciliation / risk gate / fail-closed
  -> trading-execution-safety
  -> rails-state-machine-engineering for the order intent lifecycle machine
  -> rails-api-integration for broker REST contracts and idempotent requests
  -> ruby-financial-data-integrity for money/quantity representation and ledger postings
  -> trading-market-data-and-backtesting for data integrity feeding decisions
  -> rails-external-stream-ingestion for consuming broker event streams
  -> rails-reliability-engineering for circuit breakers and degradation budgets
  -> rails-observability for execution telemetry and divergence alerts
```

Execution safety owns the boundary where a defect has direct financial consequences: durable intent before side effects, deterministic client order IDs, one submission per identity, submission versus acknowledgement versus fill as separate facts, reconciliation instead of resubmission under uncertain outcomes, paper/live separation, and fail-closed risk gates. Strategy quality and market-data integrity are not execution concerns.

### Execution safety pattern selection

| Problem shape | Pattern |
|---|---|
| Guarded order-intent transitions | pattern:state-transition-guard |
| Fill/event envelope contract | pattern:event-envelope |
| Duplicate execution-report suppression | pattern:inbox-deduplication |
| Loss/error-rate circuit breaking | pattern:circuit-breaker |

## Financial data integrity

```text
BigDecimal / decimal precision / decimal scale / minor units / rounding mode /
fee calculation / PnL / realized PnL / average price / double-entry /
journal entry / journal posting / ledger invariant / account balance /
posting idempotency / idempotency key / ledger reconciliation / money parsing /
lot size / tick size / allocation split / sign conventions
  -> ruby-financial-data-integrity
  -> rails-database-engineering for constraints, transactions, and isolation
  -> trading-execution-safety when money facts originate at an execution venue
  -> rails-state-machine-engineering when postings follow durable state transitions
  -> rails-api-integration for external financial API contracts
  -> rails-active-record for persistence boundaries
  -> rails-observability for invariant-violation alerting
```

Financial data integrity owns numeric and accounting correctness: exact representation at every boundary, named rounding decisions, balances moved only through balancing journal entries, posting idempotency on the event identity, continuous invariant checks, and scheduled external reconciliation.

### Financial integrity pattern selection

| Problem shape | Pattern |
|---|---|
| Idempotent event-driven requests | pattern:idempotent-request |
| Guarded posting transitions | pattern:state-transition-guard |
| Financial event envelope contract | pattern:event-envelope |
| Invariant and drift telemetry | pattern:message-observability |

## Market data and backtesting

```text
OHLCV / candle data / candle gaps / timeframe alignment / instrument master /
session calendar / market timezone / historical data / data quality /
backtest / backtesting / trading simulation / deterministic replay /
look-ahead bias / data leakage / out-of-sample / walk-forward / holdout /
slippage modeling / technical indicator / survivorship bias
  -> trading-market-data-and-backtesting
  -> trading-execution-safety for the live execution boundary
  -> ruby-financial-data-integrity for PnL and fee arithmetic
  -> rails-external-stream-ingestion for live market feed consumption
  -> rails-database-engineering for historical storage and queries
  -> ruby-tdd-refactoring for indicator and regression tests
  -> rails-observability for data-quality telemetry
```

Market data and backtesting integrity owns the measurement infrastructure: data contracts, gap and session discipline, timezone correctness, as-of access that cannot see the future, conservative fill models with costs, deterministic replay, and out-of-sample evaluation. It deliberately does not provide strategy advice or live execution guidance.

### Market data pattern selection

| Problem shape | Pattern |
|---|---|
| Candle/event envelope contract | pattern:event-envelope |
| Indicator/signal hand-off shape | pattern:message-handler-boundary |
| Reproducibility regression harness | pattern:regression-test |

## Ruby LLM integration

```text
LLM integration / large language model / RubyLLM / Ollama / chat completion /
AI feature / provider adapter / structured output / JSON schema output /
function calling / tool calls / agent loop / prompt injection /
token budget / cost budget / model output validation / AI degradation /
local model / model version pinning
  -> ruby-llm-integration
  -> ruby-dependency-injection for the adapter boundary and testability
  -> rails-api-integration for HTTP contracts, retries, and rate limits
  -> rails-security for trust boundaries and secret handling
  -> rails-observability for latency, token, and cost telemetry
  -> trading-execution-safety when model output could touch execution paths
  -> rails-active-job for backgrounded and queued generation
  -> ruby-tdd-refactoring for adapter contract tests
```

LLM integration owns the application side of model calls: one bounded adapter, timeouts and retries, token/cost budgets, schema-validated output, prompt-injection boundaries, tool-call authorization at a deterministic policy, observability, and graceful degradation. The model proposes; the application disposes — model output never substitutes for a deterministic guard.

### LLM integration pattern selection

| Problem shape | Pattern |
|---|---|
| Provider client boundary and injection | pattern:external-api-client |
| Output/tool-call consumption shape | pattern:message-handler-boundary |
| Provider outage behavior | pattern:circuit-breaker |

## Rails I18n

```text
I18n / internationalization / localization / locale / translations /
I18n.t / I18n.l / available_locales / default_locale / pluralization /
interpolation / localized routes / locale negotiation / missing translation
  -> rails-i18n
  -> rails-routing / rails-action-view / rails-validations for URL, rendering, and validation presentation
  -> rails-api-integration for localized wire/error contracts
  -> rails-action-mailer for localized subjects/content
  -> rails-active-job for background locale propagation
  -> rails-caching for locale-sensitive cache identity
  -> rails-security for locale input, translated HTML, interpolation, and translation administration
  -> rails-test-engineering for deterministic locale isolation and translation tests
  -> ruby-concurrency when locale crosses custom execution-context boundaries
```

I18n is a cross-layer presentation contract. Locale is presentation context, not authorization.

### I18n pattern selection

| Problem shape | Pattern |
|---|---|
| Resolve locale from multiple sources | pattern:i18n-locale-resolution |
| Stable translation keys/interpolation | pattern:i18n-translation-key-contract |
| Pluralization/date/number formatting | pattern:i18n-pluralization-formatting |
| Locale-aware URLs/routes | pattern:i18n-localized-routing |
| Background/asynchronous locale context | pattern:i18n-context-propagation |
| Locale-sensitive cache identity | pattern:i18n-cache-identity |
| Localization security/privacy | pattern:i18n-security-boundary |
| Deterministic localization tests | pattern:i18n-testing |
## Rails Action Mailbox

~~~
Action Mailbox / ActionMailbox / inbound email / InboundEmail /
ApplicationMailbox / mailbox routing / email ingress / provider webhook /
relay ingress / bounce_with / receive email / inbound email replay
  -> rails-action-mailbox
  -> rails-api-integration for provider ingress/webhook contracts and adapter boundaries
  -> rails-security / rails-security-engineering for ingress trust, sender identity, authorization, tenant isolation, and untrusted email content
  -> rails-active-job for asynchronous mailbox processing, retries, queues, idempotency, and transaction-aware follow-up work
  -> rails-active-storage for raw email source and attachment lifecycle
  -> rails-action-mailer for outbound replies and bounce notices
  -> rails-database-engineering for durable idempotency, transaction ownership, constraints, and retention state
  -> rails-event-driven-messaging / rails-distributed-systems for outbox, inbox, replay, or cross-service workflows
  -> rails-observability for correlation, lifecycle telemetry, error reporting, and sensitive-data filtering
  -> rails-reliability-engineering / rails-incident-engineering for backlog, poison-message containment, recovery, and operator replay
  -> rails-test-engineering for deterministic mailbox/ingress tests
~~~

Action Mailbox is an inbound trust and side-effect boundary. Keep ingress authentication, sender identity, recipient routing, tenant authorization, and business idempotency as separate decisions.

### Action Mailbox pattern selection

| Problem shape | Pattern |
|---|---|
| External provider/MTA ingress | pattern:action-mailbox-ingress-boundary |
| Recipient routing and precedence | pattern:action-mailbox-routing-contract |
| Sender/provider trust and tenant security | pattern:action-mailbox-authenticity-security |
| Duplicate delivery/replay safety | pattern:action-mailbox-idempotency |
| Mailbox callbacks and processing lifecycle | pattern:action-mailbox-processing-lifecycle |
| Tenant/resource ownership | pattern:action-mailbox-tenant-association |
| Poison message/quarantine/recovery | pattern:action-mailbox-failure-quarantine |
| Deterministic mailbox tests | pattern:action-mailbox-testing |

## Rails Action Text

```text
Action Text / ActionText / has_rich_text / RichText / Trix /
rich_textarea / rich text / action-text-attachment / Signed Global ID /
attachable / rich text rendering / rich text API / Action Text N+1
  -> rails-action-text
  -> rails-action-view / rails-active-record / rails-validations for rendering, ownership, persistence, and input contracts
  -> rails-active-storage for embedded file upload/storage/access lifecycle
  -> rails-security / rails-security-engineering for sanitization, attachable authorization, tenant isolation, and XSS
  -> rails-i18n for locale-aware rich content and surrounding presentation
  -> rails-caching for rendered-content identity and private-content isolation
  -> rails-performance / ruby-performance for RichText preloading and rendering capacity
  -> rails-api-integration for stable rich-text API representations
  -> rails-active-job for asynchronous processing/indexing/cleanup
  -> rails-test-engineering for deterministic rich-text, attachment, and security tests
```

Action Text is a persisted rich-content boundary. Sanitization does not replace authorization of embedded resources or attachables.

### Action Text pattern selection

| Problem shape | Pattern |
|---|---|
| Define rich-text ownership/content contract | pattern:action-text-content-contract |
| Sanitization/XSS/link safety | pattern:action-text-sanitization-security |
| Embedded resource/file authorization | pattern:action-text-attachment-authorization |
| Safe HTML/plain-text rendering | pattern:action-text-rendering |
| Stable API representation | pattern:action-text-api-boundary |
| RichText/embed N+1 and performance | pattern:action-text-preload-performance |
| RichText/attachment lifecycle | pattern:action-text-lifecycle |
| Signed Global ID attachables | pattern:action-text-attachable-contract |
| Deterministic Action Text tests | pattern:action-text-testing |

### Validation engineering

validation rule / context / error / custom validator / bypass path
  -> rails-validations
  -> rails-active-record or rails-active-model
  -> rails-database-engineering when invariants must survive concurrency
  -> rails-associations for owned associated validation
  -> rails-action-controller / rails-action-view / rails-api-integration for boundary contracts
  -> rails-i18n for translated errors
  -> rails-security for tenant and disclosure boundaries
  -> rails-test-engineering for deterministic contract tests

### Validation pattern selection

| Problem shape | Pattern |
|---|---|
| Invariant ownership across model/database boundaries | pattern:validation-boundary |
| Named validation operation/context | pattern:validation-context-contract |
| Conditional validation predicate | pattern:validation-condition-contract |
| Concurrent/scoped uniqueness | pattern:validation-uniqueness-database-contract |
| Bounded associated validation | pattern:validation-associated-graph |
| Reusable validation rule | pattern:validation-custom-validator |
| Fail-fast invalid state | pattern:validation-strict-failure |
| Stable validation error representation | pattern:validation-error-contract |
| Validation lifecycle callback | pattern:validation-callback-boundary |
| Direct/bulk write bypass review | pattern:validation-bypass-audit |
| Deterministic validation tests | pattern:validation-testing |


## Rails Authentication engineering

When a task changes identity, sessions, credentials, recovery, or protected request entry:
- identify the repository's existing authentication mechanism before coding;
- keep authentication and authorization separate;
- map credential storage, hashing, filtering, session/token issuance, expiry, and revocation;
- treat successful login as a session-state transition and verify fixation resistance;
- define logout, current-session revoke, revoke-all, and credential-change semantics;
- treat password reset as an expiring, one-time authentication protocol with enumeration-safe responses;
- classify browser session versus API/token authentication before changing CSRF or credential handling;
- never serialize passwords, session cookies, bearer tokens, or reset tokens into jobs/events;
- propagate stable actor attribution, not live credentials, across asynchronous/realtime boundaries;
- define fresh-authentication requirements for security-sensitive changes;
- test success, failure, expiry, revocation, fixation, recovery replay, and abuse controls deterministically;
- do not claim security from framework defaults alone; verify the actual repository path.


## Rails Rack/Middleware engineering

When a task changes Rack middleware, request/response wrapping, stack ordering, short-circuiting, trusted proxies, middleware security, request correlation, or middleware concurrency:
  -> rails-rack-middleware-engineering
  -> rails-observability for request/correlation/telemetry ownership
  -> rails-security-engineering / rails-security for trust boundaries and transport controls
  -> rails-reliability-engineering for rate-limit/dependency failure and overload semantics
  -> rails-production-runtime for server/process/proxy topology
  -> rails-performance / ruby-performance for hot-path capacity evidence
  -> ruby-concurrency for shared middleware state
  -> rails-action-controller / rails-authorization for application/resource ownership
  -> rails-test-engineering for Rack boundary and stack regression tests

### Rack/Middleware pattern selection

| Problem shape | Pattern |
|---|---|
| Rack request/response tuple and env contract | pattern:rack-request-response-contract |
| Middleware placement/order | pattern:middleware-stack-ordering |
| New custom middleware | pattern:custom-rack-middleware-contract |
| Infrastructure-owned early response | pattern:middleware-short-circuit-contract |
| Middleware exception handling | pattern:middleware-exception-propagation |
| Shared middleware state | pattern:middleware-thread-safety |
| Request ID/correlation | pattern:request-id-correlation-boundary |
| Transport/security middleware | pattern:middleware-security-boundary |
| Request-level rate limiting | pattern:middleware-rate-limit-boundary |
| Forwarded/proxy headers | pattern:trusted-proxy-header-contract |
| Middleware telemetry | pattern:middleware-observability-boundary |
| Middleware tests | pattern:middleware-testing |


## Rails Initialization and Configuration engineering

When a task changes Rails boot, configuration, initializers, environment settings, lifecycle hooks, reload behavior, application config, or boot-time dependencies:
  -> rails-initialization-configuration-engineering
  -> zeitwerk for autoloading/reloading boundaries
  -> rails-production-runtime for boot/process/readiness behavior
  -> rails-security-engineering for credentials and configuration trust boundaries
  -> rails-observability for boot diagnostics and error context
  -> rails-reliability-engineering for external dependency/failure semantics
  -> rails-test-engineering for configuration and boot contracts

### Initialization/configuration pattern selection

| Problem shape | Pattern |
|---|---|
| Configuration ownership | pattern:configuration-ownership-contract |
| Multiple configuration sources | pattern:configuration-precedence-contract |
| Initializer dependency | pattern:initializer-dependency-contract |
| Lifecycle hook choice | pattern:lifecycle-hook-contract |
| Reload-sensitive registration | pattern:reload-safe-initializer |
| External dependency during boot | pattern:boot-external-dependency-boundary |
| Environment-specific configuration | pattern:environment-configuration-contract |
| Required boot invariant | pattern:boot-failure-contract |
| Application-owned config.x | pattern:application-config-contract |
| Initializer/configuration testing | pattern:initializer-testing-contract |
| Startup performance | pattern:boot-performance-contract |


## Rails Engines and Railties engineering

When a task changes Rails::Engine, Rails::Railtie, mountable engines, engine namespace isolation, engine routes, engine configuration, engine initialization, generators/tasks, engine assets, host overrides, or engine compatibility:
  -> rails-engines-railties-engineering
  -> rails-initialization-configuration-engineering for boot/configuration/lifecycle
  -> rails-zeitwerk for engine autoloading and namespace contracts
  -> rails-routing / rails-authorization for exposed engine routes and security
  -> rails-asset-build-engineering for engine assets/build integration
  -> rails-generators / rails-database-engineering for generators/tasks/migrations
  -> ruby-runtime-compatibility for supported Ruby/Rails matrices
  -> rails-test-engineering for dummy-application and integration testing

### Engine/Railtie pattern selection

| Problem shape | Pattern |
|---|---|
| Engine ownership boundary | pattern:engine-boundary-contract |
| Namespace isolation | pattern:engine-namespace-isolation |
| Host mount and routing | pattern:engine-mount-routing-contract |
| Engine public configuration | pattern:engine-configuration-boundary |
| Railtie lifecycle setup | pattern:railtie-initialization-boundary |
| Engine autoloading | pattern:engine-autoloading-contract |
| Gem/dependency compatibility | pattern:engine-dependency-compatibility |
| Host customization | pattern:engine-host-override-contract |
| Generators/tasks/migrations | pattern:engine-generator-task-contract |
| Engine assets | pattern:engine-asset-integration-contract |
| Dummy application integration | pattern:engine-dummy-app-testing |
| Multiple-engine composition | pattern:engine-cross-engine-composition |


## Rails Encryption and Credentials engineering

When a task changes Rails credentials, master keys, secret_key_base, Active Record Encryption, encrypted attributes, key rotation, secret redaction, or encrypted-data migration:
  -> rails-encryption-credentials-engineering
  -> rails-security-engineering for threat modeling, key ownership, and secret exposure
  -> rails-production-runtime for deployment secret delivery and boot requirements
  -> rails-initialization-configuration-engineering for credential/config lifecycle
  -> rails-observability for redaction and telemetry boundaries
  -> rails-active-record / rails-database-engineering for encrypted attributes, schema, indexes, and migrations
  -> rails-reliability-engineering for recovery and rotation sequencing
  -> rails-test-engineering for credential/encryption failure-path tests

### Encryption/Credentials pattern selection

| Problem shape | Pattern |
|---|---|
| Secret storage boundary | pattern:credentials-store-contract |
| Environment-specific credential selection | pattern:credentials-environment-selection |
| Master-key delivery | pattern:master-key-boundary |
| Credential editing | pattern:credentials-editing-workflow |
| secret_key_base | pattern:secret-key-base-contract |
| Redaction | pattern:credentials-redaction-contract |
| Active Record Encryption | pattern:active-record-encryption-contract |
| Searchable encrypted value | pattern:deterministic-encryption-query-contract |
| Ciphertext storage sizing | pattern:encrypted-storage-capacity-contract |
| Existing-data encryption migration | pattern:encrypted-data-migration-contract |
| Encryption key rotation | pattern:encryption-key-rotation-contract |
| Testing | pattern:credentials-testing-contract |


## Rails Serialization and Global IDs engineering

When a task changes ActiveModel serialization, serializable_hash, as_json/to_json, API payloads, nested serialization, sensitive-field representation, GlobalID, SignedGlobalID, GlobalID locators, Active Job argument serialization, or custom job serializers:
  -> rails-serialization-globalid-engineering
  -> rails-active-model for ActiveModel serialization contracts
  -> rails-active-job for job argument lifecycle and deserialization
  -> rails-api-integration / rails-action-controller for transport contracts
  -> rails-performance for nested/query/payload behavior
  -> rails-security-engineering / rails-authorization for sensitive fields and post-resolution authorization
  -> rails-reliability-engineering for lookup failure and retry policy
  -> rails-initialization-configuration-engineering for serializer lifecycle

### Serialization/Global ID pattern selection

| Problem shape | Pattern |
|---|---|
| Representation ownership | pattern:serialization-boundary-contract |
| Serializable hash allowlist | pattern:serializable-hash-allowlist |
| JSON representation | pattern:json-representation-contract |
| Nested serialization | pattern:nested-serialization-boundary |
| Sensitive fields | pattern:sensitive-serialization-contract |
| Payload compatibility/versioning | pattern:serialization-versioning-contract |
| Model identity reference | pattern:globalid-identity-contract |
| Tamper-resistant identity | pattern:signed-globalid-integrity-contract |
| Global ID locator restrictions | pattern:globalid-locator-allowlist |
| Locator failure semantics | pattern:globalid-resolution-failure-contract |
| Active Job arguments | pattern:activejob-argument-serialization-contract |
| Custom Active Job serializer | pattern:custom-activejob-serializer-contract |


## Rails Operational Tasks and Maintenance engineering

When a task changes custom Rake tasks, bin/rails runner workflows, maintenance commands, backfills, cleanup, reconciliation, data repair, dry-run tooling, operational locking, or production runbooks:
  -> rails-operational-tasks-maintenance
  -> rails-database-engineering for batching, constraints, locks, and migrations
  -> rails-active-job for scheduled/recurring operational work
  -> rails-production-runtime for production execution and environment gates
  -> rails-reliability-engineering for partial failure, recovery, and concurrency
  -> rails-observability for progress and result reporting
  -> rails-incident-engineering for incident/recovery runbooks
  -> rails-release-engineering for release sequencing and production gates
  -> rails-authorization / rails-security-engineering for sensitive administrative operations

### Operational task pattern selection

| Problem shape | Pattern |
|---|---|
| Task ownership | pattern:operational-task-boundary |
| Task naming/namespace | pattern:task-namespace-contract |
| Environment safety | pattern:environment-gate-contract |
| Preview/no-write mode | pattern:operational-dry-run-contract |
| Rerun safety | pattern:idempotent-maintenance-contract |
| Large-data processing | pattern:batch-checkpoint-contract |
| Exclusive execution | pattern:maintenance-lock-contract |
| Bulk-write invariants | pattern:mutation-invariant-contract |
| Partial failures | pattern:partial-failure-contract |
| Progress/result reporting | pattern:operational-observability-contract |
| Scheduler overlap | pattern:scheduled-maintenance-overlap-contract |
| Data repair verification | pattern:data-repair-verification-contract |
| Production runbook | pattern:production-runbook-command-contract |


## Rails Cross-Boundary Authorization and Security Composition

When authorization/security changes cross controllers, services, jobs, APIs, Action Cable, engines, operational commands, events, capabilities, tenant scopes, or authorization caches:
  -> rails-cross-boundary-authorization-security
  -> rails-authorization for the authoritative policy/ability/permission mechanism
  -> rails-authentication for actor/session establishment
  -> rails-security-engineering for threat modeling and trust boundaries
  -> rails-active-record for authorized resource lookup
  -> rails-active-job for delayed execution and re-authorization
  -> rails-action-cable for realtime access boundaries
  -> rails-engines-railties-engineering for engine route and namespace composition
  -> rails-operational-tasks-maintenance for privileged task execution
  -> rails-event-driven-messaging for asynchronous consumer boundaries
  -> rails-caching for authorization-result cache identity/invalidation
  -> rails-observability for audit/correlation
  -> rails-test-engineering for cross-boundary regression tests

### Cross-boundary authorization pattern selection

| Problem shape | Pattern |
|---|---|
| Explicit actor/tenant/context | pattern:authorization-context-contract |
| One authoritative decision | pattern:authorization-decision-boundary |
| Authorized resource lookup | pattern:authorized-resource-resolution |
| Controller/service parity | pattern:controller-service-authorization-composition |
| Background re-authorization | pattern:background-reauthorization-composition |
| API composition | pattern:api-authorization-composition |
| Realtime composition | pattern:realtime-authorization-composition |
| Engine composition | pattern:engine-authorization-composition |
| Operational commands | pattern:operational-authorization-composition |
| Event consumers | pattern:event-consumer-authorization-contract |
| Capability propagation | pattern:capability-propagation-contract |
| Denial semantics | pattern:authorization-denial-contract |
| Authorization cache | pattern:authorization-cache-composition |
| Authorization audit | pattern:authorization-audit-composition |


## Rails Staff and Principal Architecture

When a task materially changes dependency direction, domain ownership, modularity, data ownership, cross-team boundaries, process/service decomposition, architecture migration, or system-wide tradeoffs:
  -> rails-staff-principal-architecture
  -> rails-architecture for ordinary cross-layer Rails structure
  -> rails-data-modeling for domain ownership and invariants
  -> rails-cross-boundary-authorization-security for security composition
  -> rails-engines-railties-engineering for Engine/plugin boundaries
  -> rails-distributed-systems for process and consistency boundaries
  -> rails-release-engineering for staged architectural migrations
  -> rails-reliability-engineering for failure/recovery tradeoffs
  -> rails-security-engineering for trust-boundary analysis
  -> rails-database-engineering for data ownership/schema transitions
  -> rails-observability for architecture-level evidence
  -> rails-test-engineering for executable architecture checks

### Staff/Principal architecture pattern selection

| Problem shape | Pattern |
|---|---|
| State the actual architecture problem | pattern:architecture-problem-statement |
| Dependency direction | pattern:dependency-direction-contract |
| Bounded context | pattern:bounded-context-contract |
| Modular monolith | pattern:modular-monolith-boundary |
| Data ownership | pattern:data-ownership-contract |
| Shared kernel | pattern:shared-kernel-contract |
| Application service | pattern:application-service-boundary |
| Cross-cutting concern ownership | pattern:cross-cutting-ownership-contract |
| Change coupling | pattern:change-coupling-contract |
| Process/service extraction readiness | pattern:distributed-boundary-readiness |
| Incremental architecture migration | pattern:architectural-migration-contract |
| ADR | pattern:architecture-decision-record-contract |
| Executable architecture rule | pattern:architecture-fitness-check |
| System tradeoffs | pattern:architecture-tradeoff-contract |
| Operational/team ownership | pattern:architecture-ownership-contract |


## React and TypeScript routing

Standalone React and TypeScript work belongs to the separate `react-agent-skills` pack. The in-pack skills below are deprecated: select one only to maintain existing work during the deprecation window, and never as a secondary skill for new work. Each will be removed in a later release and recorded under `relocated_skills` in `skill-manifest.yml`.

| Deprecated in-pack skill | Route new work to |
|---|---|
| typescript-core-engineering | react-agent-skills / typescript-core-engineering |
| typescript-type-design | react-agent-skills / typescript-type-design |
| typescript-runtime-contracts | react-agent-skills / typescript-runtime-contracts |
| react-component-engineering | react-agent-skills / react-component-engineering |
| react-state-effects | react-agent-skills / react-hooks-effects + react-state-management |
| react-data-fetching | react-agent-skills / react-data-fetching |
| react-testing-engineering | react-agent-skills / react-testing-engineering + frontend-e2e |
| react-accessibility-performance | react-agent-skills / react-accessibility + react-performance |
| react-architecture | react-agent-skills / react-architecture |

## Rails and React cross-stack routing

This pack owns the Rails side of the Rails ↔ React boundary, through `rails-react-integration`.
- Route the fit between server and client to `rails-react-integration`.
- Keep the server contract with its owning Rails skill. A change that only alters the Rails wire contract is primary `rails-api-integration`, with `rails-react-integration` secondary so the client parser and types move with it.
- Component, state, and test work inside the client belongs to the frontend-side skill in `react-agent-skills`. It is a cross-pack composition, never a secondary skill from this pack.

| Task | Primary | Secondary (this pack) | Frontend side (react-agent-skills) |
|---|---|---|---|
| React code calling a Rails endpoint (fetch, response types, error handling) | rails-react-integration | rails-api-integration | typescript-api-contracts, typescript-runtime-contracts, react-data-fetching |
| React form showing Rails 422 validation errors | rails-react-integration | rails-validations | react-forms-validation, react-testing-engineering |
| React fetch fails with InvalidAuthenticityToken or loses the session | rails-react-integration | rails-authentication, rails-security | react-rails-integration |
| Choosing Inertia, a JSON API with a separate client, or React islands | rails-react-integration | rails-api-integration, rails-hotwire | react-architecture, frontend-rendering-strategies |
| Paginating, filtering, or sorting a Rails collection in React | rails-react-integration | rails-active-record | react-data-fetching, react-routing |
| Action Cable broadcasts updating React state | rails-react-integration | rails-action-cable | frontend-realtime, react-data-fetching |
| Active Storage direct upload from a React form | rails-react-integration | rails-active-storage | react-forms-validation, frontend-networking |
| Generated TypeScript client from a Rails OpenAPI document | rails-react-integration | rails-api-integration | openapi-tooling, typescript-runtime-contracts |
| Changing a Rails JSON contract that a React client consumes | rails-api-integration | rails-react-integration, rails-test-engineering | typescript-api-contracts |
| React-only change: component, hook, client state, styling, client test | — (not this pack) | — | owning react-agent-skills skill |

### Loading the frontend side

`react-agent-skills` is a separate install (`npx skills add shubhamtaywade82/react-agent-skills`; see README "Full-stack Rails + React"). Its skills are named in the right-hand column and are never copied into this pack.
- Installed: load this pack's primary and secondaries for the server and the seam, then the listed react-agent-skills skills for the client.
- Not installed: complete the server and seam work, then report the client-side follow-up and the react-agent-skills skill that owns it. Do not improvise frontend guidance from this pack.

## Rails and Node cross-stack routing

This pack owns the Rails side of the Rails ↔ Node backend boundary, through `rails-node-integration` (added in v3; see `docs/CROSS_PACK_SCHEMA.md`). The Node side is owned symmetrically by `node-agent-skills`'s `node-ruby-integration` skill.
- Route the integration mode (HTTP REST, JSON-RPC, shared Postgres, queue) to `rails-node-integration`. The seam is the contract: request/response shapes, credentials, error envelope, observability headers.
- Keep the server domain work with its owning Rails skill. A change that only alters the Rails wire contract is primary `rails-api-integration`, with `rails-node-integration` secondary so the Node consumer's types move with it.
- Handler, validation, persistence, and observability work inside the Node service belongs to the `node-`-prefixed skills in `node-agent-skills`. It is a cross-pack composition, never a secondary skill from this pack.

| Task | Primary | Secondary (this pack) | Node side (node-agent-skills) |
|---|---|---|---|
| Node service calling a Rails REST endpoint (contract, types, error mapping) | rails-node-integration | rails-api-integration | node-ruby-integration, node-rest-api-design, node-runtime-validation |
| Rails calling a Node BFF / Node service (HTTP, JSON-RPC) | rails-node-integration | rails-action-controller, rails-authentication | node-ruby-integration, node-http-engineering |
| Cross-origin cookies + CSRF between Rails API and Node BFF | rails-node-integration | rails-authentication, rails-security | node-ruby-integration, node-authentication |
| Rails 422 errors mapped into a Node problem+json envelope | rails-node-integration | rails-validations | node-ruby-integration, node-rest-api-design |
| Choosing integration mode: HTTP vs shared Postgres vs queue | rails-node-integration | rails-active-record, rails-active-job | node-ruby-integration, node-postgresql-persistence, node-queue-engineering |
| Shared Postgres: Rails writes, Node reads (or vice versa) | rails-active-record | rails-node-integration | node-postgresql-persistence, node-ruby-integration |
| Sidekiq job replaced by Node BullMQ worker (or vice versa) | rails-active-job | rails-node-integration | node-queue-engineering, node-ruby-integration |
| Correlation ID / trace propagation across Rails ↔ Node | rails-node-integration | rails-observability | node-observability, node-ruby-integration |
| OpenAPI / JSON Schema generated from Rails, consumed by Node | rails-api-integration | rails-node-integration | node-rest-api-design, node-runtime-validation |
| Node-only change: handler, validation, persistence, Node test | — (not this pack) | — | owning node-agent-skills skill |

### Loading the Node side

`node-agent-skills` is a separate install (`npx skills add shubhamtaywade82/node-agent-skills`; see README "Full-stack Rails + Node"). Its skills are named in the right-hand column (all `node-`-prefixed) and are never copied into this pack. The companion pack declares its symmetric seam at `node-agent-skills/skills/node-ruby-integration`.
- Installed: load this pack's primary and secondaries for the Rails side and the seam, then the listed node-agent-skills skills for the Node side.
- Not installed: complete the Rails side and the seam work, then report the Node-side follow-up and the node-agent-skills skill that owns it (`node-ruby-integration` for the seam; `node-rest-api-design` / `node-postgresql-persistence` / etc. for the domain). Do not improvise Node guidance from this pack.

### Cross-pack collision status

`agentic-rails-pack` and `node-agent-skills` share **zero** skill name collisions today, because the Node pack prefixes every skill with `node-`. The collision registry in `skill-manifest.yml`'s `cross_pack.name_collisions` is `[]` for the Node companion (vs. 8 entries for the React companion). Do not introduce a `node-`-prefixed skill name into this pack or a Rails-prefixed skill name into `node-agent-skills` — this collision-free property is load-bearing.

## Stack minimality composition

Use stack-minimality with the skill that owns the actual contract:

stack-minimality
  + relevant Ruby/Rails/React/TypeScript/PostgreSQL skill
  + ruby-clean-code
  + ruby-tdd-refactoring for behavior changes

Preference ladder:

YAGNI
  -> existing repository boundary
  -> framework or platform primitive
  -> Ruby or TypeScript language primitive
  -> existing dependency
  -> direct implementation
  -> new abstraction/dependency only when earned

Minimality is never a reason to remove security, accessibility, validation at trust boundaries, database integrity, required observability, or verification.

## Foundational boundary rules

- `ruby-toolchain` owns machine/runtime setup and executable provenance; `ruby-runtime-compatibility` owns compatibility decisions once the runtime evidence exists.
- `rails-application-bootstrap` owns `rails new` and initial application shape; `rails-generators` owns `bin/rails generate` and scaffolding inside an existing application.
- `ruby-gem-development` owns reusable gem authoring and packaging; `ruby-gems-io-services` owns application dependency and external-boundary decisions.
