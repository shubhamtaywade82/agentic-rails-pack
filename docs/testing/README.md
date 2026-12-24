# Testing Documentation for `agentic-rails-pack`

**Current documentation release: 2.47.0** · Last reviewed: 2026-12-24

This directory contains the maintained, consolidated testing references for Ruby and Rails. The handbooks are deliberately framework-specific: use the RSpec guide for RSpec syntax and the Minitest guide for Minitest syntax. Do not introduce a second test framework into a repository merely because both references are available.

| Document | Purpose |
|---|---|
| [RSPEC.md](RSPEC.md) | RSpec Core, Expectations, Mocks, RSpec Rails, Rails integration types, reusable Ruby gems, engines, and the testing integrations covered in the index below. |
| [MINITEST.md](MINITEST.md) | Minitest assertions, lifecycle, mocks/stubs, Rails test cases, reusable contract modules, gems, engines, and the corresponding Rails testing integrations. |

## Current release — 2.47.0

This release adds a curated, isolated-execution suite for representative RSpec and Minitest examples, plus a runner that reports each framework independently and propagates failures. It also records the v2.43 validator hardening for standalone execution, local Markdown link integrity, and duplicate heading anchors. The curated suite is deliberately small and dependency-light; it does not claim that Rails- or adapter-dependent snippets have been executed.

## v2.31 review outcome (historical snapshot)

- RSpec handbook: 62 contiguous top-level sections; Minitest handbook: 63 contiguous top-level sections.
- All numbered third-level headings match their parent sections; 28 stale Minitest labels were corrected.
- 138 RSpec and 137 Minitest Ruby code blocks passed `ruby -c`.
- All fenced Bash, shell, and YAML examples passed their respective syntax/parse checks.
- No identical Ruby code blocks or duplicate long-form prose paragraphs were detected within either handbook.
- A framework-boundary scan found no Minitest assertion/test-case examples embedded in RSpec Ruby blocks and no `RSpec.describe` examples embedded in Minitest Ruby blocks.
- These are static documentation checks. The examples were not executed against a consuming Rails application, database, browser, or external adapter.

## v2.32.0 validation

- RSpec and Minitest Ruby fenced examples were syntax-checked independently with the Ruby interpreter.
- Bash, shell, and YAML fenced examples were rechecked for syntax/parse validity.
- Markdown fences, numbered headings, parent/subsection numbering, README anchors, and version metadata were checked.
- The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes archive integrity verification.
- These checks do not execute the examples in a Rails application or verify a production Rake task, executable, adapter, or external command.

## v2.33.0 validation

- RSpec and Minitest Ruby examples were syntax-checked independently with `ruby -c`.
- Existing Bash, shell, and YAML code fences were rechecked for syntax/parse validity.
- Numbered sections, subsection-parent alignment, Markdown fences, README local anchors, and current-version metadata were checked.
- The v2.33.0 archive contains exactly the three maintained Markdown files and passes ZIP integrity verification.
- The checks are static documentation validation; no application boot or reload test was executed against a consuming Rails repository.

## Coverage index

The handbook section numbers intentionally differ because the introductory RSpec and Minitest structures are not identical. Use the section titles in the linked documents as the final locator.

| Testing concern | RSpec sections | Minitest sections |
|---|---:|---:|
| Foundations, organization, expectations/assertions, doubles, Rails setup, data, determinism, TDD, commands | [1–14](RSPEC.md#1-purpose-and-boundaries) | [1–15](MINITEST.md#1-purpose-and-boundaries) |
| Services/collaborators, jobs/mailers, external HTTP, database transactions/concurrency, idempotency | [15–19](RSPEC.md#15-advanced-service-and-collaboration-testing) | [16–20](MINITEST.md#16-advanced-service-and-collaboration-testing) |
| Review quality, flaky-test diagnosis, test-suite performance, coverage, mutation/property/fuzz testing | [20–23](RSPEC.md#20-reviewing-test-quality) | [21–24](MINITEST.md#21-reviewing-test-quality) |
| Security and browser/API security | [24–25](RSPEC.md#24-security-focused-testing) | [25–26](MINITEST.md#25-security-focused-testing) |
| Rails feature integrations, CI/parallelism, reusable gems, engines, compatibility, consumer contracts | [26–31](RSPEC.md#26-advanced-rails-feature-and-integration-testing) | [27–32](MINITEST.md#27-advanced-rails-feature-and-integration-testing) |
| Active Record lifecycle, request/response, browser/system, API boundary contracts | [32–35](RSPEC.md#32-advanced-active-record-behavior-and-lifecycle-testing) | [33–36](MINITEST.md#33-advanced-active-record-behavior-and-lifecycle-testing) |
| Time and clocks, observability, quality signals, concurrency, distributed workflows, test data, lifecycle isolation | [36–42](RSPEC.md#36-time-time-zones-scheduling-and-cache-expiration-testing) | [37–43](MINITEST.md#37-time-time-zones-scheduling-and-cache-expiration-testing) |
| Rails security, authentication/identity, uploads and ingestion | [43–45](RSPEC.md#43-advanced-rails-security-and-authorization-testing) | [44–46](MINITEST.md#44-advanced-rails-security-and-authorization-testing) |
| API serialization, GraphQL, Action Cable, caching, Active Storage, Action Mailbox/Action Text, Action Mailer | [46–52](RSPEC.md#46-advanced-rails-api-and-serialization-edge-case-testing) | [47–53](MINITEST.md#47-advanced-rails-api-and-serialization-edge-case-testing) |
| I18n/localization, Active Record Encryption, credentials/secrets/key management | [53–55](RSPEC.md#53-advanced-rails-internationalization-i18n-and-localization-testing) | [54–56](MINITEST.md#54-advanced-rails-internationalization-i18n-and-localization-testing) |
| Migrations/schema evolution, multiple databases/sharding, authorization policies, performance, engine/plugin contracts | [56–60](RSPEC.md#56-advanced-database-migration-schema-evolution-and-production-safe-migration-testing) | [57–61](MINITEST.md#57-advanced-database-migration-schema-evolution-and-production-safe-migration-testing) |
| CLI, Rake tasks, Rails command entry points, subprocesses, and executable packaging | [61](RSPEC.md#61-advanced-cli-rake-task-and-rails-command-entry-testing) | [62](MINITEST.md#62-advanced-cli-rake-task-and-rails-command-entry-testing) |
| Rails boot, initialization, Zeitwerk autoloading, eager loading, and reload lifecycle | [62](RSPEC.md#62-advanced-rails-boot-initialization-zeitwerk-autoloading-and-reload-lifecycle-testing) | [63](MINITEST.md#63-advanced-rails-boot-initialization-zeitwerk-autoloading-and-reload-lifecycle-testing) |
| Ruby/Rails upgrade compatibility, CI pipeline reliability, mutation effectiveness, accessibility, and feature rollout | [63–67](RSPEC.md#63-advanced-ruby-and-rails-upgrade-compatibility-deprecation-and-support-matrix-testing) | [64–68](MINITEST.md#64-advanced-ruby-and-rails-upgrade-compatibility-deprecation-and-support-matrix-testing) |
| Documentation correctness, executable examples, and API-version audit | [68](RSPEC.md#68-documentation-correctness-executable-examples-and-api-version-audit) | [69](MINITEST.md#69-documentation-correctness-executable-examples-and-api-version-audit) |
| Test architecture and reusable testing-pattern design | [69](RSPEC.md#69-test-architecture-and-reusable-testing-pattern-design) | [70](MINITEST.md#70-test-architecture-and-reusable-testing-pattern-design) |
| Advanced test-data reliability and reference-dataset lifecycle | [70](RSPEC.md#70-advanced-test-data-reliability-reproducibility-and-reference-dataset-lifecycle) | [71](MINITEST.md#71-advanced-test-data-reliability-reproducibility-and-reference-dataset-lifecycle) |
| Final testing coverage assessment and release governance | [71](RSPEC.md#71-final-testing-coverage-assessment-release-gates-and-maintenance-governance) | [72](MINITEST.md#72-final-testing-coverage-assessment-release-gates-and-maintenance-governance) |
| Sources/provenance and change log | [72–73](RSPEC.md#72-sources-and-provenance) | [73–74](MINITEST.md#73-sources-and-provenance) |

## Coverage audit — 2.45.0

This audit separates **topic documentation** from **runtime evidence**. A topic is considered documented when its behavior, test boundary, failure paths, and review guidance are addressed in the relevant framework handbook. That does not mean every example has been executed against every Rails version, database, browser, queue, cache, or external adapter.

| Coverage domain | RSpec handbook | Minitest handbook | Evidence classification |
|---|---|---|---|
| Test structure, assertions/expectations, doubles, setup, isolation, TDD | Sections 1–14 | Sections 1–15 | Documented; curated pure-Ruby example baseline |
| Services, jobs, mailers, HTTP boundaries, persistence, transactions, idempotency | Sections 15–19 | Sections 16–20 | Documented; application/adapter execution is consumer-dependent |
| Review quality, flakiness, performance, coverage, mutation, property and fuzz testing | Sections 20–23 | Sections 21–24 | Documented; optional tooling must be verified in the consumer bundle |
| Authentication, authorization, privacy, browser/API security | Sections 24–25 and 43–44 | Sections 25–26 and 44–45 | Documented; security claims require host-application tests |
| Rails feature integrations: Cable, Storage, Mailbox, Mailer, GraphQL, caching, Turbo, webhooks | Sections 26 and 47–55 | Sections 27 and 48–56 | Documented; Rails and adapter versions are consumer-dependent |
| Database lifecycle, migrations, sharding, query/performance contracts | Sections 18, 32, 41–42, 56–59 | Sections 19, 33, 42–43, 57–60 | Documented; production database semantics require adapter verification |
| Gems, engines, public contracts, boot/reload, CLI and Rake | Sections 28–29, 31, 60–62 | Sections 29–30, 32, 61–63 | Documented; package and host-app execution is consumer-dependent |
| CI, parallelism, compatibility, accessibility, feature rollout | Sections 27, 30, 39, 63–67 | Sections 28, 31, 40, 64–68 | Documented; consuming-project pipeline evidence is required |
| Documentation quality, reusable test architecture, data reliability, release governance | Sections 68–71 | Sections 69–72 | Documented; reviewed as framework-specific guidance |

### Findings and explicit gaps

- **No major testing domain is absent from the top-level inventories.** Both handbooks cover unit and integration boundaries, Rails features, data/persistence, asynchronous and distributed behavior, security/privacy, operational behavior, suite quality, and release governance. The framework-specific section numbers intentionally diverge.
- **Executable-example breadth is narrow.** The curated suite exercises one deterministic pure-Ruby subject in each framework. It proves the basic runner and failure-propagation path; it does not runtime-verify the Rails, database, browser, queue, storage, mail, cache, concurrency, security, or distributed-system examples.
- **Consumer-version coverage remains open.** The pack lockfile identifies RSpec Core 3.13.2, but RSpec Rails compatibility is determined by the consuming Rails/RSpec Rails bundle. Minitest is not a direct dependency of this pack; its installed version must be read from the consumer's lockfile/runtime.
- **Optional test-tool coverage is conditional.** Mutant, PropCheck, VCR, WebMock, Capybara, FactoryBot, Appraisal, and adapter-specific integrations must be validated against the versions actually installed by a consuming application.
- **Cross-framework parity is conceptual, not syntactic.** The boundary map aligns the behavior being tested; it does not assert that RSpec matchers/hooks/shared examples and Minitest assertions/setup/teardown/parallelization are interchangeable.
- **Host-application verification is deferred by design.** A standalone handbook runner cannot prove application-specific factories, authentication helpers, database constraints, browser drivers, or production adapter semantics.

### Gap disposition

| Gap | Classification | Required evidence before claiming closure |
|---|---|---|
| Broader executable coverage beyond pure Ruby | Deferred | Add focused, isolated examples for additional framework behaviors and execute them in CI |
| Rails/RSpec Rails/Minitest compatibility matrix | Consumer-dependent | Run against named, supported dependency sets and record the exact versions |
| Database, queue, cache, storage, mail and browser adapter behavior | Consumer-dependent | Adapter-specific integration tests in a consuming Rails application |
| Optional property/mutation/HTTP/browser tooling | Consumer-dependent | Lockfile-backed installation and focused runtime checks |
| One-to-one RSpec/Minitest syntax mapping | Not a goal | Preserve separate framework-native guidance; compare observable contracts only |

The next quality-gate iteration should improve the evidence pipeline and make the distinction between documentation coverage, isolated execution, application execution, and adapter verification machine-checkable. It should not inflate the handbooks with duplicate pattern chapters merely to make the section counts match.

## Framework boundary map

These are common Rails test boundaries, not a claim that the frameworks expose identical APIs. Exact metadata, helpers, matchers, and assertions must be checked against the installed versions.

| Behavior boundary | RSpec Rails | Rails/Minitest |
|---|---|---|
| Model/unit | `type: :model` or a plain RSpec group | `ActiveSupport::TestCase` or `Minitest::Test` |
| Request/HTTP | `type: :request` | `ActionDispatch::IntegrationTest` |
| Browser journey | `type: :system` | `ApplicationSystemTestCase` / `ActionDispatch::SystemTestCase` |
| Active Job | `type: :job` and RSpec Rails job matchers | `ActiveJob::TestCase` and enqueue/perform assertions |
| Mailer | `type: :mailer` and mailer matchers | `ActionMailer::TestCase` and mail assertions |
| Action Cable channel | `type: :channel` | `ActionCable::Channel::TestCase` |
| Action Cable connection | `type: :channel` with the connection helpers supported by the installed RSpec Rails integration | `ActionCable::Connection::TestCase` |

Do not mechanically translate `expect(...).to` into `assert_*` by name alone. Preserve the behavior being specified, test lifecycle, matcher/assertion semantics, and framework-native helpers. RSpec hooks/metadata/shared examples and Minitest setup/teardown/test methods/parallelization are framework-specific.

## API and version compatibility policy

| Layer | Source of truth | Required check |
|---|---|---|
| Ruby language/runtime | `.ruby-version`, Gemfile, CI matrix | Run syntax and tests on supported Ruby versions; syntax accepted by one Ruby release may not be accepted by another. |
| RSpec Core/Expectations/Mocks | `Gemfile.lock` and matching RSpec documentation | Do not copy RSpec 2 syntax or assume current development docs describe a locked 3.x release. The pack lockfile records RSpec Core 3.13.2. |
| RSpec Rails | Consuming application's `Gemfile.lock` and upstream support matrix | Verify the `rspec-rails` major against Rails; RSpec Core and RSpec Rails have separate versioning. |
| Rails test helpers | Consuming application's Rails version and matching Guides/API | Prefer versioned Rails guides/API pages; current Rails 8.1 references do not supersede an application's older lockfile. |
| Minitest | Consuming application's `Gemfile.lock` | The pack does not declare Minitest as a direct dependency; do not infer a universal Minitest version from this handbook. |
| Database/storage/queue adapters | Lockfile, adapter docs, and test configuration | Verify backend-specific behavior separately; in-memory/test adapters do not prove production adapter behavior. |
| External test libraries | Lockfile and the library's matching docs | Verify VCR/WebMock/Capybara/FactoryBot/PropCheck/Mutant APIs against actual installed versions. |

The pack's checked-in lockfile resolves RSpec Core **3.13.2** and `rubocop-rspec` **3.10.2**. It does not currently list Minitest as a direct dependency. `MINITEST.md` is a consumer reference for Minitest-based Ruby/Rails applications, not a recommendation to add Minitest to the pack.

## Executable example suite

Run the curated, dependency-light examples from the repository root:

```bash
bundle exec ruby scripts/execute_testing_handbook_examples.rb
```

The runner launches RSpec and Minitest in separate Ruby processes and returns a non-zero exit status if either framework's examples fail. The shared subject is [slug_normalizer.rb](examples/slug_normalizer.rb), with framework-specific suites in [RSpec](../../spec/testing_handbook_examples/slug_normalizer_spec.rb) and [Minitest](examples/minitest/slug_normalizer_test.rb). The runner is also exercised by `spec/testing_handbook_examples_spec.rb`, which checks success reporting and failure propagation.

This is a curated executable baseline, not a blanket claim that every fenced snippet in either handbook is runnable. Continue to label other examples according to the evidence hierarchy in the framework-specific documentation: syntax-checked, isolated-executed, application-executed, adapter-verified, or illustrative.

## Documentation quality gate

Before adding or changing guidance:

1. Search both handbooks for an existing concept and extend the existing section rather than duplicating it.
2. Preserve framework boundaries: RSpec examples use RSpec syntax; Minitest examples use Minitest/Rails test-case syntax.
3. Confirm every version-sensitive API against the target lockfile and matching official documentation.
4. Make each example self-contained enough to explain its setup assumptions; label application-specific helpers such as `sign_in`, `create`, and `users(:member)` as dependencies on the host test suite where necessary.
5. Keep assertions behavior-oriented and deterministic. Do not add arbitrary sleeps, real network calls, production credentials, or real cloud resources to ordinary examples.
6. Run syntax checks for fenced Ruby snippets, then run relevant focused tests in a real consuming application before claiming runtime verification.
7. Check Markdown fences, section numbering, local links, source links, README version metadata, and ZIP integrity before release.
8. Report syntax validation separately from application test execution, adapter integration, performance measurements, or browser verification.

## Relationship to the pack

These handbooks are the consolidated learning/reference layer. The agent-executable operational guidance remains in [`skills/rails-test-engineering/SKILL.md`](../../skills/rails-test-engineering/SKILL.md) and its focused references. Use that skill to select test boundaries, inspect a target repository, preserve its existing test framework, and choose the right specialized reference. Focused implementation patterns live in [`patterns/testing/`](../../patterns/testing/).

Repository-specific workflow rules belong in the executable skill and focused patterns. The handbooks explain testing concepts and framework APIs; they do not replace repository inspection, CI policy, or the target application's installed dependencies. The `../../skills/` and `../../patterns/` links resolve in a full `agentic-rails-pack` checkout. A standalone documentation archive that must keep the examples runnable must preserve repository-relative paths from the repository root: `docs/testing/README.md`, `docs/testing/RSPEC.md`, `docs/testing/MINITEST.md`, `docs/testing/examples/`, `scripts/execute_testing_handbook_examples.rb`, and `spec/testing_handbook_examples/slug_normalizer_spec.rb`. The README's relative links and runner command assume this layout. An archive containing only the three Markdown files is a reading-only copy; do not describe it as an executable package. The companion `skills/` and `patterns/` directories remain pack-only.

## Release history

| Version | Summary |
|---|---|
| **2.47.0** | Completed the final release-readiness audit and corrected standalone archive guidance to preserve every path required by the executable examples. |
| **2.46.0** | Added an explicit RSpec/Minitest executable-example CI gate to every supported Ruby matrix leg and records the Minitest runtime version used by each leg. |
| **2.45.0** | Audited RSpec/Minitest topic coverage against framework-specific section inventories; documented the distinction between topic coverage, curated runtime evidence, consumer-version compatibility, and adapter-dependent verification. |
| **2.44.0** | Added isolated executable RSpec and Minitest example suites, separate-process execution, failure propagation, and a CI regression spec; clarified the boundary between curated executable examples and illustrative/application-dependent snippets. |
| **2.43.0** | Hardened the handbook validator: standalone Ruby startup, relative local Markdown link checks, and duplicate heading-anchor detection with regression coverage. |
| **2.42.0** | Final completeness and release-governance review: risk-based behavior inventory, test-layer mapping, negative/boundary/recovery paths, async/distributed contracts, security/privacy, coverage/mutation interpretation, CI evidence, and unresolved-gap register. |
| **2.41.0** | Advanced test-data reliability: minimal datasets, reference-data lifecycle, deterministic factories/fixtures, persistence semantics, time/locale identity, tenant/shard/worker isolation, anonymized production-shaped data, cleanup, and reproducibility. |
| **2.40.0** | Test architecture and reusable patterns: test-boundary selection, shared examples/contracts, support-helper design, verifying doubles/fakes, lifecycle cleanup, adapter-specific contracts, and anti-overengineering guidance. |
| **2.39.0** | Documentation correctness and version audit: evidence hierarchy, dependency/adapter version traceability, example verification labels, host assumptions, public APIs, RSpec/Minitest separation, source links, and release checklist. |
| **2.38.0** | Feature-flag and progressive-delivery testing: targeting context, deterministic cohorts, default/fallback behavior, provider failure, kill switches, cache invalidation, privacy, and rollout transitions. |
| **2.37.0** | Accessibility regression testing: semantic HTML, accessible names, labels, keyboard/focus behavior, validation announcements, dialogs, dynamic updates, contrast, and audit-tool boundaries. |
| **2.36.0** | Mutation-based test effectiveness: behavior-sensitive mutations, surviving-mutant triage, equivalent mutants, boundary operators, domain invariants, and mutation-driven test review. |
| **2.35.0** | CI test-pipeline reliability: runtime matrices, sharding, deterministic seeds, isolated services, artifact evidence, selective execution, retry policy, and trustworthy required checks. |
| **2.34.0** | Ruby/Rails/framework upgrade compatibility: supported-version matrices, deprecation budgets, framework-default transitions, dependency resolution, API compatibility, and staged upgrade rehearsals. |
| **2.33.0** | Rails boot/initialization and Zeitwerk lifecycle testing: eager loading, file-to-constant contracts, reloadable/autoload-once paths, initializer dependencies, idempotent `to_prepare`, stale references, environment-specific boot, custom paths, and engine/gem host-loader checks. |
| **2.32.0** | CLI/Rake/Rails command-entry testing: OptionParser contracts, stdin/stdout/stderr and exit status, safe Open3 subprocesses, environment isolation, Rake prerequisites/invocation state, Rails runner/boot smoke tests, destructive-task guards, file-task timestamps, package-installed executables, and command-boundary security. |
| **2.31.0** | Consolidation and quality audit: contiguous section numbering, corrected Minitest subsection labels, reconciled README history, coverage index, RSpec/Minitest boundary map, API/version verification policy, and duplicate-snippet/content checks. |
| **2.30.0** | Rails engine/plugin and reusable component contracts: dummy/host apps, mount paths, routes, namespaces, migrations/tasks, generators, middleware, assets/locales, optional dependencies, gem packaging, and host compatibility. |
| **2.29.0** | Performance/query regression: query budgets, SQL instrumentation, N+1 growth, eager loading, allocations/memory, benchmark discipline, pagination/streaming scalability, and cache effects. |
| **2.28.0** | Authorization policy regression: actor/action/resource matrices, scopes, object/field checks, tenant isolation, privilege transitions, nested resources, cache invalidation, and non-request entry points. |
| **2.27.0** | Multi-database/sharding: writer/reader roles, replica lag, read-after-write, shard routing, tenant isolation, connection restoration, read-only enforcement, and cross-database failure boundaries. |
| **2.26.0** | Migration/schema evolution: reversibility, historical data, expand/contract rollout, backfills, locks/timeouts, concurrent indexes, constraints, adapter differences, and production-scale safety. |
| **2.25.0** | Credentials/secrets/key management: encrypted credentials, environment-specific resolution, master-key isolation, secret-provider contracts, key rotation, failure handling, and redaction. |
| **2.24.0** | Active Record Encryption: encrypted round trips, deterministic query behavior, test-key isolation, key rotation, context/tenant boundaries, serialization/export/job safety, plaintext leakage, and corrupt ciphertext. |
| **2.23.0** | I18n/localization: locale policy/restoration, translation completeness, fallback/pluralization, interpolation/HTML safety, localized formats/routes, Unicode/RTL, and job/mailer propagation. |
| **2.22.0** | Action Mailer: message/header contracts, multipart content, attachments, delivery jobs/retries, callbacks/interceptors, provider failures, recipient privacy, previews, and bulk fan-out. |
| **2.21.0** | Action Mailbox/Action Text: inbound routing/MIME/security, authorization, idempotency/retries, retention/privacy, rich-text sanitization/rendering, attachments, and browser workflows. |
| **2.20.0** | Active Storage/external services: uploads, attachment lifecycle, direct uploads/signed IDs, storage isolation, variants/previews, cleanup, mirroring, provider failures, and download authorization. |
| **2.19.0** | Rails caching: cache keys/versioning, expiry, invalidation, fragment/Russian-doll caching, tenant isolation, stampedes/races, serialization, and adapter boundaries. |
| **2.18.0** | Action Cable/WebSockets: connection/channel authorization, stream/tenant isolation, broadcast contracts, ordering/duplicates, reconnect recovery, asynchronous testing, and Turbo Streams. |
| **2.17.0** | GraphQL: schema/nullability, resolver authorization, null propagation, mutation atomicity, input coercion, cursors, batching/N+1, complexity limits, subscriptions, and schema evolution. |
| **2.16.0** | API serialization edge cases: absent/null/empty values, precision, date/time, encoding, payload limits, pagination/cursors, allowlists, schema evolution, and property/round-trip checks. |
| **2.15.0** | File/upload/storage/data ingestion: multipart validation, content detection, path safety, streaming, quarantine, archive limits, CSV/JSON/XML import, atomicity, retries, idempotency, and cleanup. |
| **2.14.0** | Authentication/identity/cryptographic boundaries: JWT, refresh-token rotation/replay, OAuth/OIDC/PKCE, API keys, password reset, MFA, webhook authenticity, and key rotation. |
| **2.13.0** | Rails security/authorization: policy matrices, privilege transitions, IDOR/tenant isolation, mass assignment, sensitive data, session/token lifecycle, rate limits, and security headers. |
| **2.12.0** | Rails test isolation/lifecycle: `Current` state, exception-safe cleanup, commits/`after_commit`, time/config restoration, jobs/mail, cache namespaces, globals, and teardown failures. |
| **2.11.0** | Test-data engineering: fixture/factory strategy, deterministic data, tenant isolation, cleanup/transaction visibility, parallel namespaces, reference data, migration tests, and large datasets. |
| **2.10.0** | Distributed systems: transactional outbox/inbox, duplicate delivery, eventual consistency, retries/backoff, ambiguous outcomes, service contracts, locks/leases, and failure injection. |
| **2.9.0** | Concurrency/race conditions: independent connections, locking/isolation, parallel workers, idempotency, deadlocks/retries, stress/soak boundaries, and intermittent failures. |
| **2.8.0** | Test-suite diagnostics/maintainability: test smells, assertion quality, mocking discipline, coverage interpretation, mutation, setup coupling, reproducibility, runtime, and flaky-test governance. |
| **2.7.0** | Observability: structured logs/redaction, notifications, metrics/tracing, error reporting, audit records, health checks, and operational failures. |
| **2.6.0** | Time-dependent behavior: clock control, expiry boundaries, time zones/DST, calendar arithmetic, scheduling, cache expiry, credentials, and timestamp precision. |
| **2.5.0** | API/external-boundary contracts: JSON, GraphQL transport, HTTP clients, consumer/provider contracts, webhook authenticity/replay, Action Cable, and network isolation. |
| **2.4.0** | Rails browser/system testing: driver selection, JavaScript, Capybara synchronization, accessible selectors, multi-user sessions, uploads/downloads, diagnostics, and flaky tests. |
| **2.3.0** | Controller/request/response testing: strong parameters, callbacks/middleware, content negotiation, ETags, streaming, exception mapping, API compatibility, pagination, and idempotency. |
| **2.2.0** | Active Record lifecycle: callbacks/transactions, validation contexts, dirty tracking, nested attributes, STI/polymorphic associations, custom types, serialization, counters, and soft deletion. |
| **2.1.0** | Database/persistence testing: transactions, locking, constraints, migrations, query behavior, concurrency, multiple databases, and consistency. |
| **2.0.0** | Consumer API contracts: public API/deprecation checks, historical serialization compatibility, adapter contracts, optional dependency isolation, and release verification. |
| **1.9.0** | Distributable gem and Rails engine contracts: clean-process loading, package verification, dummy/host apps, mounts/namespaces/migrations, and compatibility matrices. |
| **1.8.0** | Test-suite architecture: reusable contract helpers, parallel execution/isolation, transactional cleanup, profiling, CI sharding/reporting, and dependency upgrades. |
| **1.7.0** | Rails feature integration: Action Cable, Active Storage, Action Mailer, Turbo Streams, GraphQL, webhooks, cache invalidation, audit records, and cross-feature tests. |
| **1.6.0** | Browser/API security: session lifecycle, token scope/revocation, OAuth state/redirect/PKCE, CORS, security headers, and end-to-end regressions. |
| **1.5.0** | Security-focused request testing: authentication/authorization, IDOR/tenant isolation, mass assignment, data exposure, uploads, CSRF, rate limits, and headers. |
| **1.4.0** | Coverage, mutation, property-based, and bounded fuzz testing with reproducible counterexamples and layered quality workflow. |
| **1.3.0** | Test review rubrics, anti-patterns, failure reproduction, isolation diagnostics, flaky-test remediation, and performance guidance. |
| **1.2.0** | Integrated the handbooks with `agentic-rails-pack` skills and documented canonical reference ownership. |
| **1.1.0** | Service/collaboration tests, Active Job, HTTP boundaries, database constraints, concurrency, idempotency, and failure recovery. |
| **1.0.0** | Initial consolidated Minitest reference assembled from the provided learning material and established testing-quality guidance. |

## Maintenance policy

- Update these existing files in place; do not create a separate handbook for every iteration.
- Search the existing guides before adding content; prefer one canonical explanation with links over repeated copies.
- Keep RSpec and Minitest APIs, syntax, lifecycle hooks, and examples separate.
- Keep shared principles framework-neutral and avoid contradictory copies.
- Verify exact APIs against installed versions and official documentation.
- Record the review date, version, and concise release summary after substantive updates.
- Keep repository-specific agent workflow and CI policy in the executable skill and focused patterns.

## Scope

RSpec and Minitest testing only. General Ruby/Rails implementation, application architecture, and domain-engineering guidance belongs in its owning documentation.


## 2.34.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.35.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.36.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.37.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.38.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.








## 2.39.0 validation

- RSpec: 150 Ruby fenced examples passed `ruby -c`; Minitest: 146 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.40.0 validation

- RSpec: 151 Ruby fenced examples passed `ruby -c`; Minitest: 147 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.41.0 validation

- RSpec: 152 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.42.0 validation

- RSpec: 152 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- The reusable Minitest contract-module example ran under Minitest 5.20.0: 2 tests, 2 assertions, 0 failures. RSpec runtime execution was not available because RSpec Core is not installed in this validation environment.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.


## 2.43.0 validation

- The standalone handbook validator and its regression coverage are included in the main branch.
- Local Markdown destinations are checked across the three handbooks; duplicate generated heading anchors are checked within their parent section.
- GitHub Actions passed the repository Ruby CI matrix for Ruby 3.2, 3.3, and 3.4 on main after the validator change.

## 2.47.0 validation

- Corrected the standalone archive manifest to include the shared subject, Minitest example, RSpec spec, and runner at their repository-relative paths.
- Added a regression spec requiring all executable-example support paths to be named in the archive guidance.
- The handbook validator remains responsible for local links, heading anchors, section numbering, framework separation, and syntax checks; full release readiness still requires successful CI on the final commit.

## 2.46.0 validation

- The reusable Ruby CI matrix now reports the Minitest runtime version and directly executes the curated RSpec/Minitest example runner on Ruby 3.2, 3.3, and 3.4.
- A repository system spec requires the named CI step, preventing silent removal of the executable-example gate.
- Runtime evidence is confirmed only when the matching pull-request workflow completes successfully; this entry does not claim Rails or production-adapter execution.

## 2.45.0 validation

- Audited all top-level RSpec and Minitest testing domains and reconciled the coverage index with their framework-specific section numbering.
- Classified evidence separately as documented, curated isolated execution, consumer-application execution, or adapter verification.
- Recorded deferred runtime and dependency-matrix gaps; no Rails/adapter execution is inferred from pure-Ruby examples.

## 2.44.0 validation

- The curated Minitest example suite passed locally under Minitest 5.20.0: 3 runs, 3 assertions, 0 failures.
- The shared Ruby example, Minitest suite, RSpec suite, runner, and runner regression spec are syntax-checked with Ruby 3.3.8.
- RSpec runtime execution and the full repository CI matrix are pending this change's pull-request checks; no Rails application or production adapter execution is claimed.
