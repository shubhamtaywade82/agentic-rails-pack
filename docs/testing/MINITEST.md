# Minitest Testing Guide for Ruby and Rails

> **Status:** Living consolidated reference
> **Version:** 2.78.0
> **Last reviewed:** 2026-12-29
> **Scope:** Minitest core, Minitest::Test, Minitest::Assertions, Minitest::Spec, Minitest::Mock/Object#stub via the version-appropriate mock dependency, reusable Ruby gems/libraries, and Rails engine testing with Minitest.

## 1. Purpose and boundaries

This document is the consolidated working reference for writing, reviewing, and maintaining high-quality Minitest suites in Ruby and Rails applications.

Use the application's locked Minitest, Ruby, and Rails versions as the authority for exact APIs. Minitest ships with Ruby distributions and is also independently versioned; confirm the version resolved by the bundle. Examples use the conventional `Minitest::Test` style unless stated otherwise.

This document covers testing only. RSpec guidance belongs in `RSPEC.md`.

### 1.1. Minitest 5.x and 6.x compatibility boundary

Minitest 6 is a major-version boundary, not a drop-in update for every Minitest 5 suite. The official Minitest history records these changes in 6.0: the legacy `MiniTest` and `MiniTest::Unit::TestCase` compatibility namespaces were removed; expectations are no longer mixed into `Object`; `assert_send` was removed; `assert_equal(nil, actual)` and `assert_same(nil, actual)` are no longer accepted; and `minitest/mock.rb` was extracted from the core gem. Plugin auto-loading also became opt-in, and runner internals/options changed. Minitest 6.1.0 (released 2026-11-06) requires Ruby 3.2 or newer. Verify the version actually resolved by the consuming application's lockfile before applying these rules.

For Minitest 6:

- Use `Minitest::Test`, not the removed `MiniTest::Unit::TestCase` compatibility name.
- Use assertion methods such as `assert_nil(actual)` rather than `assert_equal(nil, actual)` or `assert_same(nil, actual)`, and use `assert_predicate` / `assert_operator` rather than the removed `assert_send`.
- Minitest::Spec expectations are no longer added to every `Object`; wrap the value, as this guide does with `_(value).must_equal(expected)`, or use ordinary `assert_*` methods.
- `Minitest::Mock`, `assert_mock`, and `Object#stub` are supplied by the separate `minitest-mock` gem rather than Minitest core. Add `gem "minitest-mock"` to the bundle and continue to `require "minitest/mock"`. Minitest 5 distributions historically included this mock integration in the main gem; do not assume that is true for version 6.
- Plugin auto-loading is opt-in; explicitly require the plugin from the test bootstrap or use the loading API supported by the installed Minitest release. Do not assume an installed plugin is automatically activated.
- Avoid depending on runner internals: `Minitest::Runnable#test_order` was renamed to `#run_order`, and the runner execution path changed. For parallel test threads, follow the supported Minitest 6 configuration; the old `ENV["N"]` setting was removed in favor of `MT_CPU`.

The separate `minitest-mock` package is an add-on, not an alternative test runner. Its APIs and version must also be resolved and checked in the consuming application's lockfile. This compatibility note has been source-reviewed against the upstream [Minitest 6.1.0 source](https://github.com/minitest/minitest/tree/v6.1.0) and [minitest-mock 5.27.0 source](https://github.com/minitest/minitest-mock/tree/v5.27.0); source inspection is not a substitute for executing the locked gems.

### Integration with agentic-rails-pack

This handbook is a framework-specific reference for Ruby/Rails applications that use Minitest, including legacy applications and teams maintaining Minitest suites. It is not an instruction to add Minitest as a second framework to `agentic-rails-pack`. The pack's current `Gemfile.lock` resolves the `rspec` meta-gem **3.13.2** (with separate component versions) and does not list Minitest or `minitest-mock` as direct dependencies.

For work inside `agentic-rails-pack`, use [`rails-test-engineering/SKILL.md`](../../skills/rails-test-engineering/SKILL.md) as the operational source of truth. It requires agents to detect the repository's actual test framework and conventions before writing tests, and to preserve the existing runner rather than introducing another framework. Use [`request-system-job-mail-tests.md`](../../skills/rails-test-engineering/references/request-system-job-mail-tests.md), [`determinism-and-flakiness.md`](../../skills/rails-test-engineering/references/determinism-and-flakiness.md), and [`parallelism-performance-ci.md`](../../skills/rails-test-engineering/references/parallelism-performance-ci.md) for the corresponding Rails-wide practices.

This guide documents Minitest APIs as a separate testing option; verify the Minitest and Rails versions from the consuming application's lockfile before applying examples. Do not assume the pack's RSpec lint rules or configuration apply to Minitest.

## 2. Normative language

- **MUST**: required unless a documented exception exists.
- **SHOULD**: recommended default; deviations need a reason.
- **MAY**: optional when useful.
- **AVOID**: a known source of brittleness or unnecessary complexity.

## 3. Core Minitest principles

1. Test observable behavior through public interfaces.
2. Keep each test focused on one coherent scenario.
3. Make tests independent, repeatable, and deterministic.
4. Prefer clear setup and precise assertions over clever test code.
5. Test application behavior rather than re-testing Ruby or Rails framework guarantees.
6. Add regression tests for confirmed defects.
7. Do not treat line coverage as a substitute for behavioral confidence.
8. Put each assertion at the boundary that owns the behavior; avoid duplicate state assertions and tests of incidental message traffic.

## 4. Test case structure

### 4.1 `Minitest::Test`

Use a test class derived from `Minitest::Test`. Test methods begin with `test_` and are discovered by Minitest.

```ruby
require "minitest/autorun"

class PriceCalculatorTest < Minitest::Test
  def test_total_includes_tax
    calculator = PriceCalculator.new(subtotal: 100, tax_rate: 0.1)

    assert_equal 110, calculator.total
  end
end
```

Prefer descriptive test method names that state the behavior. Keep one coherent scenario per method.

### 4.2 Setup and teardown

- `setup` runs before each test method.
- `teardown` runs after each test method, including when a test fails, subject to normal process termination.
- Keep setup minimal and deterministic.
- Use teardown to release resources created by the test (temporary files, environment overrides, connections, etc.).
- Avoid storing mutable objects in class variables or other shared state.
- Avoid setup that creates unrelated records or hides the behavior under test.

```ruby
class AccountTest < Minitest::Test
  def setup
    @account = Account.new(balance: 100)
  end

  def test_withdraw_reduces_balance
    @account.withdraw(25)

    assert_equal 75, @account.balance
  end
end
```

### 4.3 Helpers

Extract helpers when they remove meaningful duplication and keep test intent clear. Prefer small, named helper methods. Avoid generic helper frameworks, excessive indirection, or helpers that hide important scenario inputs.

## 5. Assertions

Choose the assertion that communicates the expected behavior most precisely.

| Assertion | Intended use |
|---|---|
| `assert_equal expected, actual` | Value equality |
| `assert_same expected, actual` | Object identity |
| `assert_nil value` | Nil value |
| `assert_empty collection` | Empty collection |
| `assert_includes collection, item` | Membership |
| `assert_instance_of klass, object` | Exact instance class |
| `assert_kind_of klass, object` | Class or subclass membership |
| `assert_match pattern, string` | Pattern match |
| `assert_operator left, :>, right` | Relational condition |
| `assert_predicate object, :valid?` | Predicate behavior |
| `refute_equal expected, actual` | Values differ |
| `refute_nil value` | Value is not nil |
| `refute_empty collection` | Collection is non-empty |
| `refute_includes collection, item` | Membership is absent |

Examples:

```ruby
assert_equal 42, result
assert_includes response_body, "created"
assert_predicate user, :valid?
refute_includes roles, :admin
```

Avoid weak assertions such as `assert result` when a specific expected value or predicate is available. Do not use `assert_equal true, predicate` when `assert predicate` or `assert_predicate` expresses the intent better.

## 6. Exceptions and side effects

### 6.1 Exceptions

Use `assert_raises` with the narrowest meaningful exception class:

```ruby
error = assert_raises(Account::InsufficientFunds) do
  account.withdraw(500)
end

assert_match(/insufficient/, error.message)
```

Avoid asserting only that *some* exception was raised when the error class is part of the contract. Avoid rescuing exceptions in the test body unless the test is specifically about rescue behavior.

### 6.2 State changes

For simple state changes, capture before/after values explicitly:

```ruby
before_balance = account.balance
account.withdraw(25)

assert_equal before_balance - 25, account.balance
```

Rails applications can use Active Support assertions such as `assert_difference`, `assert_no_difference`, `assert_changes`, and `assert_no_changes` where available in the locked Rails version:

```ruby
assert_difference("Order.count", 1) do
  Order.create!(sku: "ABC-1")
end
```

Use `reload` when checking persisted Active Record state and the in-memory object may be stale.

## 7. Mocks and stubs

### 7.1 When to use doubles

Prefer real, deterministic collaborators when practical. Use a mock or stub at an external, expensive, nondeterministic, or explicitly isolated boundary.

### 7.2 Minitest::Mock

Require the mock library when needed, and set expected calls explicitly. On Minitest 6, `minitest/mock` is provided by the separate `minitest-mock` gem; see §1.1 and include that gem in the bundle before requiring it:

```ruby
require "minitest/autorun"
require "minitest/mock"

class ReceiptSenderTest < Minitest::Test
  def test_sends_the_receipt
    mailer = Minitest::Mock.new
    mailer.expect(:deliver, true, ["receipt-123"])

    ReceiptSender.new(mailer: mailer).call("receipt-123")

    assert_mock mailer
  end
end
```

Verify expected calls with `assert_mock` or the version-supported verification API. An unverified mock can allow a test to pass without proving the expected interaction occurred.

### 7.3 Stubbing

Ruby objects may support `stub` through Minitest's mock integration. On Minitest 6 this integration comes from the separate `minitest-mock` gem; ensure that dependency and the appropriate require are present. Restore the original method after the block (the standard helper handles this for supported versions).

```ruby
require "minitest/mock"

Time.stub :now, Time.utc(2026, 1, 1) do
  assert_equal Time.utc(2026, 1, 1), Time.now
end
```

Use stubs for narrow, temporary replacement of a boundary. Avoid stubbing methods on the object under test or globally replacing behavior across unrelated tests.

### 7.4 Mocking rules

- Keep doubles few and explicit.
- Assert interactions only when they are part of the behavior contract.
- Avoid asserting incidental call order or exact call counts.
- Avoid broad global stubs and class-level mutation.
- Do not use a mock to reproduce a complex collaborator's implementation.
- Prefer dependency injection so the test can supply the collaborator directly.

## 8. Minitest::Spec style

Minitest includes an optional spec-style DSL with `describe`, `it`, `before`, and expectation-like syntax. It can be useful in an existing codebase that has adopted it, but it is distinct from RSpec and does not provide full RSpec compatibility.

```ruby
require "minitest/autorun"

class SluggerSpec < Minitest::Spec
  it "normalizes whitespace" do
    _(Slugger.call("hello   world")).must_equal "hello-world"
  end
end
```

Do not mix `Minitest::Test` and `Minitest::Spec` styles arbitrarily. Follow the project's established convention. Do not describe Minitest::Spec as RSpec or assume every RSpec feature is available.

## 9. Rails testing with Minitest

Rails uses Minitest as its default testing framework. Follow the test layout and helpers generated/configured by the application's Rails version.

### 9.1 Model tests

Test application-specific model behavior: validations, domain methods, scopes, state transitions, and persistence invariants. Avoid tests that only repeat framework macro declarations without verifying application behavior.

### 9.2 Fixtures

Fixtures are a standard Rails test-data mechanism. Keep them small, explicit, and understandable. Name records semantically, declare relationships clearly, and avoid hidden coupling to numeric IDs or load order.

Do not mutate shared fixture assumptions in ways that make tests order-dependent. Use the transaction and fixture lifecycle provided by the project's Rails configuration.

### 9.3 Integration tests

Use integration tests to exercise HTTP request/response behavior across routing, middleware, controllers, and application components. Assert status, response content, redirects, authentication/authorization, and persisted side effects as appropriate.

```ruby
class OrdersTest < ActionDispatch::IntegrationTest
  test "creates an order" do
    assert_difference("Order.count", 1) do
      post orders_path, params: { order: { sku: "ABC-1" } }
    end

    assert_response :redirect
  end
end
```

Adapt route helpers, parameter shape, and expected response to the actual application.

### 9.4 System tests

Use system tests for critical browser journeys, JavaScript behavior, and multi-layer workflows. Keep them focused and avoid duplicating every lower-level validation scenario. Prefer stable, user-facing selectors and accessible labels.

### 9.5 Jobs and mailers

Test enqueueing and execution as separate behaviors when both matter. Assert job arguments/queue for enqueue contracts and observable effects for execution. For mailers, test message attributes and delivery behavior at the appropriate boundary.

## 10. Test data management

- Use fixtures or factories according to the project convention.
- Keep records minimal and scenario-specific.
- Avoid hidden callbacks and unnecessary object graphs.
- Prefer in-memory construction when persistence is not under test.
- Use database-backed setup only when persistence, query, constraint, or transaction behavior is relevant.
- Ensure each test owns its mutations and cleanup.

If FactoryBot is used in a Minitest project, follow its configured integration and avoid introducing a second competing fixture strategy without a clear reason.

## 11. Determinism and isolation

- Control time with Rails time helpers or scoped stubs.
- Control randomness by injecting a deterministic source or stubbing a narrow boundary.
- Stub external network/API calls in unit tests; use explicit integration/contract suites for real services.
- Restore environment variables and global state after each test.
- Clean up temporary files and external resources.
- Avoid sleeps; wait for observable conditions in system tests.
- Run tests in randomized order when supported and fix order dependencies.
- Make parallel tests safe by avoiding shared mutable resources and hard-coded global identifiers.

## 12. TDD workflow

Follow Red-Green-Refactor:

1. Write a failing test for one behavior and confirm the failure is caused by the missing behavior.
2. Implement the minimum change to pass it.
3. Refactor production and test code while keeping the suite green.
4. Add edge cases and regression tests when justified by the contract or a confirmed defect.

Do not claim a test protects a bug unless it fails against the buggy behavior and passes after the fix.

## 13. Common anti-patterns

| Anti-pattern | Problem | Better approach |
|---|---|---|
| Testing private methods directly | Couples test to implementation | Exercise public behavior |
| Generic `assert` for everything | Weak failure diagnostics | Use precise assertions |
| Unverified mocks | Expected calls may not be checked | Verify each mock |
| Global stubs | State leaks across tests | Use scoped stubs and cleanup |
| Shared mutable fixtures | Order dependence | Isolated test data |
| Excessive setup | Hides behavior and slows suite | Minimal setup |
| Sleep-based waiting | Flaky and slow | Wait for observable condition |
| Over-mocking | Tests mock setup, not behavior | Use real collaborators where practical |
| Coverage-only tests | Metrics without confidence | Test meaningful contracts |

## 14. Review checklist

- [ ] Test method names state the behavior.
- [ ] Each test covers one coherent scenario.
- [ ] Assertions are specific and diagnostic.
- [ ] Exceptions are checked by class where appropriate.
- [ ] Mocks are verified and only used at meaningful boundaries.
- [ ] Setup/teardown is isolated and minimal.
- [ ] Fixtures and factories are explicit and small.
- [ ] Time, randomness, network, and global state are controlled.
- [ ] Rails integration/system tests assert user-visible outcomes.
- [ ] Focused tests and relevant suite checks were actually run.

## 15. Common commands

```bash
bin/rails test
bin/rails test test/models/user_test.rb
bin/rails test test/controllers
bin/rails test TESTOPTS="--name test_creates_an_order"
```

Command options vary across Rails/Minitest versions. Confirm with the application's `bin/rails test --help` or project documentation.

## 16. Advanced service and collaboration testing

### 16.1 Test service behavior through public outcomes

A service test SHOULD verify the result, durable state, or meaningful boundary interaction. Prefer a real deterministic collaborator when it keeps the example simple. Use a mock only for an expensive, nondeterministic, external, or deliberately isolated boundary.

```ruby
require "minitest/autorun"
require "minitest/mock"

class CapturePaymentTest < Minitest::Test
  def test_captures_payment_through_gateway
    gateway = Minitest::Mock.new
    gateway.expect(:capture, "gateway-capture-456", ["pay-123"])
    payment = Struct.new(:reference).new("pay-123")

    result = CapturePayment.new(gateway: gateway).call(payment)

    assert_equal "gateway-capture-456", result
    assert_mock gateway
  end
end
```

The classes, constructor, and arguments are illustrative. Align expectations with the real collaborator interface. Verify every mock; do not let an unverified expectation become false confidence.

### 16.2 Test interactions only when they are contractual

An interaction is worth asserting when it is itself required behavior (for example, a notification is sent or an external command is dispatched). Avoid asserting incidental internal calls, private helper choreography, and exact call order unless the contract explicitly requires them.

For interchangeable adapters, reuse a compact contract test suite for inputs, outputs, domain errors, and duplicate-request semantics. Keep provider-specific behavior in adapter-specific tests.

### 16.3 Test message behavior at the owning boundary

Treat an object's public incoming messages as its state/result contract: test the returned value or state change in the receiver's own test. Do not duplicate the receiver's state assertions in every caller test.

For outgoing messages:

- Assert an outgoing **command** when the sender is responsible for producing a required side effect. Verify the intended collaborator, meaningful arguments, and call count only when that count is part of the contract.
- Do not add a mock expectation for an ordinary outgoing **query** merely to prove that the sender called it. Assert the sender's observable decision/result and test the query's return behavior at the receiver. Test an external adapter's request shape separately when that shape is the adapter's public contract.
- Avoid tests for unused or speculative public messages that have no consumer or documented contract. Difficult setup or excessive collaborators can indicate that the tested boundary needs a clearer seam, but do not change production design solely to make a test easier without understanding the actual responsibility.

### 16.4 Reuse role contracts for adapters and test doubles

A role is the set of messages and semantics expected by its consumers; it is not synonymous with a concrete class. Reuse a small Minitest contract module for each interchangeable role player, including reusable fakes and test-only doubles. The contract should check required messages, accepted inputs, returned values, and meaningful failure behavior. A `Minitest::Mock` expectation checks an interaction; it does not prove that a fake implements the role's semantics.

Use the contract-module pattern already shown in §28.2. Keep the setup method explicit and the included tests readable. Do not force objects into one role when their guarantees or failure semantics differ.

### 16.5 Test inherited interfaces and subclass responsibilities separately

For an inheritance hierarchy, use one shared test contract for the common public interface, another for obligations imposed on subclasses, and focused tests for behavior unique to a concrete subclass. Keep superclass-specific implementation details out of subclass tests. Do not repeat tests for inherited behavior in every subclass when the shared contract already proves it.

When an abstract superclass needs a concrete instance for testing, a small test-only subclass can supply the required methods. Keep that test subclass subject to the same subclass-responsibility contract so it cannot silently become an invalid fake.

## 17. Background jobs, retries, and mail delivery

### 17.1 Separate enqueueing from execution

Use Rails Active Job helpers to assert the enqueue contract and to perform queued work. `ActiveJob::TestCase` includes the relevant test integration in a Rails Minitest application:

```ruby
require "test_helper"

class ReconcileInvoiceJobTest < ActiveJob::TestCase
  test "reconciles the invoice when enqueued" do
    invoice = invoices(:pending)

    perform_enqueued_jobs do
      ReconcileInvoiceJob.perform_later(invoice.id)
    end

    assert_equal "reconciled", invoice.reload.status
  end
end
```

Use a fixture/factory that exists in the application. Test enqueueing from a caller separately, with `assert_enqueued_with` or `assert_enqueued_jobs`, and test job effects in the job test. Do not directly call `perform_now` as the only evidence for queue serialization, arguments, or retry behavior.

### 17.2 Assert the enqueue contract

```ruby
class BillingWorkflowTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "enqueues billing with the invoice identifier" do
    invoice = invoices(:pending)

    assert_enqueued_with(job: ReconcileInvoiceJob, args: [invoice.id]) do
      BillingWorkflow.new(invoice).start
    end
  end
end
```

Check the exact `assert_enqueued_with` argument format in the Rails version used by the application. Job arguments are serialized by Active Job; test supported serializable values and GlobalID behavior at the actual boundary.

### 17.3 Test retry/discard behavior without real delays

For `retry_on` and `discard_on`, cover the policy's meaningful behavior: which failures are retried, the attempt limit, what happens after attempts are exhausted, and whether side effects remain safe. Use the test queue adapter and Active Job helpers; do not sleep for backoff delays. Assert scheduled metadata only where timing is a documented contract and the Rails version exposes a stable assertion for it.

Remember that Rails' `retry_on` attempt count includes the original execution. Wait strategy, jitter, and adapter-specific behavior are version-sensitive; consult the locked Rails version. For a job whose expected behavior is to raise a terminal exception, a direct `perform` assertion can be appropriate, but it bypasses parts of Active Job (including argument serialization), so do not treat it as a complete enqueue/execution test.

### 17.4 Mailers and notifications

Test mailer output (recipient, subject, meaningful body content, attachments) separately from the caller's delivery/enqueue behavior. Assert delivery count and timing only when the use case requires it. Avoid brittle full-body comparisons when only a small semantic portion is part of the contract.

## 18. External integrations and HTTP boundaries

### 18.1 Stub external HTTP at the adapter boundary

Use the HTTP stubbing tool already adopted by the project (for example, WebMock). Cover representative response classes: success, timeout/connection failure, rate limiting, transient server error, permanent client error, malformed body, and unexpected status.

```ruby
require "test_helper"
require "webmock/minitest"

class TaxServiceClientTest < ActiveSupport::TestCase
  test "returns the normalized tax result" do
    stub_request(:post, "https://tax.example.test/v1/quotes")
      .with(headers: { "Content-Type" => "application/json" })
      .to_return(
        status: 200,
        body: '{"amount": 12.5, "currency": "USD"}',
        headers: { "Content-Type" => "application/json" }
      )

    result = TaxServiceClient.new.quote(order_reference: "ord-123")

    assert_equal 12.5, result.amount
    assert_equal "USD", result.currency
  end
end
```

The endpoint, request, and result are placeholders; adapt to the actual adapter. Avoid checking volatile headers or transport-library internals unless they are explicitly part of the integration contract.

### 18.2 Prevent accidental network access

The normal test suite MUST NOT silently call third-party services. Configure the project's HTTP stubbing tool to reject unregistered external requests while allowing only required local endpoints. Real-provider tests belong in an explicit integration/contract suite with controlled credentials, rate limits, and cleanup.

A stub proves behavior against the configured response; it does not prove that a provider still honors its live contract. Critical integrations MAY add provider sandbox checks, contract tests, or schema validation in a separate controlled pipeline.

## 19. Database transactions, constraints, and concurrency

### 19.1 Test database constraints separately from model validations

If uniqueness or referential integrity is a correctness requirement, verify both the user-facing validation (when present) and the database constraint. A model-level uniqueness validation alone cannot prevent concurrent inserts.

For a unique index, use a write path that bypasses model-level validations to prove that the database rejects duplicates. Example (requires a unique index on `external_reference` and a Rails/database version supporting `insert_all!`):

```ruby
class WebhookEventConstraintTest < ActiveSupport::TestCase
  test "database enforces unique external references" do
    WebhookEvent.insert_all!([{ external_reference: "evt-123" }])

    assert_raises(ActiveRecord::RecordNotUnique) do
      WebhookEvent.insert_all!([{ external_reference: "evt-123" }])
    end
  end
end
```

The precise low-level exception can vary by adapter. Keep the assertion appropriate to the database used in CI and verify the test schema actually contains the index.

### 19.2 Synchronize race tests; never rely on sleep

Concurrency tests must coordinate worker execution with primitives such as `Queue`, barriers, or latches. Avoid `sleep` as a synchronization mechanism. Capture worker failures (for example, by calling `Thread#value`) and ensure each worker checks out its own database connection where necessary. Minitest mocks do not support multi-threaded use: do not share a `Minitest::Mock` across worker threads. Prefer thread-local collaborators and record cross-thread observations through thread-safe primitives such as `Queue`.

Before testing parallel database transactions, verify the connection pool size, database isolation behavior, thread ownership of connections, and test transaction configuration. A transaction automatically opened around the test can block worker transactions. Rails documents disabling transactional tests for the specific test class when testing parallel transactions; with transactions disabled, explicit cleanup is mandatory.

```ruby
class ConcurrentReservationTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "parallel reservation attempts preserve the invariant" do
    # Coordinate worker threads with Queue/barrier primitives.
    # Use a connection per worker and assert the persisted invariant.
    # Ensure records are cleaned up even if a worker raises.
  end
end
```

This is a structural placeholder, not a runnable race test. Implement only against the real database and application invariant. Keep these tests few, isolated, and adapter-aware.

## 20. Idempotency, retries, and failure recovery

### 20.1 Test duplicate delivery

For webhook/event/job processing that may be delivered more than once, invoke the operation more than once with the same stable event ID or idempotency key, then assert that the durable effect occurs once.

```ruby
class ProcessWebhookTest < ActiveSupport::TestCase
  test "does not create a second payment for a duplicate event" do
    event = webhook_events(:payment_received)

    2.times { ProcessWebhook.new.call(event) }

    assert_equal 1, Payment.where(provider_event_id: event.external_id).count
  end
end
```

The example assumes the application persists provider event IDs and defines duplicate handling. Adapt it to the actual schema. Prefer asserting the durable invariant over only verifying that a mock received one call.

### 20.2 Cover recovery paths

For each critical workflow, select meaningful failure scenarios:

| Scenario | Expected assertion |
|---|---|
| First attempt succeeds | One durable business effect |
| Transient provider failure | Retry/reschedule according to policy |
| Permanent provider rejection | No retry; visible failure outcome |
| Duplicate event/job | No duplicate durable effect |
| Failure before commit | No partial database state |
| Commit succeeds but dispatch is delayed | Outbox/event remains available for dispatch |
| Recovery attempt repeats | Eventual completion without duplicate side effects |

Do not mechanically test every row for every feature. Choose scenarios from the workflow's actual failure modes and business risk.

### 20.3 Keep external side effects outside database assumptions

A rolled-back database transaction cannot undo an email, HTTP request, or message already sent to another system. Where the application uses an outbox or after-commit dispatch, test both durable event creation and dispatch/enqueue behavior. An after-commit test must exercise an actual commit; do not assume the callback runs inside the usual outer test transaction.

### 20.4 Avoid time-based retry tests

Do not wait for a retry delay in a test. Use queue-adapter assertions, deterministic clocks/schedulers where supported, and assertions about final state. Test backoff calculations as pure policy only when that calculation is application-owned and contractually important.

## 21. Reviewing test quality

A Minitest review MUST establish that a test would detect a meaningful regression. Passing output alone is not proof that the expected behavior was exercised.

### 21.1 Risk-based review rubric

| Dimension | Accept | Revise | Block |
|---|---|---|---|
| Behavior | Asserts a visible or documented contract | Outcome is implicit | Tests private implementation only or unrelated framework behavior |
| Scenario | One coherent scenario with explicit preconditions | Setup obscures scenario boundaries | Test depends on order or shared mutable state |
| Assertions | Precise `assert_*`/`refute_*` expectations | Some checks are generic or redundant | Test can pass without proving the behavior |
| Mocks/stubs | Narrow, scoped, verified doubles at a meaningful boundary | Doubles make the test harder to understand | Unverified mocks or global mutation hide behavior |
| Isolation | Test owns data and cleanup | Cleanup is unclear | Leaks records, constants, environment, files, or external effects |
| Diagnostics | Failure identifies the broken contract | Setup obscures the failure | Broad rescue or swallowed worker errors hide defects |
| Regression evidence | Test fails against the targeted defect, then passes after the fix | Only post-fix green run is shown | No credible link between test and claimed regression |

A **Block** finding must be corrected before approval when it affects correctness, security, data integrity, isolation, or the validity of a regression claim. A **Revise** finding should be fixed or justified. Do not offset critical defects with a numeric average.

### 21.2 Review procedure

1. Read the `test_...` method name and state the exact contract it protects.
2. Inspect `setup`, helper methods, fixtures, factories, stubs, environment changes, and cleanup.
3. Confirm the test invokes the public operation under test.
4. Confirm assertions fail when the required behavior is removed or changed.
5. Check failure paths and edge conditions proportionate to risk.
6. Verify all `Minitest::Mock` expectations and ensure mocks are not shared between threads.
7. Run the focused test, its containing file, and the relevant broader suite.
8. For a regression test, demonstrate a failure against the buggy behavior before accepting the fix.

### 21.3 Anti-patterns requiring special scrutiny

- **Assertion after the fact:** the test checks a value it assigned rather than a result of the operation.
- **Mock-only proof:** the mock receives a call but the required outcome is never verified.
- **Unverified mock:** expected interactions are not verified with `assert_mock` or the supported project helper.
- **Broad exception assertion:** unrelated exceptions from setup can satisfy the test.
- **Hidden fixture coupling:** one test mutates fixture state another test expects to remain unchanged.
- **False async confidence:** direct job execution is treated as proof of enqueueing, serialization, retries, or queue behavior.
- **Process-wide mutation:** constants, environment, time, global stubs, or filesystem state are changed without guaranteed restoration.

## 22. Failure diagnosis and flaky-test remediation

A flaky test changes outcome without a relevant code change or depends on test order, timing, shared resources, environment, or nondeterministic inputs. A passing rerun is diagnostic evidence only; it does not resolve the original failure.

### 22.1 Classify the failure

| Failure class | Typical evidence | First diagnostic action |
|---|---|---|
| Product regression | Stable, repeatable failure | Inspect the behavior and recent production change |
| Incorrect test contract | Expected value/setup no longer matches intended behavior | Verify the contract before changing the expectation |
| Order dependency | Fails with a particular seed or after another test | Replay the seed and isolate the contaminating test |
| Time dependency | Failures near expiry, midnight, DST, or timeouts | Freeze or control application time |
| Randomness dependency | Random IDs, ordering, samples, or generated input | Record seed or inject deterministic randomness |
| Shared-resource race | Fails only in parallel/concurrent execution | Identify shared DB, file, cache, port, or external resource |
| Environment mismatch | Local/CI or worker-specific difference | Compare Ruby, Rails, DB, locale, timezone, browser, and services |
| External dependency | Provider/network failure | Stub the external boundary in fast tests |

Do not weaken a failing assertion until the intended behavior has been checked. Do not modify production behavior to accommodate an invalid test precondition.

### 22.2 Replay a randomized Minitest run

Minitest prints the seed used for a run. Replay that seed to reproduce ordering:

```bash
bin/rails test TESTOPTS="--seed 12345"
```

For a standalone Minitest suite, use the runner's seed option:

```bash
ruby -Ilib:test test/services/payment_test.rb --seed 12345
```

Use `--name` to isolate a method where supported by the installed Minitest/Rails runner:

```bash
bin/rails test TESTOPTS="--name test_rejects_duplicate_event"
```

If a failure occurs only in the full suite, run the file alone and then use the Minitest task's isolation diagnostics if the project's `Minitest::TestTask` exposes them:

```bash
rake test:isolated
```

`rake test:isolated` and `rake test:slow` are generated by `Minitest::TestTask`; they are not guaranteed to exist in every Rails application's Rakefile. Check `rake -T` and the locked Minitest version before using them. The optional `minitest-bisect` extension can help isolate some order-dependent failures, but it is not part of Minitest core and must not be added solely to hide an unknown failure.

### 22.3 Diagnose nondeterminism and concurrency

- Control the clock using Rails time helpers or a narrow scoped stub; restore state even when assertions fail.
- Inject deterministic random input when random selection is part of the behavior; do not assert incidental random values.
- Use queues/barriers/latches to coordinate threads. Capture worker errors and call `Thread#value`; never rely on `sleep` as synchronization.
- Do not share `Minitest::Mock` instances across worker threads; Minitest documents mocks as not thread-safe.
- Use Rails integration/system helpers and wait for observable browser state rather than fixed delays.
- Keep real provider calls in an explicitly configured integration/contract suite, not ordinary unit tests.

### 22.4 Reruns, retries, and quarantine

A CI rerun MAY gather evidence, but a pass on rerun MUST NOT erase the original failure. Do not install or enable automatic test retries as the first remedy. Do not skip or quarantine a flaky test indefinitely without an owner, issue, reason, and expiry/review condition. Required correctness tests must not be silently excluded from CI.

### 22.5 Failure report template

Capture:

- exact command and random seed;
- failing test class/method and complete error/backtrace;
- whether it fails alone, in its file, in the full suite, or only in parallel;
- Ruby, Rails, Minitest, database adapter, browser/driver, OS, and relevant service versions;
- worker count and transactional-test configuration;
- external service and test-adapter configuration;
- every reproduction attempt and its result.

## 23. Test-suite performance without weakening confidence

Use the runner's output and timing evidence to find slow tests before changing them. If the project uses `Minitest::TestTask`, its generated `rake test:slow` task can identify the slowest tests. This task is not guaranteed in a Rails app that uses a different runner setup.

Investigate whether time is spent in Rails boot, database setup, fixture/factory creation, callback chains, external dependencies, browser startup, or the actual behavior under test. Reduce redundant setup and unnecessary persistence first. Keep database and integration coverage where those boundaries are the purpose of the test.

Parallel execution is a throughput optimization, not a substitute for isolation. Before increasing worker count, remove shared mutable state, global stubs, fixed resource names, and thread-unsafe mocks. Compare total duration and failure rate at the same test scope; do not accept faster execution that makes failures nondeterministic or lowers coverage of critical behavior.

## 24. Coverage, mutation testing, property-based testing, and fuzzing

These approaches complement ordinary Minitest examples; none replaces clear assertions about named behavior.

### 24.1 Understand what each technique measures

| Technique | Question answered | Limitation |
|---|---|---|
| Line coverage | Did this line execute? | It does not prove an assertion checked the result |
| Branch coverage | Did execution take the relevant decision paths? | It does not prove the expected outcome was asserted |
| Mutation testing | Did tests fail when selected production semantics were changed? | Some surviving mutations may be equivalent or outside the intended contract |
| Property-based testing | Do declared invariants hold across generated values? | A wrong or incomplete property can still pass |
| Fuzz testing | Does the boundary handle malformed/adversarial data safely? | Random input alone does not prove correctness or security |

Use coverage to locate unexecuted code, not to claim behavior is correct. Line coverage can be high even when assertions are missing or weak. Branch coverage is useful for decision-heavy logic. SimpleCov enables line coverage by default and can enable branch coverage; confirm its version and existing boot order before changing the application's coverage setup.

```ruby
# test/test_helper.rb, before application code is loaded
require 'simplecov'

SimpleCov.start do
  enable_coverage :branch
end
```

Keep the existing coverage bootstrap if the consuming application already configures SimpleCov. Ensure separate test processes merge reports correctly. Do not add a second independent `SimpleCov.start` call that resets the current configuration.

### 24.2 Mutation testing: check whether assertions detect semantic changes

Mutation testing changes production expressions in controlled ways and runs the relevant tests. For example, it may change `>=` to `>`, invert a condition, remove a statement, or alter a return value. A surviving mutation means the selected tests did not distinguish that change; inspect it before deciding whether a test is missing or the mutation is equivalent/irrelevant.

Mutant provides a dedicated Minitest integration. Its documented setup uses `mutant-minitest`, loads its coverage integration in the test environment, and marks test subjects with `cover`:

```ruby
# Gemfile (development/test dependency)
group :development, :test do
  gem 'mutant-minitest'
end
```

```ruby
# test/test_helper.rb
require 'minitest/autorun'
require 'mutant/minitest/coverage'
```

```yaml
# .mutant.yml — minimal integration selection; add application-specific
# requires, includes, Rails environment variables, and hooks as required.
integration:
  name: minitest

includes:
  - lib

requires:
  - my_app
```

```ruby
# test/lib/price_calculator_test.rb
class PriceCalculatorTest < Minitest::Test
  cover PriceCalculator
  # Or use a narrower subject when supported by the integration:
  # cover 'PriceCalculator#total'

  def test_total_includes_tax
    # Arrange, act, and assert the public behavior.
  end
end
```

Configure the integration according to the locked Mutant version. Current Mutant configuration uses an integration name such as `minitest`; use its test-run command first to confirm discovery and execution before running mutations. The integration-specific docs may require additional setup for Rails loading, database isolation, and subject selection.

```bash
# Verify test discovery/execution through Mutant before mutation analysis.
bundle exec mutant test

# Then run a narrow mutation analysis using the project's Mutant configuration.
bundle exec mutant run 'PriceCalculator*'
```

Do not treat these example commands as a drop-in configuration for every version. Read `bundle exec mutant help`, inspect the resolved configuration, and follow the matching integration guide. Run the ordinary focused Minitest tests first. Review each surviving mutation for a missing boundary assertion, missing negative case, weak stub, inaccurate expectation, or irrelevant/equivalent mutation. Avoid a universal mutation-score threshold without evidence that the cost and score are meaningful for the application.

### 24.3 Property-based testing: exercise invariants over generated inputs

Property-based testing checks a general guarantee across values created by generators. A shrinking-capable library can reduce a failing complex value to a smaller counterexample. `prop_check` is one option for Ruby and documents integration with Minitest and RSpec.

```ruby
# test/lib/slugger_property_test.rb
require 'prop_check'

class SluggerPropertyTest < Minitest::Test
  G = PropCheck::Generators

  def test_normalizing_an_already_normalized_value_is_idempotent
    PropCheck.forall(G.printable_string) do |input|
      normalized = Slugger.call(input)

      assert_equal normalized, Slugger.call(normalized)
    end
  end
end
```

Choose properties that encode actual contracts. Examples include round-trip serialization, idempotent normalization, stable ordering, validation consistency for equivalent normalized inputs, pagination non-overlap, and conservation of records across a transformation. Explicitly distinguish valid and invalid input domains; a property that assumes all inputs are valid can conceal the behavior that matters most.

Keep every generated case independent. If a property touches Rails records, create and clean data for every generated case using the property library's per-case lifecycle hooks or a verified helper. Do not rely on Minitest `setup` alone when the property library runs many inner examples within one outer test method. Reset time, external dependencies, global state, and files as needed.

When a property fails, keep the minimized counterexample and record the generator seed/configuration needed to replay it using the library's documented controls for the locked version. Do not assume the Minitest runner's `--seed` also controls PropCheck's generator RNG. Add a normal deterministic Minitest regression test for every confirmed defect.

### 24.4 Fuzz testing: probe malformed and adversarial input

Fuzz testing focuses on inputs that may be malformed, unexpectedly large, deeply nested, incorrectly encoded, or adversarial. Use it at parsers, importers, decoders, upload processors, request boundaries, and serialization layers.

A bounded approach:

1. Define safety properties: no unhandled failure outside the documented error contract, no hang, no unbounded resource consumption, no corruption, and no sensitive-data leakage.
2. Generate input classes relevant to the boundary: empty values, large values, invalid encodings, unexpected types, nested structures, duplicate keys, malformed JSON/XML/CSV, extreme numbers, and truncated payloads.
3. Constrain input size, iteration count, and runtime.
4. Capture a fixed seed and exact failing input; make normal CI reproducible.
5. Add every confirmed failure to a stable regression corpus or focused test.
6. Run longer fuzz/stress campaigns separately from the fast suite with explicit resource limits and a documented schedule.

Do not let unrecorded random fuzzing make CI flaky. Never use customer data, credentials, or production secrets as generated examples or corpus fixtures.

### 24.5 A layered workflow for Minitest suites

1. Keep example-based tests for named business scenarios and boundary cases.
2. Use line/branch coverage to identify execution gaps.
3. Add property tests for meaningful invariants across broad input spaces.
4. Use mutation testing on critical or frequently changed subjects to inspect whether assertions detect defects.
5. Apply bounded fuzzing to untrusted input boundaries.
6. Convert each confirmed discovery into an ordinary deterministic regression test.

A coverage percentage or mutation score MUST NOT be the only quality gate. Evaluate the property itself, surviving mutations, excluded source files, generated-case isolation, and whether failures can be replayed.

## 25. Security-focused testing

Security tests MUST verify externally observable security properties through Rails integration/request tests or the application's actual public boundary. Unit tests for policy objects and validators are useful, but they do not replace endpoint-level checks. Identify the principal, resource, action, ownership/tenant relationship, expected response, and side effects before writing each test.

Status codes and disclosure policies are application-specific. Use the documented contract (often 401/403, or 404 when deliberately concealing a resource's existence); do not assume one status is correct for every Rails application.

### 25.1 Authentication and authorization matrix

Cover the relevant principal/resource combinations for every security-sensitive action:

| Principal | Resource relationship | Expected test concern |
|---|---|---|
| Anonymous | Protected resource | Authentication required; no protected data or mutation. |
| Authenticated | Own resource, allowed role | Allowed action succeeds. |
| Authenticated | Own resource, insufficient role | Denied; no state change. |
| Authenticated | Another user's resource | Object-level authorization. |
| Authenticated | Another tenant's resource | Cross-tenant isolation. |
| Elevated role | In-scope resource | Only explicitly granted privileges succeed. |
| Revoked/disabled principal | Previously accessible resource | Access denied after revocation/disablement. |

Test the whole sensitive action surface, not only `show`: include collection/index, create, update, destroy, nested routes, exports/downloads, alternate API versions, and job entry points where they exist. Use the application's real authentication helper or token/session flow. The `sign_in` helper in this example is Devise-specific and must be replaced if the application uses another system.

```ruby
# test/integration/document_authorization_test.rb
require "test_helper"

class DocumentAuthorizationTest < ActionDispatch::IntegrationTest
  test "does not expose another tenant's document" do
    tenant_a = tenants(:alpha)
    tenant_b = tenants(:beta)
    user_a = users(:alpha_member)
    document_b = documents(:beta_private)

    sign_in user_a # Replace with the application's authentication helper.

    get document_url(document_b)

    assert_response :not_found # Use the documented application policy.
    refute_includes response.body, document_b.title
  end

  test "does not mutate another tenant's document" do
    user_a = users(:alpha_member)
    document_b = documents(:beta_private)
    original_title = document_b.title

    sign_in user_a
    patch document_url(document_b), params: {
      document: { title: "Changed by another tenant" }
    }

    assert_equal original_title, document_b.reload.title
  end
end
```

The fixture names, route helpers, and authentication helper are examples only. Adapt them to the application's test data and policy. An opaque or random record ID is not authorization: use a valid record ID belonging to another user/tenant to exercise the boundary.

### 25.2 IDOR and tenant isolation

Create two tenants and principals with resources in both. Verify that a principal from tenant A cannot list, read, update, delete, attach/detach, or export tenant B resources. Test nested routes with a foreign child ID under an otherwise authorized parent. Verify that a caller-controlled tenant identifier cannot override the server-verified tenant context.

Where applicable, test isolation across database scopes, cache keys, object storage retrieval, background jobs, exports, and search. Assert public outcomes rather than brittle SQL strings. A useful minimum set is:

- Tenant A's collection excludes tenant B's records.
- Cross-tenant reads are denied according to the documented response contract.
- Cross-tenant writes leave the foreign record unchanged.
- Nested foreign child IDs cannot be operated on through tenant A's parent.
- Cache/job/storage boundaries do not return or mutate another tenant's data.

OWASP recommends checking authorization for every tenant-owned resource and treating opaque IDs as defense in depth, not as access control. See the Multi-Tenant Security and Authorization references in §26.

### 25.3 Mass assignment and privilege escalation

Submit an allowed field together with sensitive fields such as `admin`, `role`, `tenant_id`, `owner_id`, `approved_at`, billing state, or permission flags. Verify that the allowed change succeeds while sensitive state remains unchanged, or verify that the request is rejected according to the endpoint contract.

```ruby
# test/integration/profile_update_security_test.rb
require "test_helper"

class ProfileUpdateSecurityTest < ActionDispatch::IntegrationTest
  test "does not let a user grant themselves admin privileges" do
    user = users(:ordinary_member)
    sign_in user

    patch profile_url, params: {
      user: { display_name: "Updated", admin: true, role: "admin" }
    }

    user.reload
    assert_equal "Updated", user.display_name
    refute user.admin?
    assert_equal "member", user.role
  end
end
```

Adapt the endpoint, fixtures, and field names. Rails Strong Parameters are a security boundary; depending on the Rails version, the API may use `permit` or the newer `expect` API. Verify it against the application's lockfile. Assert the persisted security property at the integration boundary, not only that a private parameter method returns a particular hash. Include nested attributes, JSON endpoints, and alternate update paths where applicable.

### 25.4 Sensitive response, error, and log data

Write down which fields are secret or private in the application. Test that response serializers and custom error responses do not expose password digests, reset/confirmation tokens, API credentials, session identifiers, or other restricted fields.

```ruby
# test/integration/current_user_security_test.rb
require "test_helper"

class CurrentUserSecurityTest < ActionDispatch::IntegrationTest
  test "does not serialize authentication secrets" do
    user = users(:ordinary_member)
    sign_in user

    get "/api/me"

    assert_response :success
    refute_includes response.body, "password_digest"
    refute_includes response.body, "reset_password_token"
    refute_includes response.body, "remember_token"
  end
end
```

Use actual field names and the application's serializer contract. Also test that exception responses, audit messages, and logs do not expose credentials, session identifiers, or sensitive personal data. If testing log redaction, use an isolated log capture and a unique fake sentinel; never write a real secret to test output. OWASP Logging guidance recommends removing, masking, hashing, or encrypting access tokens, session identifiers, authentication passwords, and sensitive personal data rather than logging them directly.

### 25.5 File-upload security

Test the complete application policy: authorization, allowed extension/type, content/signature validation, maximum size, filename handling, storage visibility, and failure cleanup. Do not trust the client-provided content type as proof of actual file content. An extension allowlist or MIME header check alone may not be sufficient for high-risk formats.

```ruby
# test/integration/document_upload_security_test.rb
require "test_helper"

class DocumentUploadSecurityTest < ActionDispatch::IntegrationTest
  test "rejects content that does not match the accepted file policy" do
    sign_in users(:ordinary_member)
    upload = fixture_file_upload(
      "files/plain_text_disguised_as_image.jpg",
      "image/jpeg"
    )

    assert_no_difference("Document.count") do
      post documents_url, params: { document: { file: upload } }
    end

    assert_response :unprocessable_entity
  end
end
```

This sample assumes the application verifies actual file content and returns 422; adapt to the real contract. Use a harmless fixture whose bytes do not match its claimed image format—do not add live malware or executable exploit samples to the repository. Test that unauthorized users cannot upload or replace files, private/unapproved uploads cannot be fetched publicly, oversized files are rejected, and failed uploads do not leave unintended attachments or storage objects where cleanup is guaranteed. Active Storage alone does not define every application's allowlist, malware scanning, authorization, or publication policy.

### 25.6 CSRF, sessions, rate limits, and security headers

For cookie-authenticated state-changing browser requests, test CSRF rejection with forgery protection enabled. Rails test environments may disable or alter forgery protection, so a test that sends no token while protection is disabled is not meaningful. Use an isolated integration/system-test configuration that exercises the actual protection behavior. Avoid mutating global security configuration across tests.

If the application rotates or resets session state at login, test that pre-authentication state does not become authenticated state. Avoid coupling tests to the internal encrypted-cookie encoding.

For rate limits, assert behavior immediately below and beyond the configured threshold, reset after the configured time window, and independence between users/tenants where appropriate. Use time helpers and an isolated deterministic cache store; never use `sleep` or shared external cache state for rate-limit tests.

Assert security headers only when the application owns their configuration. Align expectations with the deployed Rails, web server, reverse proxy, and CDN configuration rather than assuming every header is emitted by Rails automatically.

### 25.7 Security regression review checklist

- Anonymous, permitted, denied, revoked, and cross-tenant cases are represented.
- Read and write paths are tested, including nested/alternate entry points.
- Untrusted clients cannot set privilege-bearing fields.
- Sensitive values are absent from response, error, and log boundaries.
- Upload policy covers authorization, actual type/content, size, and retrieval.
- CSRF tests run with protection enabled.
- Rate-limit tests use deterministic time and isolated cache state.
- Denied requests have no unintended side effects: no mutation, enqueue, attachment, export, or disclosure.

Security tests provide evidence for the paths they exercise; they do not prove the whole application secure. Combine them with review, dependency/configuration scanning, and appropriate security assessment. Never disable or weaken production protections merely to make tests pass.

## 26. Advanced browser and API security testing

Extend the security cases in §25 to complete browser and API boundaries. Use Rails integration tests for HTTP behavior and system tests only when browser-managed cookies, redirects, JavaScript, or multi-page workflows are important. Keep the test framework's real authentication and authorization path in scope; stub only external providers or network boundaries.

### 26.1 Authentication and session lifecycle

Cover anonymous access, successful authentication, failed authentication, logout, expired sessions, disabled accounts, and privilege changes during an existing session. Verify the observable contract after logout and role revocation. If the application uses server-side sessions or revocable tokens, prove that the old credential no longer grants access; do not infer revocation from a cleared browser cookie alone.

```ruby
class SessionLifecycleTest < ActionDispatch::IntegrationTest
  test 'protected endpoint rejects access after logout' do
    user = users(:member)
    sign_in user

    delete logout_path
    get account_path

    assert_response :unauthorized
  end
end
```

Use the application's documented contract status; this example assumes an API-style unauthorized response. Use a system test when browser cookie behavior or navigation is part of the requirement.

### 26.2 API tokens and scopes

Test missing, malformed, expired, revoked, wrong-audience, and insufficient-scope credentials. Verify scope requirements per endpoint and ensure a token valid for one resource or tenant cannot access another. Use the real application token verifier and policy in integration tests; stub identity-provider HTTP calls at the external boundary.

```ruby
class ReportsAuthorizationTest < ActionDispatch::IntegrationTest
  test 'token without reports scope is forbidden' do
    token = token_for(users(:member), scopes: ['profile:read'])

    get '/api/reports', headers: { 'Authorization' => "Bearer #{token}" }

    assert_response :forbidden
  end
end
```

Never store real tokens in fixtures, source code, logs, or test output. Test revocation and refresh behavior where supported by the application's contract.

### 26.3 OAuth flow boundaries

Test state validation, redirect URI allowlisting, PKCE verification when used, authorization-code expiry and single use, client binding, requested scopes, and denial/cancellation. A code issued to one client or redirect URI must not be redeemable by another. Reject untrusted redirect destinations. Keep provider calls deterministic through test adapters or controlled HTTP stubs, while preserving application validation and authorization code in the test path.

### 26.4 CORS

Test preflight and actual requests independently. Assert exact allowlisted-origin behavior, allowed methods/headers, credential policy, and `Vary: Origin` where origin-dependent caching requires it. Untrusted origins must not receive permissive allow-origin values. When credentials are allowed, do not combine them with wildcard origin behavior.

CORS is not authorization. Non-browser clients are not constrained by browser CORS enforcement, so authorization tests must independently reject unauthorized requests.

### 26.5 Security headers

Verify the application's configured Content-Security-Policy, frame protections, X-Content-Type-Options, Referrer-Policy, and transport-security behavior at the layer that owns each header. For CSP, test nonce/hash behavior and guard against accidental unsafe-inline allowances. Headers supplied by a reverse proxy or ingress should be tested in deployment/infrastructure checks rather than falsely attributed to Rails.

```ruby
class SecurityHeadersTest < ActionDispatch::IntegrationTest
  test 'sets required browser security headers' do
    get root_path

    assert_equal 'nosniff', response.headers['X-Content-Type-Options']
    refute_nil response.headers['Referrer-Policy']
  end
end
```

### 26.6 Browser workflow regressions

Use Rails system tests for high-value flows such as login/logout, password reset, MFA, account/tenant switching, and role changes. Assert that protected content is unavailable after failed or expired authentication and that stale browser state cannot restore access after logout or revocation. Prefer accessible, user-facing selectors over brittle DOM structure. Use controlled test adapters rather than real email/SMS delivery or production identity providers.

### 26.7 Security test matrix and review gate

For each sensitive endpoint, define expected outcomes for anonymous, authenticated-but-unauthorized, authorized same-tenant, cross-tenant, expired/revoked credential, and malformed input cases. Include positive and negative authorization cases. Do not add roles or scopes that the application does not implement.

A security regression test MUST reproduce the vulnerable behavior before the fix and pass after it. Keep exploit cases minimal and safe. Review for false positives caused by redirects, stale browser state, broad status assertions, and stubs that bypass the authorization code under test.

## 27. Advanced Rails feature and integration testing

Use these patterns only when the consuming application uses the feature. Test the narrowest boundary that proves the behavior: unit-test domain rules, integration-test Rails/HTTP contracts, and use system tests only when actual browser behavior matters. These examples are for Minitest applications; do not introduce Minitest into an RSpec application solely to use Rails' built-in examples.

### 27.1 Action Cable: connection, subscription, and broadcasts

Test connection identifiers, rejected connections, channel authorization, stream isolation, and broadcast payloads. A stream name or record ID must not be treated as authorization. Include cross-user and cross-tenant denial cases where appropriate.

Use `ActionCable::Connection::TestCase` or `ActionCable::Channel::TestCase` for connection/subscription behavior, and `ActionCable::TestHelper` for broadcasts from jobs, models, or services:

```ruby
class ChatRelayJobTest < ActiveJob::TestCase
  include ActionCable::TestHelper

  test "broadcasts a message to its room" do
    room = rooms(:general)
    message = messages(:hello)

    assert_broadcast_on(
      ChatChannel.broadcasting_for(room),
      type: "message_created",
      message_id: message.id
    ) do
      ChatRelayJob.perform_now(room, message)
    end
  end
end
```

This assumes the job calls `ChatChannel.broadcast_to(room, ...)`. Use the stream helper for the channel's actual broadcast target. A broadcast assertion does not prove that a browser received or rendered the message; use a focused system test for browser-level behavior or reconnection.

### 27.2 Active Storage: upload, attachment, access, and cleanup

Test valid attachment, invalid application-specific content, size/type restrictions, replacement/removal, ownership and tenant isolation, download/preview authorization, direct-upload blob ownership, and purge behavior where these are application requirements.

Use Rails file fixtures and the test storage service. Do not call a real cloud bucket during ordinary tests. Rails documents `file_fixture_upload` for integration tests and warns that uploaded files may need explicit cleanup in integration/system tests. Parallel disk-storage tests need per-process storage directories.

```ruby
class ProfileAvatarUploadTest < ActionDispatch::IntegrationTest
  test "attaches a valid avatar to the signed-in user's profile" do
    user = users(:member)
    sign_in user
    upload = file_fixture_upload("avatar.png", "image/png")

    post profile_avatar_path, params: { avatar: upload }

    assert_response :redirect
    assert user.reload.avatar.attached?
  end
end
```

Adapt the authentication helper and route to the application. A client-supplied MIME type is not proof of safe file contents; test content inspection or malware-scanning policy if the application implements it. Do not purge a shared storage root while parallel tests are using it.

### 27.3 Action Mailer: rendered content versus delivery behavior

Keep mailer rendering tests separate from request/job tests that trigger delivery. Test meaningful recipients, subject, body, attachments, locale, and generated links. Test that a request or job enqueues/delivers the correct mail using `ActionMailer::TestHelper`.

```ruby
class AccountMailerTest < ActionMailer::TestCase
  test "renders the account invitation" do
    user = users(:member)
    mail = AccountMailer.invitation(user)

    assert_equal [user.email], mail.to
    assert_equal "Your account invitation", mail.subject
    assert_includes mail.body.encoded, user.name
  end
end
```

For asynchronous mail, assert the enqueue contract rather than relying on a real SMTP server:

```ruby
class InvitationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "enqueues an invitation email" do
    assert_enqueued_email_with AccountMailer, :invitation do
      post invitations_path, params: { email: "guest@example.test" }
    end
  end
end
```

Check exact helper availability and argument matching in the locked Rails version. Keep credentials, reset tokens, private payloads, and unnecessary personal data out of fixtures and test output. Token expiry and one-time-use behavior belong in the owning security tests as well.

### 27.4 Turbo Streams and Hotwire

For a Turbo Stream response, assert the media type and meaningful action/target. For user-visible browser behavior, add a system test and assert the resulting page state. Avoid comparing an entire rendered HTML fragment when a stable action, target, and content assertion is sufficient.

```ruby
class MessagesTest < ActionDispatch::IntegrationTest
  test "creates a message with a Turbo Stream append response" do
    room = rooms(:general)
    sign_in users(:member)

    post room_messages_path(room),
      params: { message: { body: "Hello" } },
      headers: { "Accept" => Mime[:turbo_stream].to_s }

    assert_response :success
    assert_equal Mime[:turbo_stream].to_s, response.media_type
    assert_includes response.body, 'action="append"'
    assert_includes response.body, 'target="messages"'
  end
end
```

A system test should also confirm that the intended user sees the update and that another room/tenant does not. For asynchronous streams, test enqueue/broadcast behavior separately from browser rendering. A returned stream fragment does not prove that a connected browser received it.

### 27.5 GraphQL-Ruby: schema integration and HTTP transport

Use `Schema.execute` integration tests to exercise parsing, validation, authorization, argument coercion, resolver behavior, dataloading, and response shaping. Use Rails integration tests to cover HTTP transport: authentication header to context mapping, JSON input, status codes, and request limits. Keep shared business rules in their owning application/service tests.

```ruby
class ApiSchemaTest < ActiveSupport::TestCase
  test "does not expose another user's draft" do
    author = users(:author)
    other_user = users(:member)
    draft = posts(:draft)
    global_id = ApiSchema.id_from_object(draft, Types::Post, {})

    result = ApiSchema.execute(
      "query($id: ID!) { node(id: $id) { ... on Post { title } } }",
      variables: { "id" => global_id },
      context: { current_user: other_user }
    )

    assert_nil result.dig("data", "node")
  end
end
```

Cover query and mutation authorization, field visibility, null/error behavior, variables, pagination boundaries, tenant isolation, and configured depth/complexity restrictions. Assert which data is returned to which actor; a query that only parses successfully is not a meaningful authorization test. Use GraphQL-Ruby testing helpers only when present in the application's locked gem version.

### 27.6 Webhooks: raw-body signatures, replay, and duplicate delivery

Verify the provider's documented signature scheme against the exact raw request bytes. Do not parse and re-serialize JSON before verification. Prefer the provider's maintained verification SDK and published test vectors. Do not generate the expected signature by calling the same private helper as the production verifier; that can make the test repeat the same defect.

Test missing/invalid/revoked signatures, body tampering, timestamp freshness when supported, duplicate event IDs, reused event IDs with changed payloads, concurrent duplicate delivery, tenant binding, integration revocation, malformed/oversized payloads, and safe logging. For exact duplicates, assert the provider-appropriate acknowledgement and that the state-changing side effect occurs once. Persist deduplication beyond a short in-memory replay window when the provider retries for longer.

```ruby
class PaymentWebhookTest < ActionDispatch::IntegrationTest
  test "processes a duplicate delivery only once" do
    payload = file_fixture("webhooks/payment_succeeded.json").read
    headers = {
      "CONTENT_TYPE" => "application/json",
      "X-Provider-Signature" => "provider-published-test-signature"
    }

    assert_difference("Payment.count", 1) do
      2.times do
        post "/webhooks/payments", params: payload, headers: headers
      end
    end
  end
end
```

The signature value is a placeholder for a provider test vector or verified fixture, not a universal format. Adapt status codes and duplicate semantics to the provider contract. Include secret-rotation overlap and rejection of a revoked secret where the application supports rotation.

### 27.7 Cache behavior and invalidation

Test application-visible cache behavior: updated data becomes visible after mutation, one tenant/user/locale cannot receive another context's cached content, expiry occurs within the promised freshness window, and stale values are not served beyond the documented policy. Prefer a dedicated test cache store or isolated keys. Never clear a shared cache used by parallel test workers.

Use Rails time helpers for expiry tests rather than `sleep`. Test fragment caching through request/system behavior when template rendering is the contract. Avoid coupling tests to private cache key internals unless the key is explicitly a public contract. Rails supports multiple cache stores; do not assume production storage is the same as the test store.

```ruby
class CachedProductSummaryTest < ActionDispatch::IntegrationTest
  test "shows the updated summary after a product change" do
    product = products(:one)
    get product_path(product)
    assert_includes response.body, "Old summary"

    product.update!(summary: "Updated summary")
    get product_path(product)

    assert_includes response.body, "Updated summary"
    refute_includes response.body, "Old summary"
  end
end
```

This example assumes immediate freshness is the application contract. If stale-while-revalidate is intentional, assert its documented freshness window instead.

### 27.8 Audit records and domain events

When audit logging is a security, compliance, product, or operational contract, assert the actor, tenant, action, target, outcome, and correlation identifier. Check that passwords, tokens, authorization headers, and unnecessary raw request bodies are not stored. Include denied/failed actions when they must be audited.

```ruby
class ProjectRoleAuditTest < ActionDispatch::IntegrationTest
  test "records the actor and target without storing credentials" do
    actor = users(:admin)
    target = users(:member)
    sign_in actor

    assert_difference("AuditEvent.count", 1) do
      patch project_member_path(projects(:one), target),
        params: { role: "editor" }
    end

    event = AuditEvent.order(:id).last
    assert_equal actor, event.actor
    assert_equal target, event.subject
    assert_equal "project_member.role_changed", event.action
    refute_includes event.metadata.to_json, "Authorization"
    refute_includes event.metadata.to_json, "password"
  end
end
```

Adapt the model and metadata schema to the application. Decide whether audit failure must roll back the protected operation or be made durable through an outbox; test the intended atomicity and recovery behavior, not callback implementation order.

### 27.9 Cross-feature integration review gate

Before accepting tests for these features, verify that:

1. The test uses the boundary that owns the behavior.
2. Application authorization and tenant rules are exercised, not stubbed away.
3. External services are replaced by deterministic adapters or provider test tooling.
4. Observable side effects are asserted without depending on implementation choreography.
5. Duplicate, failure, retry, revocation, and cleanup paths are covered where applicable.
6. Parallel examples do not share cache keys, blobs, files, mail deliveries, or event IDs.
7. Secrets and unnecessary personal data are absent from fixtures, logs, assertion diffs, and test output.

## 28. Test-suite architecture, scale, and CI engineering

This section describes how to organize and operate a growing Minitest suite. It is a framework-specific reference: use the test runner and parallelization model actually configured by the consuming application. Confirm exact behavior against the application's Ruby, Minitest, Rails, database, and CI versions.

### 28.1 Organize tests by behavior and framework boundary

Use a predictable structure that makes it easy to locate tests for a class or workflow. Rails applications commonly keep model, controller/integration, job, mailer, and system tests in their conventional locations; plain Ruby applications may organize tests by domain or source directory. Preserve established repository conventions unless there is a concrete navigation problem.

- Keep a test class focused on a cohesive public contract.
- Keep helpers small and explicit; avoid class variables and global mutable state.
- Keep Rails environment loading separate from pure Ruby test boot when the project supports both.
- Keep optional plugins and custom reporters explicit in the test bootstrap.
- Do not create a home-grown test runner solely to avoid learning Minitest's filters and options.

### 28.2 Reuse test contracts without obscuring assertions

Minitest does not require a shared-example DSL to reuse behavior. For reusable contracts, use a small test module or a base test class only when the shared assertions remain readable and subclasses provide clear inputs. Avoid deep inheritance trees and helper methods that hide the actual expectation.

```ruby
module PaginatedCollectionContract
  def test_returns_the_requested_page
    result = @collection_class.new(@records, page: 2, per_page: 2).call

    assert_equal @records.slice(2, 2), result
  end

  def test_returns_empty_collection_beyond_last_page
    result = @collection_class.new(@records, page: 99, per_page: 2).call

    assert_empty result
  end
end

class RecentOrdersTest < Minitest::Test
  include PaginatedCollectionContract

  def setup
    @collection_class = RecentOrders
    @records = create_list(:order, 5)
  end
end
```

This is a pattern, not a requirement to use modules for every repeated assertion. The application must load FactoryBot/Rails helpers if it uses `create_list`. Prefer explicit contract tests over meta-programming that dynamically defines dozens of test methods with unclear names.

### 28.3 Test support modules and setup boundaries

Put reusable support in clearly named helpers or modules. Keep setup data close to the test that uses it. Avoid an oversized `test_helper.rb` that eagerly loads every dependency, creates records, mutates environment variables, or configures external services for all tests.

```ruby
module JsonResponseAssertions
  def assert_json_response(expected_status: 200)
    assert_equal expected_status, response.status
    assert_match(/application\/json/, response.media_type)
    JSON.parse(response.body)
  end
end

class Api::ProjectsTest < ActionDispatch::IntegrationTest
  include JsonResponseAssertions

  test "returns the project representation" do
    project = projects(:one)
    get api_project_path(project)

    body = assert_json_response
    assert_equal project.id, body.fetch("id")
  end
end
```

The example assumes Rails integration-test helpers, a `response` object, and the relevant fixture/route. Keep helper names explicit about assertion side effects and returned values. A helper should not silently perform network requests or add database rows.

### 28.4 Parallel execution and test isolation

Minitest can run methods in randomized order and provides parallel execution facilities; Rails also provides process- or thread-based parallel test execution. These are distinct layers. Choose one deliberate runner strategy and understand whether workers share a process, use separate processes, or use separate databases.

For Rails Minitest suites, Rails' `parallelize` configuration can use process or thread workers. Process-based Rails parallelization creates worker-specific test databases. Thread-based runs share a process and require thread-safe test/application code. Configure the worker count for local and CI resources instead of assuming more workers always improve runtime.

For plain Minitest, `parallelize_me!` enables the class to use the configured Minitest parallel executor. It is not a substitute for isolating external state. Check the installed Minitest version and its executor configuration before enabling it.

Before parallel execution, isolate:

- fixed database rows and unique values;
- temp files, upload paths, and filesystem directories;
- Redis/cache/queue/search keys;
- ports, browser sessions, and local servers;
- environment variables, global stubs, and mutable constants;
- external accounts, buckets, and provider-side resources.

Use worker/run-specific namespaces and per-worker databases where supported. Never let workers truncate or clean shared resources that another worker is using. Tests that cannot be made isolated should run in an explicitly serialized group with a documented reason, not silently disable parallelism for the entire suite.

For a deterministic reproduction, preserve both the random seed and the worker count. With Rails process parallelization, preserve the Rails/Minitest seed and `PARALLEL_WORKERS` value. If using work stealing or a dynamic sharder, capture the worker assignment as well because the distribution can change.

### 28.5 Database cleanup and transactional strategy

Rails tests normally run within a transaction that is rolled back after the test. Keep this default whenever it correctly models the behavior being tested. It provides isolation with less cleanup cost than truncating tables after every test.

Disable transactional tests only for the narrow test that genuinely needs committed writes visible to an independent connection or concurrent transaction. When doing so:

1. Scope the setting to the smallest test class/group.
2. Make every created row and external resource discoverable for cleanup.
3. Clean up in a guaranteed teardown/ensure path.
4. Verify cleanup is not shared across workers.
5. Cover multi-database, shard, and replica behavior explicitly when relevant.
6. Never assume a transaction on one connection rolls back writes made through another connection.

DatabaseCleaner can be appropriate for specific combinations of ORM, adapters, or non-transactional integration tests, but do not add it automatically to a Rails application that already has a reliable transactional test setup. Use the adapter-specific gem and follow the installed version's strategy documentation. Prefer transaction by default and reserve truncation/deletion for cases that require it.

### 28.6 Profile runtime before changing test design

Measure the whole command and locate expensive test classes before optimizing. Separate application boot, test setup, database work, browser/system tests, and network-bound test doubles where possible. Minitest reports test results and duration, and the Rails/Minitest runner supports a `--profile` option for the slowest test cases. Use a profiler or project-approved reporter for deeper analysis rather than adding ad hoc timing assertions to tests.

Useful focused commands include:

```sh
bin/rails test test/models/project_test.rb
bin/rails test test/integration/projects_test.rb:42
bundle exec ruby -Itest test/lib/price_calculator_test.rb
```

The Rails line-number form and plain Ruby invocation depend on the project's test task and load paths. Use the command exposed by the repository's Rakefile or binstubs. Run the full suite after local profiling or optimization.

Look for repeated expensive factory creation, large fixture graphs, unnecessary Rails boot for pure Ruby tests, slow setup hooks, accidental network access, and redundant full-browser workflows. Do not optimize by deleting meaningful assertions, downgrading integration tests to mocks, skipping slow cases, or weakening edge-case coverage.

### 28.7 CI selection, sharding, and result reporting

Use layered test execution:

- Local feedback: run one test method/file and then the related folder.
- Pull request gate: run all required fast, integration, security, and system tests for the application.
- Scheduled/release gate: run the full suite, supported Ruby/Rails matrix, parallel stress checks where useful, and expensive quality checks.

CI shards must cover every required test exactly once unless overlap is intentional. Give each shard isolated database and external-service resources. Aggregate results so a missing/failed shard cannot be interpreted as a successful suite. Preserve seed, worker count, shard identity, Ruby/Rails/Minitest versions, database version, and full command in artifacts.

Changed-file selection is a feedback optimization, not a replacement for full required CI. Shared helpers, fixtures, factories, schemas, initializers, and dependencies can affect tests outside the modified file's directory. When impact is unclear, run the broader suite.

Use Minitest name filters and the Rails test task to narrow local execution, but confirm argument syntax from the installed version. Typical examples are:

```sh
bin/rails test test/models/project_test.rb
bin/rails test test/models/project_test.rb:42
bin/rails test test/models/project_test.rb --name /authorization/
bin/rails test --profile 20
```

The `--name` filter and `--profile` option are provided by the Minitest/Rails test runner; confirm the exact options supported by the version in the application's lockfile. Plain Minitest invocation and custom Rake tasks may pass arguments differently. Always preserve the seed and worker count when reproducing a random-order or parallel failure.

### 28.8 Upgrade and compatibility testing

Treat Ruby, Rails, Minitest, database adapters, browser drivers, and test plugins as one compatibility surface.

1. Read release notes and supported Ruby/Rails version constraints.
2. Update and lock dependencies deliberately.
3. Run the test bootstrap and a small representative test before the complete suite.
4. Run the full suite with randomized ordering and the normal CI worker settings.
5. Check deprecated APIs, changed assertion behavior, test-task changes, thread/process behavior, and fixture/transaction defaults.
6. Run integration and system tests affected by Rails or browser-driver changes.
7. Report failures separately as upgrade regressions, existing defects, or known flakes with reproducible evidence.

Do not infer Minitest's version from the Ruby version alone. Confirm the bundled or separately resolved Minitest version in the target application's lockfile and validate optional plugins against it.

### 28.9 Suite architecture review gate

A growing Minitest suite is ready to scale when:

- test folders/classes have clear behavioral ownership;
- reused contracts remain readable and do not hide assertions;
- shared support is explicit and has no uncontrolled global side effects;
- random-order failures can be reproduced using the reported seed;
- parallel workers isolate databases, files, caches, and external resources;
- transactional exceptions have guaranteed cleanup;
- slow tests are measured before being redesigned;
- CI shards cover the complete required test set and preserve evidence;
- selective execution never replaces required full-suite validation;
- dependency upgrades are checked against the locked Ruby/Rails/Minitest combination.

## 29. Testing distributable Ruby gems and reusable libraries

A Minitest suite for a gem should verify the public behavior that consumers receive after installation. Test through the documented `require` path and public entry points. Avoid requiring implementation files with `require_relative` in a way that bypasses the gem's entry point or packaged file list.

### 29.1 Test the documented public API

```ruby
# test/my_gem/parser_test.rb
require "minitest/autorun"
require "my_gem"

class MyGemParserTest < Minitest::Test
  def test_parse_returns_the_documented_value
    assert_equal %w[alpha beta], MyGem::Parser.parse("alpha,beta")
  end

  def test_parse_rejects_malformed_input
    error = assert_raises(MyGem::ParseError) do
      MyGem::Parser.parse("alpha,,beta")
    end

    assert_match(/empty field/, error.message)
  end
end
```

The class names and behaviors are illustrative. Replace them with the actual documented API; do not introduce public constants or exception classes only to satisfy a sample.

Where applicable, public contract coverage should include entry-point requires, method signatures, keyword arguments, return values, documented exceptions, defaults, configuration overrides, serialization/encoding, resource cleanup, and supported adapters. Keep assertions focused on behavior consumers can depend on, not private helper names or call choreography.

### 29.2 Verify loading in a clean process

For libraries with load-order requirements, optional adapters, global configuration, or process-level behavior, add a narrow subprocess test. A fresh process catches missing requires that an in-process test can hide because another test already loaded a dependency.

```ruby
require "open3"
require "rbconfig"

class MyGemLoadTest < Minitest::Test
  def test_public_entry_point_loads_in_a_fresh_process
    _stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      "-e",
      'require "my_gem"; abort unless defined?(MyGem::VERSION)'
    )

    assert status.success?, stderr
  end
end
```

Subprocess tests are slower and should be reserved for behavior that requires a fresh process. Keep commands deterministic and avoid inheriting accidental `RUBYLIB` paths from the checkout.

### 29.3 Reuse test contracts only for interchangeable implementations

If a gem supports several adapters or implementations of the same interface, create a small reusable test module or base contract. Include it in each implementation's test class and keep setup/cleanup explicit. A contract should verify only the required shared interface; optional capabilities need separate tests.

```ruby
module StorageAdapterContract
  def test_it_reads_a_value_written_for_a_key
    adapter = build_adapter
    adapter.write("customer:42", "active")

    assert_equal "active", adapter.read("customer:42")
  ensure
    adapter&.close if adapter&.respond_to?(:close)
  end
end

class MemoryAdapterTest < Minitest::Test
  include StorageAdapterContract

  def build_adapter
    MyGem::MemoryAdapter.new
  end
end
```

Do not use shared test code to hide different semantics or force adapters with different guarantees into one false contract. If the contract module is included by several classes, verify that each class provides its explicit factory/setup method.

### 29.4 Validate gem metadata and package contents

Source-tree tests do not prove that the built gem contains everything required at runtime. Build the gem, unpack it, inspect the artifact, and perform an isolated local install smoke test as a separate release-candidate check.

```sh
bundle exec rake test
 gem build my_gem.gemspec
 gem unpack my_gem-0.1.0.gem --target tmp/unpacked
```

Use the actual artifact filename emitted by RubyGems. Check that the package includes the documented entry points, implementation files, version constant, required templates/data, executables, and license/readme files. Review `required_ruby_version`, runtime dependencies, `require_paths`, and platform metadata. Development dependencies are not automatically runtime dependencies.

For the install smoke test, install the built artifact into a temporary gem home and require it from outside the repository. The following is a POSIX-shell pattern; replace the artifact filename and require path. Preserve normal gem paths for default gems and already-installed dependencies, but keep the checkout's `lib/` directory off the load path:

```sh
gem_file="$(pwd)/my_gem-0.1.0.gem"
tmp_root="$(mktemp -d)"
gem_home="$tmp_root/gems"
consumer_dir="$tmp_root/consumer"
mkdir -p "$gem_home" "$consumer_dir"
existing_gem_path="$(gem env path)"
(
  cd "$consumer_dir"
  GEM_HOME="$gem_home" GEM_PATH="$gem_home:$existing_gem_path" \
    gem install --local --install-dir "$gem_home" --no-document "$gem_file"
  GEM_HOME="$gem_home" GEM_PATH="$gem_home:$existing_gem_path" RUBYLIB="" \
    ruby -e 'require "my_gem"; abort unless defined?(MyGem::VERSION)'
)
```

Do not publish the gem as part of an ordinary test task. This is a local validation of the release artifact.

### 29.5 Keep public compatibility tests intentional

Test documented guarantees such as method signatures, keyword behavior, return values, exception classes, configuration options, serialization formats, and deprecation paths. Do not lock private implementation details into the compatibility contract. When a deprecated feature remains supported for a transition period, test the behavior and warning; when removing it, update the contract in the appropriate major release.

## 30. Testing Rails engines and mountable components

A Rails engine must be tested as both a Ruby gem and a Rails component mounted in a host application. Rails' engine guide uses a small dummy application that mounts the engine. Generated repositories commonly place this app at `test/dummy`; RSpec-based repositories may use a different configured path. Preserve the repository's generated and documented boot conventions.

### 30.1 Separate engine-local tests from mounted-host tests

Use distinct layers:

1. Plain Ruby unit tests for services, value objects, configuration, and other code that does not require Rails boot.
2. Engine Rails tests for models, controllers, jobs, mailers, routes, and migrations booted in the dummy application.
3. Mounted-host integration tests for the engine's mount prefix, route behavior, host middleware/configuration, and host-provided integration points.
4. A minimal consumer fixture app for compatibility-critical integrations that cannot be represented by the dummy app's defaults.

A controller or model test does not prove the engine is mountable. At least one integration test should boot the host/dummy app and make a request through the configured mount point.

### 30.2 Test namespace and route isolation

Where the engine promises namespace isolation, test the public behavior of namespaced constants, routes/helpers, URL generation, table naming, translations, and assets as relevant. Assert against documented behavior rather than Rails internal implementation details. Include a host route with a potentially colliding name when collision prevention is an important engine guarantee.

### 30.3 Test the mounted engine through Rails integration tests

The dummy/host application's routes must mount the engine. The following example assumes the test helper boots that application and that the engine defines the shown route:

```ruby
# test/integration/mounted_catalog_test.rb
require "test_helper"

class MountedCatalogTest < ActionDispatch::IntegrationTest
  test "serves products through the configured mount point" do
    get "/catalog/products"

    assert_response :success
    assert_equal "text/html", response.media_type
  end
end
```

Replace the path and media type with the engine's documented contract. When a 200 response could still be an empty or incorrect page, assert a stable rendered marker or expected response payload as well.

### 30.4 Test migrations against the dummy application's database

Prepare the test database using the engine's normal development/test workflow and test the resulting model behavior, constraints, indexes, foreign keys, and namespaced table conventions that form part of the engine's supported contract. If consumers must install/copy migrations, test that documented installation path in a small host fixture.

Do not assert terminal output from Rails migration generators. Verify the schema and observable persistence behavior after migrations have run.

### 30.5 Test host integration contracts

When the engine depends on host authentication, authorization, middleware, routes, configuration, callbacks, or host-provided models, make those assumptions explicit in tests. Cover missing/invalid configuration, mount-prefix-aware links, authorization, initializer/load-order behavior, and compatibility with supported Rails versions.

Use a deliberately minimal host fixture. Avoid cloning a production host application into the engine's test suite or coupling engine tests to one consumer's private schema.

### 30.6 Rails engine test review gate

A complete engine test plan covers public gem loading, dummy-app boot, actual mounting, namespace isolation when promised, migration-backed persistence, and significant host integration points. Keep setup deterministic and ensure the full mounted-host integration path is not replaced by isolated controller/model tests.

## 31. Gem, Ruby, and Rails compatibility matrices

Compatibility claims should map to tested combinations. State supported Ruby, Rails, and runtime-dependency boundaries, then select a matrix that covers meaningful minimum and current supported versions. Do not enumerate combinations that the gem does not claim to support.

### 31.1 Exercise the important dependency boundaries

Select combinations that cover the minimum and current supported Ruby versions, minimum and newest supported Rails versions for engines, minimum supported versions of critical runtime dependencies, and supported database/platform variants. Keep the matrix aligned with the published support policy and exclude genuinely incompatible combinations explicitly.

A test against only the newest dependencies does not prove that lower bounds resolve and work. A test against only the minimum versions does not prove current compatibility either.

### 31.2 Use Appraisal or a CI matrix when dependency sets multiply

Appraisal provides named dependency sets and runs the project's normal test command under each set. An illustrative `Appraisals` file looks like this (the placeholder versions must be replaced with versions in the project's actual support policy):

```ruby
appraise "rails-minimum-supported" do
  gem "rails", "<MINIMUM_SUPPORTED_RAILS_VERSION>"
end

appraise "rails-current-supported" do
  gem "rails", "<CURRENT_SUPPORTED_RAILS_VERSION>"
end
```

These placeholder strings are not installable versions. Do not copy them unchanged. Typical commands are:

```sh
bundle exec appraisal install
bundle exec appraisal list
bundle exec appraisal rails-minimum-supported rake test
bundle exec appraisal rails-current-supported rake test
```

A small library with one dependency set may be clearer with a straightforward CI version matrix; Appraisal is optional, not a requirement. Keep generated dependency files and lockfile policy consistent with the project's reproducibility requirements.

### 31.3 Tie support claims to CI evidence

A published support combination should map to a passing CI job or a documented exclusion. When the support floor changes, update `required_ruby_version`, gemspec dependency constraints, CI matrices, docs, and deprecation/removal tests together. Do not treat “the gem installed” as proof that the gem's behavior works on that runtime.

### 31.4 Compatibility and release-candidate review gate

Before accepting a release candidate, verify that the normal Minitest suite passes for the supported dependency sets, the gem artifact builds and installs locally, a clean external process can require the installed package, runtime dependencies and Ruby requirements match actual code, engine integration tests boot and mount the dummy/host application, and matrix exclusions are documented. A passing source-tree suite alone is not adequate release evidence for a distributable gem.

## 32. Consumer contracts, API compatibility, and release verification

### 32.1 Reusable consumer contracts

Test the public API from a consumer's point of view. Contract modules are useful when multiple adapters or implementations promise the same behavior. Keep shared assertions limited to the common documented contract; put adapter-specific behavior in the concrete test class.

```ruby
module ParseableDocumentContract
  def test_parses_valid_document
    result = @adapter.parse('{"enabled":true}')

    assert_equal({ "enabled" => true }, result)
  end

  def test_rejects_invalid_document_with_documented_error
    assert_raises(DocumentAdapter::ParseError) do
      @adapter.parse("{")
    end
  end
end

class JsonDocumentAdapterTest < Minitest::Test
  include ParseableDocumentContract

  def setup
    @adapter = JsonDocumentAdapter.new
  end
end
```

Do not create a contract module merely to share a few incidental assertions. Contract tests should express stable consumer promises.

### 32.2 Backward compatibility and deprecations

Cover documented method signatures, defaults, return types/shapes, exceptions, configuration behavior, and supported serialized formats. If a method is deprecated, test both the warning contract and the still-supported behavior during the deprecation window. Do not make a test pass by suppressing all warnings globally.

When a change is intentionally breaking, update the compatibility contract and release notes together. Avoid tests of private method names or internal object layouts as a substitute for public compatibility.

### 32.3 Serialization and historical schemas

Keep representative fixtures for payload versions that the application or library promises to read. Test required fields, types, null handling, enum values, unknown fields, and round-trip behavior where round trips are part of the contract.

```ruby
class EventSerializerTest < Minitest::Test
  def test_loads_previous_supported_payload
    payload = JSON.parse(file_fixture("event-v1.json").read)

    event = EventSerializer.load(payload)

    assert_equal "invoice.paid", event.type
    assert_equal "inv_123", event.invoice_id
  end
end
```

A fixture update can change the compatibility contract. Review it deliberately; do not automatically rewrite historical fixtures when serialization output changes.

### 32.4 Database adapter contracts

For libraries supporting multiple database engines/adapters, run the same externally visible persistence contract against every supported adapter/version. Cover only promised semantics, such as transaction rollback, uniqueness, foreign keys, null behavior, locking, JSON fields, and migration behavior. Use a real database integration job when an in-memory adapter cannot faithfully model production behavior.

Keep fast unit tests separate from adapter-backed integration tests. Do not weaken a contract assertion to conceal a real adapter difference; document intentional differences and test them explicitly.

### 32.5 Plugins and optional dependencies

Test extension points through their public registration and invocation APIs. Cover dependency absent, dependency present, unsupported version, missing capability, duplicate registration, and plugin failure when relevant. Use a clean subprocess or isolated bundle to prove that an optional dependency is truly optional; the developer's global gem installation must not leak into the test.

Where the library promises a friendly configuration error, assert that error and its useful message rather than accepting an incidental `LoadError` or `NoMethodError`.

### 32.6 Release-candidate verification

A release test should exercise the artifact consumers install:

1. Build the gem/package.
2. Inspect metadata and included files.
3. Install into a clean temporary consumer project or isolated bundle.
4. Require documented entry points in a fresh Ruby process.
5. Run a minimal consumer contract against the installed artifact.
6. Run supported Ruby/dependency and database-adapter matrix jobs.
7. Verify that development-only files and dependencies are not accidentally required at runtime.

Passing tests from the repository checkout alone does not establish that the packaged artifact is correct.

### 32.7 Compatibility review checklist

- [ ] Tests assert documented public behavior.
- [ ] Historical payload fixtures remain intentional and reviewed.
- [ ] Optional dependency absence and presence are covered.
- [ ] Supported database adapters are exercised where applicable.
- [ ] Release verification installs and tests the built artifact.
- [ ] Breaking changes are documented and versioned intentionally.

## 33. Advanced Active Record behavior and lifecycle testing

Test application behavior through Active Record's public operations. Assert database state when persistence is the claim, and keep framework internals out of expectations. Verify exact APIs against the Rails and Minitest versions in the consuming application's lockfile.

### 33.1 Callback behavior and transaction boundaries

Exercise callbacks through `save`, `update`, `destroy`, and transaction behavior. Cover conditional execution, aborts, commit, and rollback. An external side effect must not be asserted merely because an `after_save` callback ran; test the intended committed effect at the correct boundary.

```ruby
class OrderLifecycleTest < ActiveSupport::TestCase
  test 'enqueues fulfillment for a committed paid order' do
    assert_enqueued_with(job: FulfillOrderJob) do
      Order.create!(status: :paid)
    end
  end
end
```

- Distinguish `after_save` from `after_commit` and `after_rollback`.
- Verify rolled-back writes do not trigger irreversible external effects.
- Assert both operation result and persisted state for aborted callbacks.
- Avoid asserting private callback methods or the complete callback chain.

### 33.2 Validation contexts and conditional validations

Test default validation behavior and each supported context. Verify invalid records are not persisted and assert error attributes/messages only where they form part of the application contract.

```ruby
class UserValidationTest < ActiveSupport::TestCase
  test 'requires verification in publish context' do
    user = User.new(verified_at: nil)

    assert_not user.valid?(:publish)
    assert_includes user.errors.attribute_names, :verified_at
  end
end
```

Do not mechanically retest every built-in validator. Focus on custom conditions, context selection, and persistence paths that intentionally bypass model validations. Database constraints need separate tests.

### 33.3 Dirty tracking and persisted state

Test dirty-tracking behavior at the phase where it is used. Before-save APIs and after-save APIs answer different questions; use public methods supported by the locked Rails version. Reload the record when the assertion concerns database state.

```ruby
class ArticleDirtyTrackingTest < ActiveSupport::TestCase
  test 'retains the persisted title transition' do
    article = articles(:draft)
    article.update!(title: 'Published')

    assert_equal ['Draft', 'Published'], article.saved_change_to_title
  end
end
```

Avoid testing internal attribute-set objects or instance variables.

### 33.4 Nested attributes and autosave

Cover nested child creation/update, invalid child behavior, `_destroy` handling, rejected nested IDs, and parent/child transaction consistency. Include authorization tests when request input supplies associated record IDs.

```ruby
class InvoiceNestedAttributesTest < ActiveSupport::TestCase
  test 'does not persist invoice with invalid nested line item' do
    invoice = Invoice.new(line_items_attributes: [
      { description: '', quantity: 1 }
    ])

    assert_no_difference('Invoice.count') do
      assert_not invoice.save
    end
  end
end
```

Do not assume omitting `autosave` and setting `autosave: false` are equivalent; test the actual behavior required by the model contract.

### 33.5 STI, polymorphic associations, and delegated types

Cover subtype creation, inherited behavior/scopes, association resolution, type identity, and invalid type handling where untrusted input can influence a discriminator. Protect persisted type names during class renames with compatibility tests and migration coverage.

### 33.6 Scopes and relation composition

Create records that exercise inclusion/exclusion boundaries, tenant boundaries, soft-deleted rows, and ordering. Assert returned records and relation behavior. Avoid brittle SQL text assertions unless SQL shape is an explicit performance/adapter contract.

### 33.7 Enums and custom attribute types

For enums, test accepted values, predicates, transitions, invalid assignments, query behavior, and persisted representation when compatibility depends on it. For custom types, test casting, serialization, deserialization, equality/change detection, nils, malformed values, and database round trips.

Use fast unit tests for custom type behavior and a smaller Active Record integration test proving the model uses the type correctly.

### 33.8 Serialization and custom coders

Test round trips, legacy payloads, nil/empty values, malformed input, and deterministic output where serialized data is externally consumed. Keep representative historical fixtures when data survives deployments; current-version round trips alone do not prove backward compatibility.

### 33.9 Counter caches, touch, and association callbacks

Verify counter values after create, destroy, reassignment, and any supported repair operation. Freeze time for `touch` assertions and verify timestamp propagation. Do not expect validations to run for `touch`; test its documented callback behavior separately. Exercise association callbacks through collection operations, including abort behavior where relevant.

### 33.10 Soft deletion and restoration

Test logical visibility, explicit inclusion of deleted rows, restore authorization, uniqueness among active/deleted rows, dependent behavior, audit history, and repeated delete/restore behavior. Assert both query visibility and persisted deletion markers/timestamps.

### Minitest review checklist

- Does the test invoke the public Active Record operation?
- Does it assert reloaded/persisted state when appropriate?
- Are commit, rollback, and callback timing distinguished?
- Are parent and nested child outcomes tested together?
- Are custom type and serialization round trips covered?
- Are soft-delete and tenant scopes checked for leakage?

### References

- [Active Record Callbacks — Rails Guides](https://guides.rubyonrails.org/active_record_callbacks.html)
- [Active Record Validations — Rails Guides](https://guides.rubyonrails.org/active_record_validations.html)
- [Active Record Associations — Rails Guides](https://guides.rubyonrails.org/association_basics.html)
- [Active Record AutosaveAssociation API](https://api.rubyonrails.org/classes/ActiveRecord/AutosaveAssociation.html)
- [Active Record Attribute Methods API](https://api.rubyonrails.org/classes/ActiveRecord/AttributeMethods.html)
- [Active Model Type API](https://api.rubyonrails.org/classes/ActiveModel/Type.html)
- [Active Record Enum API](https://api.rubyonrails.org/classes/ActiveRecord/Enum.html)

## 34. Advanced Rails controller, request, and response testing

Treat controller behavior as an HTTP contract. Prefer `ActionDispatch::IntegrationTest` for routing, middleware, authentication, parameter parsing, rendering, headers, and response behavior that crosses Rails components. Use controller tests only for a deliberately narrow controller boundary. Test extracted policy/serializer objects independently, then retain request-level coverage proving Rails wires them correctly. Confirm helper signatures and response APIs against the consuming application's Rails/Minitest lockfile.

### 34.1 Strong Parameters and nested parameter security

Send realistic requests containing permitted fields, unknown fields, protected attributes, malformed nested values, missing required roots, and nested IDs from another parent/tenant. Assert both the HTTP response and persisted state. A 4xx response by itself does not prove that no partial mutation happened.

```ruby
class ProjectsSecurityTest < ActionDispatch::IntegrationTest
  test 'does not permit clients to assign privileged attributes' do
    project = projects(:active)
    other_user = users(:other)

    patch project_url(project), params: {
      project: { name: 'Renamed', archived: true, owner_id: other_user.id }
    }

    assert_response :success
    assert_equal 'Renamed', project.reload.name
    assert_not project.archived?
    assert_not_equal other_user.id, project.owner_id
  end
end
```

Test the configured handling of missing/invalid required parameters and unpermitted parameters. Do not call private parameter helper methods directly. Verify `require`/`permit`/`expect` behavior for the Rails version actually installed.

### 34.2 Controller callbacks, filters, and authorization ordering

Exercise callbacks through requests: authenticated/unauthenticated paths, authorization failures, callback action constraints, skipped callbacks, and short-circuit responses. Verify unauthorized requests do not mutate records or enqueue side effects. Where ordering is security-sensitive, assert the observable outcome rather than inspecting the callback chain.

```ruby
class AdminReportsTest < ActionDispatch::IntegrationTest
  test 'rejects a member without creating a report' do
    sign_in users(:member)

    assert_no_difference('Report.count') do
      post admin_reports_url
    end
    assert_response :forbidden
  end
end
```

### 34.3 Request lifecycle, routing, and middleware

Test route recognition, method constraints, parameter decoding, host/protocol constraints, and custom middleware at the narrowest boundary that includes the component. A middleware unit test can call `call(env)` directly; add a request/integration test to prove it is installed and ordered correctly. Cover request IDs, trusted proxy/IP handling, host authorization, and exception middleware only where the application relies on custom behavior.

Do not assert the complete middleware stack because defaults vary by Rails version and app mode. Assert custom middleware's observable contract and required relative ordering. For mounted engines, include mount-prefix behavior when it affects externally visible paths.

### 34.4 Content negotiation, MIME types, and format fallbacks

Send realistic `Accept` and `Content-Type` headers. Cover supported representations, unsupported media types, malformed bodies, format-specific serializers/templates, and documented fallback or `406 Not Acceptable` behavior. Assert response `Content-Type` separately from the request format, and parse the response as a client would.

```ruby
class EventsApiTest < ActionDispatch::IntegrationTest
  test 'returns JSON when JSON is requested' do
    get events_url, headers: { 'Accept' => 'application/json' }

    assert_response :success
    assert_equal 'application/json', response.media_type
    assert_includes response.parsed_body, 'data'
  end
end
```

For custom MIME types, test registration/encoder behavior at the integration boundary. Avoid asserting incidental whitespace or JSON key order unless exact bytes are the contract.

### 34.5 HTTP caching, ETags, and conditional requests

Test `ETag`, `Last-Modified`, `Cache-Control`, `Vary`, and conditional `If-None-Match`/`If-Modified-Since` behavior where applicable. Assert a fresh representation has the expected body and a matching validator yields `304 Not Modified` with no representation body. Change the resource and prove the validator is invalidated. Include private/no-store and tenant/authorization isolation for sensitive representations.

Avoid hard-coding generated ETag values unless the application owns a stable format. Freeze time for timestamp validators; do not use sleeps. Include associated data in invalidation tests when it affects the rendered representation.

### 34.6 Streaming, file delivery, and large responses

For `send_data`, `send_file`, and streamed responses, assert status, content type, disposition, filename, security/cache headers, and content contract. Test authorization before delivery, missing files, cleanup/close behavior, and bounded-memory behavior where required. Use temporary files and deterministic fixtures.

A normal integration test may buffer or consume a response body; it cannot prove incremental delivery through the production server/proxy. Test stream lifecycle at a focused boundary and use a deployment smoke test for buffering behavior when necessary. Do not claim true streaming merely because a controller invoked a streaming API.

### 34.7 Exception handling and HTTP error mapping

Cover deliberate mappings for not found, unauthorized/forbidden, invalid input, conflict, rate limiting, and unexpected failures. Assert stable status and error schema/code, and ensure production responses do not expose stack traces, SQL, secrets, or internal exception messages. Test logging/notification separately with redaction assertions. Use production-like exception configuration because test mode may re-raise exceptions instead of rendering configured error responses.

Avoid broad `StandardError` expectations and private rescue-method assertions. Unknown failures should remain visible to error monitoring.

### 34.8 API versioning and backward compatibility

For URL-, header-, or media-type-versioned APIs, test version selection, unsupported versions, default-version policy, and route/serializer isolation. Retain representative consumer fixtures for each supported version. Assert compatibility for field names/types/nullability, status codes, pagination semantics, and error formats. Test deprecated fields through their announced deprecation window.

Prefer explicit contract assertions over snapshots of large responses. Snapshots may supplement but must not replace assertions for required fields and compatibility guarantees.

### 34.9 Pagination, sorting, and filtering contracts

Create datasets that expose empty results, page boundaries, final partial pages, invalid/out-of-range values, duplicate sort keys, null values, and stable tie-breakers. Assert records and documented metadata (`total`, `count`, next/previous links, or cursors). Cover filter composition, sort allowlists/directions, default ordering, and tenant/authorization scope preservation. Reject or safely normalize untrusted sort expressions; never interpolate raw client input into SQL.

For cursor pagination, test forward/backward traversal, equal-key ordering, relevant updates/deletions, and cursor tampering. Avoid SQL-string assertions unless query shape is a performance contract.

### 34.10 Idempotency and duplicate submissions

For endpoints that promise idempotency, test repeated requests with the same key/payload, same key with a different payload, missing/expired keys, concurrent duplicates, and retry after interruption/failure. Assert that the business side effect occurs once, replay behavior matches the documented contract, and keys are scoped to the correct actor/tenant/operation. Include database uniqueness/locking coverage; sequential request tests alone do not prove concurrency safety.

### Minitest review checklist

- Are protected and nested parameters tested through requests with persisted-state assertions?
- Are callbacks and middleware verified through observable outcomes?
- Are request format, response media type, and error mapping explicit?
- Are cache validators, conditional requests, and tenant isolation covered?
- Do streaming tests distinguish buffered test responses from real incremental delivery?
- Are version compatibility, pagination metadata, sort allowlists, and concurrent idempotency tested?

### References

- [Action Controller Overview — Strong Parameters and callbacks](https://guides.rubyonrails.org/action_controller_overview.html)
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html)
- [ActionDispatch::IntegrationTest API](https://api.rubyonrails.org/classes/ActionDispatch/IntegrationTest.html)
- [ActionDispatch::Response API](https://api.rubyonrails.org/classes/ActionDispatch/Response.html)
- [ActionController::Parameters API](https://api.rubyonrails.org/classes/ActionController/Parameters.html)
- [Using Rails for API-only Applications — middleware and controller modules](https://guides.rubyonrails.org/api_app.html)
- [Caching with Rails](https://guides.rubyonrails.org/caching_with_rails.html)
- [Action Controller Data Streaming API](https://api.rubyonrails.org/classes/ActionController/DataStreaming.html)

## 35. Advanced Rails system and browser testing

System tests exercise the application from a user's perspective in a real or headless browser. Rails system testing uses Capybara. Treat browser tests as a small, high-fidelity layer for critical journeys and JavaScript-dependent behavior; use model, service, and integration tests for most business rules and HTTP contracts. Confirm the Rails, Capybara, driver, and browser versions resolved by the consuming application's lockfile.

### 35.1 Choose the right browser-test boundary

Use a system test when the contract includes JavaScript execution, DOM updates, browser navigation, client-side validation, keyboard interaction, or a complete user journey across components. Use integration tests for status codes, headers, JSON, authorization, and server-side persistence. Avoid duplicating every integration test as a browser scenario.

```ruby
# test/system/checkout_test.rb
require "application_system_test_case"

class CheckoutTest < ApplicationSystemTestCase
  test "signed-in customer can place an order" do
    customer = users(:buyer)
    product = products(:notebook)

    sign_in customer
    visit product_path(product)
    click_button "Add to cart"
    click_link "Checkout"

    assert_current_path checkout_path
    assert_text "Notebook"
    click_button "Place order"

    assert_text "Order confirmed"
    assert_equal 1, customer.orders.count
  end
end
```

The fixture names, authentication helper, and UI labels are application-specific. Assert visible outcomes first; assert persistence when it is part of the journey's contract.

### 35.2 Driver selection and JavaScript coverage

Configure the system-test driver centrally in `ApplicationSystemTestCase`. Use the project's supported fast driver for ordinary tests and a JavaScript-capable browser driver for scenarios that need it. Rails' `driven_by` configuration is the normal integration point; exact driver names and options depend on the installed Rails/Capybara versions.

```ruby
# test/application_system_test_case.rb
require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]
end
```

Keep browser installation and startup in CI setup. Record browser and driver versions with failure artifacts. If the project supports more than one driver, split the suite deliberately rather than switching drivers unpredictably inside tests.

### 35.3 Synchronization: wait for conditions, not time

Capybara's selector assertions and finders synchronize with asynchronous page changes. Prefer condition-based assertions over fixed sleeps.

```ruby
click_button "Load results"
assert_selector "[data-testid='results'] li", count: 3
assert_text "Results loaded"
```

Avoid `sleep` and immediate DOM reads after triggering asynchronous work. If synchronization fails, identify the missing observable condition or application race. Increasing the global wait timeout can conceal defects and slow every failing example.

### 35.4 Stable selectors and accessible interactions

Prefer labels, roles, and accessible names. Use a stable `data-testid` hook only when no meaningful user-facing selector exists. Avoid generated IDs, styling classes, deeply nested CSS, and positional selectors.

```ruby
fill_in "Email address", with: "buyer@example.test"
click_button "Continue"
assert_selector "[role='alert']", text: "Email address is invalid"
```

Missing accessible names or labels should normally be fixed in the application, not worked around with brittle selectors.

### 35.5 Browser sessions and multi-user workflows

Use named Capybara sessions when two browser identities must interact independently. A second user needs a separate cookie/session context; changing the current user's database row is not equivalent.

```ruby
using_session(:buyer) do
  sign_in buyer
  visit order_path(order)
  assert_text "Pending"
end

using_session(:admin) do
  sign_in admin
  visit admin_order_path(order)
  click_button "Approve"
  assert_text "Approved"
end

using_session(:buyer) do
  visit order_path(order)
  assert_text "Approved"
end
```

Use this for approval, collaboration, messaging, and permission workflows. Assert both allowed and forbidden actions from each session.

### 35.6 File uploads and downloads

Use fixture files and interact through the upload control. Assert the visible result and attachment persistence where appropriate.

```ruby
attach_file "Profile photo", Rails.root.join("test/fixtures/files/avatar.png")
click_button "Save profile"
assert_text "Profile updated"
assert user.reload.avatar.attached?
```

Prefer request/integration tests for download headers and payload contracts. Browser download behavior is driver-specific; isolate it in a helper, verify filename/content, and clean temporary files even after failure. Do not rely on a shared global download directory.

### 35.7 Screenshots, browser logs, and diagnostics

Rails system tests provide screenshot helpers, including automatic failed-test screenshots in the standard setup. Use `take_screenshot` when a deliberate capture is useful and avoid duplicating built-in failure capture. Preserve the failing test name, URL, browser/driver versions, CI worker, and relevant server/browser logs. Screenshots are diagnostic evidence, not an assertion. Use synthetic data and ensure logs/screenshots do not expose secrets or personal information.

### 35.8 Accessibility and responsive behavior

Test keyboard navigation, focus behavior, accessible names, labels, error announcements, and dialog interactions on critical journeys. Automated accessibility scanners supplement, but do not replace, behavioral tests. Cover a small representative set of viewport sizes and assert meaningful visibility and interaction outcomes rather than brittle pixel coordinates.

### 35.9 Browser test data, transactions, and isolation

A browser-driven app server may run in a separate thread or process. Verify that the selected cleanup strategy exposes committed test data to that server and reliably removes it afterwards. Transactional fixtures may behave differently depending on the driver and configuration. Isolate browser sessions, records, ports, download directories, and other mutable state across parallel workers.

### 35.10 Flaky-test diagnosis and remediation

Classify failures as application defects, timing/race conditions, brittle selectors, data collisions, browser/driver incompatibility, infrastructure failures, or cleanup leaks. Re-run the exact test with the same seed and worker configuration; inspect screenshots, browser console, server logs, and driver output. Fix the root cause. Do not use retries or larger global timeouts as the default fix. If a bounded infrastructure retry is unavoidable, retain and report the first failure evidence.

### 35.11 Minitest system-test review checklist

- Is a full browser required, or can an integration test cover the contract?
- Does the test represent a critical journey or JavaScript-dependent interaction?
- Does it use accessible controls and condition-based Capybara assertions?
- Are driver/browser versions and CI setup explicit?
- Are multi-user sessions and database cleanup isolated?
- Are upload/download artifacts cleaned up?
- Are screenshots and logs useful without exposing secrets?
- Are flaky failures diagnosed instead of hidden by sleeps, retries, or global timeout inflation?

## 36. Advanced API and external-boundary contract testing

This section expands API and integration testing beyond controller examples. Separate application behavior, protocol/interface behavior, and transport behavior. Select the smallest test boundary that proves the contract, then add a smaller number of end-to-end integration checks for the mounted endpoint.

### 36.1. Three API testing layers

1. **Application:** domain rules, authorization, persistence, and orchestration. Test directly when behavior is independent of HTTP.
2. **Interface:** REST representations, GraphQL fields/resolvers/mutations, validation errors, and compatibility promises.
3. **Transport:** route, method, status, headers, authentication extraction, content negotiation, JSON encoding, and response parsing. Use `ActionDispatch::IntegrationTest` for the actual Rails stack.

A resolver test does not prove that the Rails route is mounted correctly. An integration test does not replace focused tests for domain rules.

### 36.2. JSON request and response contracts

Use Rails JSON request encoding and parsed responses where supported by the installed Rails version. Assert the public shape and meaningful values rather than incidental JSON formatting.

```ruby
require 'test_helper'

class ApiArticlesTest < ActionDispatch::IntegrationTest
  test 'creates an article through the JSON contract' do
    post '/api/articles',
         params: { article: { title: 'A precise contract' } },
         as: :json

    assert_response :created
    assert_equal 'application/json', response.media_type
    body = response.parsed_body
    assert body.key?('id')
    assert_equal 'A precise contract', body.fetch('title')
  end
end
```

Cover malformed JSON, missing fields, unknown attributes, invalid enum values, unsupported media types, empty bodies, and boundary-sized values. Assert stable error codes and documented error envelopes, not incidental exception text or JSON key order.

### 36.3. Representation and compatibility contracts

Treat response fields, nullability, enum values, timestamp formats, pagination metadata, and error shapes as public API. Test compatibility promises explicitly:

- Existing clients can still read required fields and documented defaults.
- New optional fields do not invalidate older request payloads.
- Deprecated fields remain until the published removal boundary.
- Enum expansion and unknown enum values follow the documented client behavior.
- Date/time values preserve expected timezone and precision.

Use snapshots only as review aids. Pair them with focused assertions for authorization filtering, sensitive fields, nullability, and error behavior. Normalize generated IDs/timestamps only when those values are not part of the contract.

### 36.4. GraphQL schema, execution, and transport

Execute representative queries and mutations against the schema to test field resolution, variables, authorization context, nullability, error paths, and side effects. Add a smaller Rails integration test proving that the HTTP endpoint parses the request, builds authenticated context, and returns the intended status and body.

```ruby
require 'test_helper'

class ApiSchemaTest < ActiveSupport::TestCase
  test 'does not expose another user private record' do
    user = users(:one)
    result = ApiSchema.execute(
      '{ account { privateNotes } }',
      context: { current_user: user }
    )

    assert_nil result.dig('data', 'account', 'privateNotes')
  end
end
```

Cover unauthenticated/unauthorized callers, invalid variables, validation errors, resolver failures, partial data plus errors, pagination limits, query depth/complexity limits when configured, and mutation idempotency when promised. Assert the GraphQL error contract rather than implementation-specific exception messages.

### 36.5. External HTTP integrations

Test request construction and response mapping with a strictly matched stub. WebMock can match method, URI, query, headers, and body. VCR can record/replay interactions when a cassette provides real value, but cassettes must be reviewed, sanitized, and stable.

```ruby
require 'test_helper'

class PartnerClientTest < ActiveSupport::TestCase
  test 'sends the expected request and maps the response' do
    stub_request(:post, 'https://partner.example.test/v1/events')
      .with(
        headers: { 'Content-Type' => 'application/json' },
        body: { event: 'created' }.to_json
      )
      .to_return(
        status: 201,
        headers: { 'Content-Type' => 'application/json' },
        body: { id: 'evt_123' }.to_json
      )

    result = PartnerClient.new.publish(event: 'created')

    assert_equal 'evt_123', result.id
    assert_requested :post, 'https://partner.example.test/v1/events', times: 1
  end
end
```

Test timeout, connection failure, 4xx/5xx mapping, rate limiting, `Retry-After`, retryable versus terminal errors, malformed JSON, unexpected content types, and oversized responses. Inject clocks/sleepers or retry policies so tests do not wait in real time. Prevent tests from reaching live third-party services.

### 36.6. Consumer-driven contracts and provider verification

Use consumer-driven contract tooling when independently deployed consumers and providers need an explicit compatibility agreement. A contract should identify the consumer, provider, interaction, request matchers, required response fields, and provider states. Verify provider states using controlled fixtures/factories and run provider verification before release.

A mocked client test or shared schema file alone is not provider verification. Keep contracts narrow and versioned. Avoid constraining irrelevant headers, ordering, generated identifiers, or fields the consumer does not use.

### 36.7. Webhook ingress: authenticity, replay, and lifecycle

Treat webhook endpoints as hostile public inputs. Test raw-body signature verification, timestamp tolerance, key rotation when supported, replay prevention, duplicate delivery, event ordering, tenant/account binding, unsupported event types, malformed payloads, and safe acknowledgement behavior.

```ruby
require 'test_helper'

class PartnerWebhookTest < ActionDispatch::IntegrationTest
  test 'rejects an invalid signature without recording an event' do
    assert_no_difference 'WebhookEvent.count' do
      post '/webhooks/partner',
           params: '{"id":"evt_1"}',
           headers: {
             'CONTENT_TYPE' => 'application/json',
             'X-Partner-Signature' => 'invalid'
           }
    end

    assert_response :unauthorized
  end
end
```

For valid deliveries, assert durable receipt/deduplication and the intended asynchronous handoff. Do not require downstream work to finish synchronously unless that is the endpoint contract. Verify repeated deliveries do not duplicate payments, emails, or state transitions.

### 36.8. WebSocket and Action Cable contracts

Test connection authentication and identifiers, rejected connections, channel subscription authorization, stream naming, received commands, and broadcast payload shape. Use the Action Cable test cases/helpers supported by the target Rails version. Test the producer-to-broadcast path where the application depends on it. Avoid timing sleeps and assertions about unrelated broadcast ordering.

### 36.9. Determinism, privacy, and network isolation

- Use synthetic credentials and scrub secrets from cassettes, snapshots, and failure output.
- Match only meaningful request attributes; avoid permissive host/path stubs.
- Disable outbound network access in tests unless a test explicitly opts into a controlled local service.
- Freeze/inject time for signature windows, expiry, and retry schedules.
- Assert correlation IDs by format/presence unless a deterministic value is part of the contract.
- Fail on unexpected outbound requests, not only missing expected requests.
- Preserve sanitized regression fixtures for real protocol defects.

### 36.10. Minitest review checklist

- [ ] Each test identifies application, interface, or transport contract.
- [ ] JSON tests exercise the mounted endpoint and parse the response.
- [ ] GraphQL tests cover schema execution and a representative HTTP path.
- [ ] External requests are strictly stubbed and cannot reach production.
- [ ] Retry and timeout tests use deterministic controls.
- [ ] Webhook tests cover signatures, replay, duplicates, and tenant binding.
- [ ] Action Cable tests cover connection and subscription authorization.
- [ ] Cassettes and fixtures contain no secrets or personal data.
- [ ] Compatibility tests protect documented promises without snapshotting incidental details.

### References

- [Rails Testing Guide — JSON requests and integration tests](https://guides.rubyonrails.org/testing.html)
- [ActionDispatch::IntegrationTest API](https://api.rubyonrails.org/classes/ActionDispatch/IntegrationTest.html)
- [GraphQL-Ruby — Integration Tests](https://graphql-ruby.org/guides/testing/integration_tests.html)
- [VCR](https://github.com/vcr/vcr)
- [WebMock](https://github.com/bblimke/webmock)
- [OWASP Webhook Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Webhook_Security_Cheat_Sheet.html)
- [Rails Action Cable Testing](https://guides.rubyonrails.org/testing.html#testing-action-cable)

## 37. Time, time zones, scheduling, and cache-expiration testing

Time-dependent behavior is a hidden input. Use deterministic clock control and test documented boundaries, not elapsed wall-clock time. Rails' `ActiveSupport::Testing::TimeHelpers` provides `travel_to`, `travel`, `freeze_time`, and `travel_back`; Rails test teardown restores time. Confirm helper availability and signatures against the application's Rails version.

### 37.1 Freeze time at meaningful boundaries

```ruby
require "test_helper"

class TrialTest < ActiveSupport::TestCase
  include ActiveSupport::Testing::TimeHelpers

  test "expires at the configured instant" do
    start = Time.zone.parse("2026-01-01 09:00:00")

    travel_to(start) do
      trial = Trial.create!(started_at: Time.current, duration: 7.days)
      travel 7.days
      assert_predicate trial.reload, :expired?
    end
  end
end
```

Prefer `Time.current` and `Date.current` for Rails application-time-zone semantics. Use `Time.now`/`Date.today` only when the system-clock contract itself is relevant. Avoid `sleep`; travel the clock. Make expiry semantics explicit (`<` versus `<=`) and test immediately before, exactly at, and immediately after the boundary.

### 37.2 Time zones, daylight-saving transitions, and calendar arithmetic

Separate absolute instants from local calendar values. Cover UTC persistence/serialization, configured-zone conversion, midnight boundaries, daylight-saving gaps/overlaps where relevant, month-end arithmetic, leap days, and business-day rules. Build values with `Time.zone.local` or `Time.zone.parse`; never depend on the CI host's local time zone. Assert both instant and local representation when both are contractual.

### 37.3 Scheduled jobs, reminders, and recurring work

Test scheduling decisions (run time, queue, arguments, idempotency key) separately from job execution. Cover missed intervals, duplicate triggers, daylight-saving changes, month-end behavior, and catch-up policy. Assert no enqueue before the due boundary and enqueue at the documented boundary. Execute the job in a separate test to verify effects; do not require a real scheduler process.

### 37.4 Cache expiry and time-based invalidation

Use a deterministic clock and the application's cache interface. Cover hits before expiry, refresh after expiry, explicit invalidation after writes, key versioning, tenant/user scoping, and stale-data policy. Assert public behavior; avoid coupling tests to internal cache-entry structures.

### 37.5 Token, session, and credential expiry

Cover validity immediately before expiry, exact-boundary expiry, expired credentials, revocation before expiry, refresh behavior, and one-time-use tokens. Verify through requests or the public verifier interface rather than testing only a private timestamp comparison. Keep clock control local and ensure teardown restores real time.

### 37.6 Precision, database adapters, and serialization

Adapters can round or truncate fractional seconds differently. Use explicit precision when contractual and test each supported adapter. Rails time helpers zero microseconds by default unless `with_usec: true`; retain the default unless fractional precision matters. Compare normalized instants or documented serialized formats rather than host-dependent strings.

### 37.7 Minitest review checklist

- [ ] Clock is controlled at a named, deterministic instant.
- [ ] Before/at/after boundary cases are covered.
- [ ] UTC and application-zone semantics are distinguished.
- [ ] DST, leap-day, month-end, and calendar behavior are tested where relevant.
- [ ] No `sleep` is used for timing control.
- [ ] Scheduling, job effects, cache expiry, and invalidation are tested at their public boundaries.
- [ ] Clock stubs are scoped and cannot leak into other tests.
- [ ] Precision assumptions match supported database adapters.

**References:** [ActiveSupport::Testing::TimeHelpers](https://api.rubyonrails.org/classes/ActiveSupport/Testing/TimeHelpers.html), [Rails Time Zone API](https://api.rubyonrails.org/classes/ActiveSupport/TimeZone.html), [Rails Caching Guide](https://guides.rubyonrails.org/caching_with_rails.html).

## 38. Observability and operational-behavior testing

Test observability as an application contract. Prefer assertions about structured fields and event semantics over brittle complete log lines or vendor-specific dashboard behavior.

### 38.1 Structured logs and redaction

- Inject a logger backed by `StringIO` or a test sink; avoid writing to shared test logs.
- Assert stable event names, severity, correlation identifiers, and safe domain context.
- Verify passwords, tokens, cookies, authorization headers, payment data, and sensitive personal data never appear.
- Avoid exact timestamp/backtrace assertions unless those formats are explicitly part of the contract.

```ruby
class PaymentLoggerTest < ActiveSupport::TestCase
  test 'logs a safe failure event' do
    io = StringIO.new
    logger = ActiveSupport::Logger.new(io)

    PaymentLogger.new(logger: logger).failed(payment_id: 'pay_123', token: 'secret')

    assert_includes io.string, 'payment.failed'
    assert_includes io.string, 'pay_123'
    refute_includes io.string, 'secret'
  end
end
```

### 38.2 Notifications and instrumentation

- Subscribe to the exact event and unsubscribe in `ensure` or use a scoped subscription API available in the locked Rails version.
- Assert event name and payload fields; test both success and failure behavior where meaningful.
- Do not assert exact elapsed time. Use monotonic timing for duration measurements and broad bounds only when required.
- Keep subscribers isolated so parallel tests do not observe one another's events.

```ruby
class InvoiceInstrumentationTest < ActiveSupport::TestCase
  test 'publishes invoice identifier' do
    events = []
    callback = ->(*args) { events << ActiveSupport::Notifications::Event.new(*args) }

    ActiveSupport::Notifications.subscribed(callback, 'invoice.issue') do
      InvoiceIssuer.new.call(invoice_id: 42)
    end

    assert_equal ['invoice.issue'], events.map(&:name)
    assert_equal 42, events.first.payload[:invoice_id]
  end
end
```

### 38.3 Metrics and distributed tracing

- Assert counters, gauges, and histogram observations according to their intended semantics.
- Verify retry counting policy and prevent accidental double counting.
- Keep metric labels low-cardinality; never label by raw user ID, email, arbitrary URL, or exception message.
- Verify trace/correlation context crosses service, job, and outbound HTTP boundaries using injected adapters.
- Assert context continuity/parentage, not random generated trace IDs.

### 38.4 Error reporting

- Test reported exception, severity, handled flag, source, and safe context.
- Test whether the caller receives a value, `nil`/fallback, or a re-raised exception; reporting and control flow are separate contracts.
- Avoid duplicate reports as errors cross layers.
- Test subscriber registration and cleanup; subscriber failures should follow an explicit fail-open/fail-closed policy.

### 38.5 Audit records

- Assert actor, action, target, tenant, outcome, timestamp, and correlation metadata.
- Verify security-sensitive changes and authorization failures produce the required audit record.
- Verify failed/rolled-back domain changes follow the chosen atomicity or outbox policy.
- Do not substitute ephemeral diagnostic logs for durable audit records.

### 38.6 Health checks and operational failures

- Test liveness separately from readiness; only readiness should depend on required downstream services.
- Assert status and minimal response content without exposing credentials, topology, or exception details.
- Simulate database/cache/queue outages only for dependencies the endpoint claims to check; verify bounded timeouts.
- Test logger, metrics, tracing, and error-reporting backend outages. Assert business behavior remains correct where observability is designed to fail open.

### 38.7 Minitest observability review checklist

- [ ] Logger output is isolated and sensitive fields are redacted.
- [ ] Notification subscriptions are removed even when assertions fail.
- [ ] Metric semantics and label cardinality are verified.
- [ ] Trace propagation is checked without hard-coded trace IDs.
- [ ] Error reporting and exception propagation are tested separately.
- [ ] Audit records are durable and transactionally consistent.
- [ ] Liveness/readiness and dependency timeout contracts are explicit.
- [ ] Observability backend outages follow documented policy.

### References

- [Active Support Instrumentation Guide](https://guides.rubyonrails.org/active_support_instrumentation.html)
- [ActiveSupport::Notifications API](https://api.rubyonrails.org/classes/ActiveSupport/Notifications.html)
- [Rails Error Reporting Guide](https://guides.rubyonrails.org/error_reporting.html)
- [ActiveSupport::LogSubscriber API](https://api.rubyonrails.org/classes/ActiveSupport/LogSubscriber.html)
- [Rails Health Check Endpoint](https://guides.rubyonrails.org/action_controller_advanced_topics.html#built-in-health-check-endpoint)
- [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)

## 39. Test-suite diagnostics, maintainability, and quality signals

A passing suite is useful only when its assertions are meaningful, failures are diagnosable, and maintenance cost remains proportionate to the protection it provides. Treat coverage, mutation scores, and runtime as signals to investigate rather than goals to maximize without context.

### 39.1 Test smells and diagnostic symptoms

Look for oversized test methods, multiple unrelated assertions, duplicated setup, broad rescue clauses, hidden network calls, random sleeps, global state changes, order dependence, and tests that pass without checking a meaningful outcome. A smell is evidence for review, not an automatic refactoring rule.

```ruby
class InvoiceTest < ActiveSupport::TestCase
  test "finalization calculates and persists the total" do
    invoice = invoices(:draft)
    invoice.update!(subtotal_cents: 1_000, tax_cents: 100)

    invoice.finalize!

    assert_equal 1_100, invoice.reload.total_cents
    assert invoice.finalized?
  end
end
```

Split independent behavioral contracts into focused test methods so failures identify the broken behavior.

### 39.2 Assertion quality and failure messages

Prefer exact expected values, explicit state transitions, persisted effects, and domain-specific error assertions. Avoid weak assertions such as `assert result`, assertions that repeat the production calculation, and checks that merely prove a method did not raise.

```ruby
test "rounds half-up to two decimal places" do
  price = Price.new("12.345")
  assert_equal "12.35", price.to_s
end
```

Use `assert_predicate`, `assert_raises`, `assert_difference`, and related Rails assertions when they express the contract precisely. Add a message when it contributes context not already clear from the assertion.

### 39.3 Mocking and stubbing discipline

Prefer real collaborators when inexpensive and deterministic. Stub external services, clocks, randomness, and other volatile boundaries. Avoid mocking every internal object or asserting incidental call sequences. Use `Minitest::Mock` when verifying a meaningful collaboration contract, and ensure expectations are verified.

```ruby
# Load once in the test bootstrap; Minitest 6 provides this via minitest-mock.
require "minitest/mock"

mock_gateway = Minitest::Mock.new
mock_gateway.expect :charge, :accepted, [Numeric]

result = PaymentProcessor.new(gateway: mock_gateway).call(amount: 500)

assert_equal :accepted, result
mock_gateway.verify
```

### 39.4 Coverage interpretation and gap analysis

Line and branch coverage show execution, not correctness. Executed code may have no meaningful assertion, and uncovered code may be low risk or unreachable. Inspect gaps around authorization, financial calculations, state transitions, error handling, concurrency, and data integrity. Use coverage to guide questions, not to claim a percentage proves quality.

### 39.5 Mutation testing and surviving mutants

Mutation testing changes code in small ways and checks whether tests fail. A surviving mutant may reveal a missing assertion or untested boundary; it may also be equivalent or unsupported by the mutation tool. Classify survivors and add the smallest test that expresses the missing contract. Run mutation analysis on bounded, high-value units and compare like-for-like configurations.

### 39.6 Setup, helpers, and hidden coupling

Keep setup local to the tests that need it. Use fixtures, factories, and helper methods to clarify intent—not to hide important state. Avoid shared mutable objects and broad setup that creates unrelated records. Ensure each test can run independently and in a different order.

### 39.7 Failure diagnostics and reproducibility

Preserve random seeds, focused commands, environment details, and relevant logs when diagnosing order-dependent failures. Prefer fixing synchronization, cleanup, or isolation over adding sleeps or blanket retries. Assertions should make expected and actual values easy to compare.

### 39.8 Runtime and test selection

Measure slow tests and profile expensive setup before optimizing. Keep fast unit tests separate from database-heavy, browser, and external-boundary tests. Focused runs are useful during development; CI must still run the required complete suite. Use runtime trends rather than brittle timing assertions on shared infrastructure.

### 39.9 Flaky-test ownership and quarantine

A quarantined test needs a named owner, tracked issue, reason, review/expiry date, and visible reporting. Do not silently skip critical behavior or allow quarantine to become permanent. Reproduce with the recorded seed and environment, repair the root cause, and restore normal execution.

### 39.10 Minitest quality review checklist

- Does every test method assert a meaningful observable contract?
- Are assertions precise and failure output actionable?
- Are mocks limited to boundaries and verified?
- Is setup local, deterministic, and independent across tests?
- Are coverage gaps and surviving mutants reviewed by risk?
- Can failures be reproduced from recorded seeds and commands?
- Are slow and flaky tests visible, owned, and actively remediated?

## 40. Advanced concurrency, parallel execution, and race-condition testing

Concurrency tests should prove a defined invariant under a controlled interleaving. Avoid relying on scheduler luck, arbitrary sleeps, or unbounded waits. Keep ordinary correctness tests deterministic and move high-volume load/soak tests into a separately selected suite.

### 40.1 Specify the invariant and conflict contract

Identify the shared resource (Ruby object, database row, unique key, file, cache entry, queue, or external operation), the invariant to preserve, the serialization boundary, and the expected conflict behavior. Examples include no lost updates, no duplicate reservation, at-most-once business effect, tenant isolation, and monotonic state transitions.

Assert observable results: persisted state, return values, response bodies/statuses, emitted jobs, and side-effect counts. Do not assert a particular scheduling order unless the test controls it. Avoid tests that only prove a mutex or lock method was called.

### 40.2 Coordinate threads with queues and bounded waits

Use `Queue`, `Mutex`, or condition variables to coordinate worker progress. `sleep` is not a synchronization primitive. Require `timeout` explicitly when using `Timeout`, and ensure worker exceptions are observed by the test.

```ruby
require 'timeout'

class ConcurrentOperationTest < Minitest::Test
  def test_workers_reach_barrier_before_release
    ready = Queue.new
    release = Queue.new
    results = Queue.new

    workers = 2.times.map do |index|
      Thread.new do
        ready << index
        release.pop
        results << index * 2
      end
    end

    begin
      reached = 2.times.map { Timeout.timeout(2) { ready.pop } }
      assert_equal [0, 1], reached.sort

      2.times { release << true }
      values = 2.times.map { Timeout.timeout(2) { results.pop } }
      assert_equal [0, 2], values.sort
      workers.each(&:value) # Propagate worker exceptions.
    ensure
      workers.each { |worker| worker.kill if worker.alive? }
      workers.each(&:join)
    end
  end
end
```

This is a small coordination example, not a substitute for testing the application's shared resource. In application tests, release blocked workers during cleanup and use `Thread#value` or an explicit result channel so exceptions cannot disappear in background threads.

### 40.3 Shared mutable state and Ruby runtime behavior

Exercise the public operation concurrently and assert the final invariant. Test compound read-modify-write behavior rather than assuming the GVL makes it atomic. Runtime implementations and deployment modes differ; run relevant tests on the Ruby engine and version used in production.

For services, memoized objects, caches, registries, and singleton collaborators, make the thread-safety contract explicit. Prefer a test that detects lost updates or duplicate ownership over an expectation that a particular synchronization primitive was invoked.

### 40.4 Database locking and transaction isolation

Use independent database connections and independently executing transactions when testing cross-transaction behavior. A single connection shared between threads is not equivalent. Transactional test wrappers can hide uncommitted records from other connections or prevent realistic lock behavior; use committed setup and a suitable cleanup strategy for these tests.

Cover only guarantees relevant to the application:

- Pessimistic row locks serialize competing updates or produce the documented conflict.
- Optimistic locking rejects stale writes (for example, `ActiveRecord::StaleObjectError` when `lock_version` is enabled).
- Unique database constraints prevent duplicate business keys even when concurrent model validations both pass.
- Isolation tests target a named anomaly such as lost update or duplicate claim.
- Lock timeout and deadlock handling are bounded and follow the documented retry/rejection policy.

Adapter behavior differs. Use the production database engine for tests of row locks, isolation, deadlocks, or constraint semantics; SQLite results do not establish PostgreSQL/MySQL behavior.

### 40.5 Parallel worker resource isolation

Give every worker a distinct namespace for all mutable resources: database/schema, Redis/cache keys, temp files/uploads, ports, queues, object-storage prefixes, recordings, and external test accounts. Derive namespaces from the worker ID and prevent destructive cleanup from crossing worker boundaries.

Test a representative integration subset with multiple workers in CI. For Rails built-in parallel testing, use the hooks and database behavior of the bundled Rails version. If using `parallel_tests`, verify its own database creation and partitioning setup; do not assume the runners are interchangeable.

### 40.6 Concurrent requests, duplicate jobs, and idempotency

Send concurrent operations with the same idempotency key and assert one business effect plus the documented replay response. Verify the uniqueness/claim boundary in persistence, not only a controller invocation count.

For background jobs, test duplicate delivery, simultaneous execution, retry after partial failure, and competing workers claiming the same work. Assert that state transitions and external effects remain idempotent. The Rails test queue adapter does not prove production adapter delivery or locking guarantees; add adapter-specific integration tests when those guarantees matter.

### 40.7 Deadlocks and retry policy

Use a consistent lock order when multiple resources are acquired. Test recognized transient failures, bounded retries, controlled backoff, and the absence of retries for permanent errors. A retry must not duplicate external side effects. Do not attempt to trigger deadlocks through uncontrolled timing; use explicit coordination and a real database integration environment when testing database deadlock behavior itself.

### 40.8 Stress and soak testing

Keep deterministic correctness cases in the normal Minitest suite. Run stress/soak/load tests separately with defined concurrency, duration, warm-up, workload, resource limits, and acceptance criteria. Measure throughput, latency percentiles, error rates, resource growth, and queue lag as appropriate.

Avoid exact wall-clock assertions in ordinary CI. A stress test passing once does not prove race freedom; pair it with deterministic invariant tests and operational monitoring.

### 40.9 Reproduce intermittent failures

Capture the Minitest seed, worker/process ID, Ruby/runtime version, database adapter/version, relevant transaction/job IDs, and input identifiers. Preserve output from every worker. Reduce the failure to one shared resource and invariant, replace timing guesses with coordination, rerun serially and in parallel, and retain a regression test for the original defect.

### 40.10 Minitest concurrency review checklist

- [ ] The test names the invariant and expected conflict/replay outcome.
- [ ] Worker coordination is explicit; no arbitrary sleeps are used as barriers.
- [ ] Waits are bounded and thread exceptions propagate to the test.
- [ ] Cleanup releases and joins workers after failures.
- [ ] Independent connections are used for cross-transaction assertions.
- [ ] Transactional wrappers do not mask visibility or lock behavior.
- [ ] Production adapter behavior is tested on the production database engine.
- [ ] Every parallel worker has isolated DB/cache/files/ports/queues/external state.
- [ ] Concurrent requests and duplicate jobs prove persistence-level idempotency.
- [ ] Stress/load tests are separate from deterministic correctness tests.
- [ ] Seed, worker, runtime, adapter, and relevant IDs are captured on failure.

## 41. Distributed-systems and cross-component integration testing

Distributed workflows cross independently failing boundaries: database commits, outbox publication, broker delivery, background workers, external services, and caches. A good integration test defines the consistency contract and verifies durable outcomes. Do not confuse a unit test with a complete proof of broker, database, or cross-process semantics.

### 41.1 Define workflow invariants

Write down the authoritative state, synchronous response contract, eventual-consistency window, and retry semantics. Useful invariants include: a committed business change has a durable event; rollback leaves no event; duplicate delivery causes one business effect; a stale event cannot reverse a newer state; and an ambiguous timeout cannot cause a duplicate remote operation.

Test observable persisted state and messages. Avoid asserting private method-call sequences unless they are part of a documented protocol.

### 41.2 Test outbox atomicity

Keep the transactional outbox test separate from broker transport tests. The first test proves that the business record and outbox event commit or roll back together.

```ruby
class TransferServiceTest < ActiveSupport::TestCase
  test 'persists transfer and outbox event together' do
    assert_difference -> { Transfer.count }, 1 do
      assert_difference -> { OutboxEvent.count }, 1 do
        TransferService.new(from: source, to: destination, amount: 25).call
      end
    end

    event = OutboxEvent.order(:created_at).last
    assert_equal 'transfer.completed', event.event_type
    assert_equal Transfer.order(:created_at).last.id, event.payload.fetch('transfer_id')
  end
end
```

Add an integration case that causes a genuine database failure and verifies both writes roll back. A mocked exception is useful for service branching but does not prove transaction behavior. Test publisher claiming, lease expiry, publish confirmation, and retry separately. Use the actual database adapter when row-lock or multi-publisher behavior matters.

### 41.3 Verify duplicate delivery and inbox deduplication

Treat message delivery as at-least-once unless the transport contract says otherwise. Invoke the consumer twice with the same stable event ID and assert one persisted business effect.

```ruby
class ProcessPaymentEventTest < ActiveSupport::TestCase
  test 'duplicate delivery does not apply the payment twice' do
    event = payment_event(event_id: 'evt-123')

    assert_difference -> { Payment.count }, 1 do
      2.times { ProcessPaymentEvent.new.call(event) }
    end

    assert InboxMessage.exists?(event_id: 'evt-123')
  end
end
```

Cover the crash window between business persistence and broker acknowledgement. The inbox marker and business effect generally need one transaction. Add a database unique index for event identity and test the conflict path; an application-level lookup before insert is not concurrency-safe.

### 41.4 Test eventual consistency with bounded conditions

Avoid fixed sleeps. For enqueue contracts, use the test adapter and assert the enqueued job. For worker behavior, execute the worker explicitly. When a real asynchronous integration is necessary, poll a meaningful condition against a monotonic deadline and report the last observed state on timeout.

```ruby
def wait_until(timeout: 2)
  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
  loop do
    result = yield
    return result if result
    raise 'condition was not met before timeout' if
      Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
    Thread.pass
  end
end
```

Keep the timeout finite and the helper scoped to integration tests. Assert a defined consistency contract rather than “eventually” without a bound.

### 41.5 Retry, backoff, and ambiguous outcomes

Test retryable versus terminal errors, attempt limits, backoff/jitter bounds, dead-letter handling, and terminal reporting. Inject time and randomness where possible; do not wait through real production backoff intervals. A timeout may occur after a remote side effect succeeded. Verify retries retain the same idempotency key or use a reconciliation path.

### 41.6 Test external service contracts

Use deterministic local HTTP stubs/fake servers for request method, path, headers, authentication, payload, timeout, and response mapping. Add provider verification or controlled-environment tests for shared contracts. Cover malformed payloads, unsupported versions, missing required fields, invalid signatures, and oversized requests. Avoid relying on a third-party sandbox in the ordinary test suite and redact credentials from diagnostics.

### 41.7 Distributed locks, leases, and fencing

Test lock acquisition, contention, lease expiry, renewal, release, and owner failure. If an expired worker can continue running, verify fencing tokens or version checks prevent stale writes. A fake lock object cannot prove Redis/database atomicity or TTL behavior; use the actual backend in a focused integration suite. Keep waits bounded and cleanup ownership-aware.

### 41.8 Cache and multiple-database consistency

Verify invalidation after commit, rollback behavior, stale reads, cache stampedes, and cache-backend failure. The database should remain authoritative when cache operations fail. For multiple databases/shards, test routing, partial failure, and reconciliation. Do not assume transactions across independent connections or databases provide global atomicity; test compensation/repair behavior where required.

### 41.9 Failure-injection matrix

| Failure point | Expected evidence |
|---|---|
| Before commit | Neither business state nor outbox event persists |
| After commit, before publish | Pending outbox event is retryable |
| Publish accepted, sent marker missing | Duplicate publication is consumer-safe |
| Consumer fails before commit | No partial business effect |
| Commit succeeds, acknowledgement is lost | Redelivery is deduplicated |
| Remote timeout after success | Stable idempotency identity or reconciliation prevents duplication |
| Lock expires during work | Stale worker cannot overwrite current state |
| Cache is unavailable | Database-backed behavior remains correct |

Choose failure cases by risk; do not turn each workflow into an unbounded Cartesian product of failures.

### 41.10 Minitest distributed-integration review checklist

- [ ] Synchronous and eventual-consistency guarantees are explicit.
- [ ] Business writes and outbox events share the intended transaction.
- [ ] Genuine rollback behavior is tested against the database.
- [ ] Duplicate delivery produces one business effect and uses durable uniqueness.
- [ ] Acknowledgement-loss and consumer crash windows are considered.
- [ ] Async waits are condition-based, bounded, and diagnostic.
- [ ] Retry tests avoid real delays and preserve idempotency identity.
- [ ] External contracts cover authentication, schema, versions, and failures.
- [ ] Distributed lock semantics are tested against the real backend when necessary.
- [ ] Cache, multi-database, and reconciliation behavior is covered.
- [ ] Failure injection targets high-impact cases without destabilizing routine CI.

## 42. Advanced test-data engineering and database lifecycle reliability

Reliable Minitest suites treat test data as an explicit resource with clear creation, ownership, visibility, and cleanup rules. Use the smallest dataset that expresses the behavior. Keep fixtures, factories, and helper methods understandable; avoid hidden setup that makes an assertion depend on unrelated records.

### 42.1 Choose fixtures, factories, and builders deliberately

Rails fixtures work well for stable, named records shared across tests. Factories or explicit builders are useful when tests need varied associations, traits, or invalid states. Use whichever mechanism the application already supports consistently; do not add a second data-generation framework without a concrete benefit.

Keep test setup close to the behavior being exercised. Prefer named fixture references or small helper methods with domain meaning over positional fixture access or long chains of mutation. Avoid fixture files that encode large, opaque object graphs.

```ruby
class InvoiceTest < ActiveSupport::TestCase
  test "overdue invoice belongs to its customer" do
    invoice = invoices(:overdue)

    assert_equal customers(:acme), invoice.customer
    assert_predicate invoice, :overdue?
  end
end
```

### 42.2 Verify important factory and fixture assumptions

A widely reused factory or fixture set is test infrastructure. Add focused checks when a trait, association, or default is complex or frequently breaks after schema changes. Confirm required records load and important associations resolve. Avoid duplicating all model validation tests in setup checks.

Be explicit about persistence. An in-memory object, a persisted record, and a stubbed object have different lifecycle and callback behavior. Persist only when the test requires database semantics. Keep factory callbacks from silently enqueueing jobs, sending requests, or creating large graphs.

### 42.3 Make identifiers, time, and random data reproducible

Use fixed values for business-significant identifiers, timestamps, amounts, and sort keys. Use generated sequences only when uniqueness is what matters. Do not rely on insertion order or implicit primary-key values. If randomized data helps discover edge cases, record the seed and include it in failure output so the case can be replayed.

Use synthetic data and test-only credentials. Prevent test records from triggering real email, payment, SMS, or provider integrations. A test environment should fail closed when a live endpoint or production credential is configured unexpectedly.

### 42.4 Make tenant ownership explicit

Create records with explicit tenant/account ownership and test both allowed access and cross-tenant denial. Similar identifiers across tenants help reveal missing tenant scopes. Do not let a global `Current` tenant or thread-local setting leak between tests. Restore context after exceptions and test background jobs with the tenant context they are expected to receive.

### 42.5 Select cleanup based on database visibility

Transactional tests are efficient for ordinary single-connection behavior. They can hide data from another connection or process and do not necessarily exercise after-commit behavior. Tests involving concurrent workers, external processes, or separate connections may need committed setup and explicit cleanup. Choose a cleanup strategy that matches the behavior being tested.

Use truncation/deletion only where necessary and scope it to the test database and current worker. Never run destructive cleanup unless the database identity is positively verified as a test target.

### 42.6 Isolate all resources used by parallel workers

Use Rails-supported per-worker databases/schemas or another explicit isolation mechanism. Namespace cache/Redis keys, object-storage prefixes, temp directories, files, queues, and test accounts by worker/run identity. A separate database does not isolate other shared services. Teardown must remove only resources owned by its worker.

### 42.7 Test reference data and seed idempotency

Reference data includes roles, permissions, currencies, status catalogs, and other stable domain definitions. Test the supported seed/bootstrap operation for idempotency: repeated execution should not create duplicates or unexpectedly overwrite mutable user state. Assert natural keys and meaningful attributes rather than database-generated IDs.

Keep test fixtures separate from broad development or production seed datasets. Tests should declare their data dependencies rather than assuming a developer has previously run a seed task.

### 42.8 Test migrations in an isolated environment

For important migrations, verify data transformation, defaults, constraints, and supported rollback behavior against a representative pre-migration schema. Include legacy values, nulls, duplicates, and boundary values when relevant. The current test schema is not a substitute for the historical schema the migration is intended to change.

Run migration checks in a dedicated task/database rather than replaying the entire migration history in every test. Make schema drift visible and fail clearly when the test database is not current.

### 42.9 Bound large datasets and batch tests

Use small datasets for ordinary correctness tests. Batch tests should cover zero records, one record, exact batch size, one over batch size, and a partial final batch. Assert ordering when the contract requires it. Keep volume/performance tests in a separate suite with explicit resource budgets.

Treat snapshots as versioned test artifacts: document how they were generated, what schema they require, and how they are refreshed. Prefer readable generated records when a snapshot would obscure the behavior.

### 42.10 Find test pollution and order dependence

Use Minitest's randomized ordering and reproduce failures with the reported seed. Look for leaked environment variables, global configuration, time-zone/locale changes, feature flags, caches, stubs, callbacks, threads, and temporary files. Restore state in `ensure` blocks or lifecycle hooks so cleanup runs after assertion failures.

Do not hide order-dependent failures by fixing test order or adding sleeps. Identify the shared resource and restore it. A test should pass when run alone and as part of the full suite, subject to explicitly documented shared integration constraints.

### 42.11 Minitest test-data review checklist

- Fixture/factory/builder choice matches the complexity and reuse of the data.
- Test data is minimal, named, deterministic, and free of unexpected side effects.
- Persistence is used only when database behavior matters.
- Randomized inputs preserve a replayable seed.
- Tenant ownership and cross-tenant access are tested explicitly.
- Cleanup strategy accounts for multiple connections and after-commit behavior.
- Parallel workers isolate databases and every shared external resource.
- Seed/reference-data tasks are idempotent and use natural keys.
- Migration tests use representative historical schemas in isolation.
- Batch tests cover boundaries without loading unnecessary volumes.
- Global state and temporary resources are restored even after failures.

## 43. Rails test isolation and lifecycle reliability

Minitest suites must restore mutable state after every test, including when assertions fail or setup is only partially complete. Treat isolation as a contract across database state, execution context, time, environment, caches, jobs, mail, and process globals.

### 43.1 Map state to its lifecycle owner

| State | Test owner | Isolation approach |
|---|---|---|
| Database rows | Test transaction/database | Rollback or explicit cleanup; separate connections need deliberate handling |
| `Current` attributes | Execution context | Scoped assignment and `ensure` restoration |
| ENV/configuration | Process | Save prior value and restore exact state |
| Time and time zone | Thread/process | Rails time helpers and ensure-based restoration |
| Cache | Cache store | Unique namespace/key; avoid global clear in parallel tests |
| Jobs/mail | Test adapter | Clear before/after and assert specific effects |
| Files/temp resources | Filesystem | Unique directory and ensure-based removal |
| Stubs/global registries | Process | Scope and restore; subprocess for hard-to-reset globals |

Each test MUST be independently runnable. Never rely on another test's teardown or execution order.

### 43.2 Reset `Current` and execution-context state

Test that context is available during the intended operation and absent after the boundary. A thread reused by a server or job worker can expose stale tenant, user, locale, or request identifiers.

```ruby
class CurrentTest < ActiveSupport::TestCase
  test "scoped tenant is cleared after the block" do
    tenant = tenants(:acme)

    Current.set(tenant: tenant) do
      assert_equal tenant, Current.tenant
    end

    assert_nil Current.tenant
  end
end
```

Prefer the application's supported `Current.set`/`Current.reset` behavior. For request and job leakage, test the middleware or executor boundary, not only the `Current` class. Do not invent test-only reset behavior that masks a production defect.

### 43.3 Restore ENV and process configuration in `ensure`

Save whether a variable existed separately from its value; restoring `nil` by assignment is not equivalent to deleting a previously absent key.

```ruby
class FeatureConfigurationTest < ActiveSupport::TestCase
  test "reads the feature switch" do
    key = "FEATURE_SWITCH"
    existed = ENV.key?(key)
    previous = ENV[key]

    begin
      ENV[key] = "enabled"
      assert_equal "enabled", ENV.fetch(key)
    ensure
      existed ? ENV[key] = previous : ENV.delete(key)
    end
  end
end
```

Avoid process-global mutations in parallel tests. If the behavior depends on boot-time configuration, prefer a subprocess with a controlled environment rather than mutating a running Rails application.

### 43.4 Transactional tests and `after_commit`

An outer test transaction may prevent a real commit from occurring. Therefore, a test of `after_commit` must explicitly cross a real database commit boundary using a project-approved integration-test configuration. Keep that exception narrowly scoped and ensure cleanup works without the normal transaction wrapper.

```ruby
class OrderCommitCallbackTest < ActiveSupport::TestCase
  # This test class must be configured by the suite to use a real commit
  # and a safe cleanup strategy. The comment alone does not change Rails setup.
  test "publishes after the order transaction commits" do
    order = Order.create!(status: "confirmed")

    assert_received EventPublisher, :publish, ["order.confirmed", order.id]
  end
end
```

`assert_received` is available only when the project's mock/assertion setup supports it; otherwise assert against an injected spy or persisted event record. The example is illustrative. Do not globally disable transactional tests for one callback test. Also test rollback behavior: commit-only effects must not occur after rollback.

### 43.5 Time and time-zone restoration

Use `travel_to` and related Rails time helpers, which restore time after the block. Avoid manually stubbing global clock methods without an ensure-based restoration strategy.

```ruby
class ExpirationPolicyTest < ActiveSupport::TestCase
  test "evaluates the expiry boundary at a fixed instant" do
    travel_to Time.zone.parse("2026-01-15 10:00:00") do
      assert ExpirationPolicy.expired_at?(2.hours.ago)
    end
  end
end
```

When changing `Time.zone`, restore the previous zone in `ensure`. Cover DST and local-date boundaries when relevant. Keep time travel inside the test block so later tests do not inherit the frozen clock.

### 43.6 Jobs and mail deliveries

Clear delivery state around tests and assert the exact recipient and message count. Do not infer that the current test sent a message merely because the shared delivery array is non-empty.

```ruby
class ReceiptMailerTest < ActionMailer::TestCase
  setup { ActionMailer::Base.deliveries.clear }
  teardown { ActionMailer::Base.deliveries.clear }

  test "delivers a receipt to the order address" do
    order = orders(:paid)

    email = ReceiptMailer.with(order: order).receipt
    assert_emails 1 do
      email.deliver_now
    end

    assert_equal [order.email], ActionMailer::Base.deliveries.last.to
  end
end
```

Use `ActiveJob::TestHelper` and the configured test adapter for enqueue/perform assertions. Clear enqueued and performed job state deliberately. Do not assert against a shared adapter while concurrent tests can modify it.

### 43.7 Cache namespace and invalidation tests

Use unique cache keys or a dedicated namespace per test. Avoid `Rails.cache.clear` when workers share the same cache backend. Verify stale-value invalidation and tenant/user separation, not only successful reads. An in-memory cache test does not prove cross-process invalidation for Redis or another distributed store; use an isolated real backend for that contract.

### 43.8 Setup/teardown with partial initialization

Register cleanup as soon as a resource is created. Teardown must handle a resource that was never initialized and must still release later resources if an earlier cleanup action fails.

```ruby
class TemporaryResourceTest < ActiveSupport::TestCase
  def setup
    @resource = nil
    @resource = create_temporary_resource
  end

  def teardown
    @resource&.close
  ensure
    @resource&.remove
  end

  test "uses the temporary resource" do
    assert @resource.ready?
  end
end
```

The resource methods are application-specific placeholders. If `close` raises, `ensure` still attempts `remove`. Do not swallow teardown errors; preserve useful diagnostics and avoid masking the original assertion failure.

### 43.9 Test order, parallelism, and global state

Run the suite with randomized order and preserve the reported seed. Process-global state such as ENV, global registries, logger destinations, and global clock stubs is not safely isolated by ordinary instance setup/teardown if tests execute concurrently in one process. Serialize those tests or move them to subprocesses.

For cache, database, file, queue, and mail state, use worker-specific namespaces. Cleanup must target only resources created by the current test/worker.

### 43.10 Isolation review checklist

- Can the test run alone and in a randomized suite?
- Does cleanup execute after assertion failures and partial setup?
- Are `Current`, ENV, time zone, locale, and process globals restored?
- Does an `after_commit` test actually perform a real commit?
- Are job, mail, and cache assertions scoped to this test?
- Can parallel workers touch the same external state?
- Does teardown continue when one cleanup step raises?
- Are commit and rollback side effects both specified where relevant?

## 44. Advanced Rails security and authorization testing

Security tests MUST verify access decisions through observable application boundaries. Use Rails integration/request tests for routing, authentication, tenant scoping, serialization, and session behavior; use focused `Minitest::Test` cases for policy objects and authorization services. A passing policy unit test does not prove every controller, job, export, or alternate write path invokes that policy.

### 44.1 Authorization matrices

Enumerate anonymous, authenticated-unprivileged, permitted, revoked, suspended, owner, non-owner, and cross-tenant actors as applicable. Cover both allowed and denied outcomes. Choose `403` or `404` according to the documented API contract; do not assume one status is always correct.

```ruby
class InvoiceAuthorizationTest < ActionDispatch::IntegrationTest
  test "does not disclose another user's invoice" do
    owner = users(:owner)
    other_user = users(:other_user)
    invoice = invoices(:owners_invoice)
    sign_in other_user

    get api_invoice_url(invoice)

    assert_response :not_found
    refute_includes response.body, invoice.number
  end
end
```

The authentication helper and fixture names above are application-specific; use the project's supported test helpers.

### 44.2 Policy and privilege-transition coverage

- Test each permission's allow and deny path against role, ownership, tenant, resource state, and feature-flag conditions.
- Cover revoked roles, expired memberships, disabled accounts, and stale sessions after permission changes.
- Test collection filtering separately from detail lookup; a protected `show` action does not establish safe index/search/export behavior.
- For denied writes, assert persisted attributes remain unchanged and no protected job, mail, event, or audit side effect is emitted.
- Keep administrator bypass tests explicit and constrained to the intended operations.

### 44.3 IDOR and tenant isolation

Create records in separate tenants and test read, update, delete, nested-resource, search, bulk, and export paths with valid identifiers from the other tenant. Assert both the response and database state. Include asynchronous jobs and exports: request-local tenant state must not be assumed to survive queue boundaries unless it is explicitly serialized and restored.

### 44.4 Mass assignment and alternate mutation paths

Submit protected attributes such as `role`, `admin`, `tenant_id`, `owner_id`, and workflow state through JSON, nested attributes, bulk endpoints, and alternate controllers. Assert the stored values and side effects, not only response JSON. A safe parameter list in one endpoint does not prove the whole application is safe.

### 44.5 Sensitive-data exposure

Check response bodies, headers, rendered errors, logs, audit events, and serialized job arguments for known secret values. Keep assertions focused on stable contracts. Verify that denial responses do not disclose tokens, reset values, private attributes, or identifiers belonging to another tenant.

### 44.6 Session, token, and credential lifecycle

Cover session rotation on authentication, invalidation on logout, token expiry and reuse, password-reset/invitation revocation, and session invalidation after credential changes. Assert cookie attributes through the HTTP response where relevant. Avoid coupling tests to private session-store internals.

### 44.7 Rate limits and security headers

Test just-below, threshold, and just-above request counts using isolated counters and controlled time. Verify whether keys are scoped by user, tenant, or IP as specified. Assert configured security headers on actual responses. Do not use arbitrary sleeps to cross rate-limit windows.

### 44.8 Authorization cache invalidation

If permissions are cached, test population, invalidation after role/membership changes, tenant-aware keys, expiry, and cache failure. Include a regression that proves a revoked permission is not accepted from stale cache. Test the cache backend directly only when its behavior is part of the application contract.

### 44.9 Security regression checklist

- [ ] Anonymous and authenticated denial cases are covered.
- [ ] Collection, detail, nested, bulk, and export paths preserve tenant isolation.
- [ ] Background jobs retain explicitly serialized authorization/tenant context.
- [ ] Denied mutations leave records and side effects unchanged.
- [ ] Protected attributes cannot be changed through alternate endpoints.
- [ ] Sessions and tokens expire, revoke, and reject reuse as specified.
- [ ] Sensitive values are absent from responses and diagnostics.
- [ ] Permission-cache invalidation is covered where applicable.
- [ ] Security tests use isolated test data and no production credentials.

## 45. Advanced authentication, identity, and cryptographic boundary testing

Authentication tests establish the caller's identity; authorization tests establish the operations that identity may perform. Keep these contracts separate. A successful login must not silently grant broad access, and a valid token must not be treated as current or sufficiently scoped without validating its claims.

### 45.1 Authentication lifecycle matrix

Exercise missing, malformed, valid, expired, revoked, not-yet-valid, wrong-issuer, wrong-audience, and unknown-key credentials. Include identity-provider timeout and outage behavior. Each case should assert a stable application-level outcome and that no authenticated session or protected side effect is created on failure.

```ruby
class ApiAuthenticationTest < ActionDispatch::IntegrationTest
  test "rejects a malformed bearer credential" do
    get "/api/profile", headers: { "Authorization" => "Bearer invalid-token" }

    assert_response :unauthorized
    assert_equal "invalid_credential", response.parsed_body.fetch("error")
    refute_includes response.body, "JWT::"
  end

  test "does not expose a credential in the response" do
    get "/api/profile", headers: { "Authorization" => "Bearer synthetic-test-secret" }

    refute_includes response.body, "synthetic-test-secret"
  end
end
```

The endpoint and error schema are illustrative application contracts. Adapt them to the application's routing and response format.

### 45.2 JWT signature and claim validation

A decodable JWT is not necessarily authentic. Test signature verification and the application's rules for issuer, audience, expiration, not-before, subject, and required tenant claims. Reject unsigned tokens, unsupported algorithms, unknown signing keys, malformed claim types, and missing required claims. Include a correctly signed token with the wrong audience to prove that signature validity alone is insufficient.

Use dedicated test keys and a controlled clock. Test expiration boundaries around the configured clock tolerance. Never store private keys in fixtures or print tokens in assertion messages. Avoid tests that depend on a specific encoded token string or salt.

### 45.3 Refresh-token rotation and replay

Test that refresh-token rotation invalidates the old token according to the application's policy. Reuse of a consumed token must fail; if token-family reuse detection is implemented, verify the family-revocation and audit behavior. Exercise concurrent refresh attempts with separate requests and independent database connections when single-use semantics depend on persistence locking or uniqueness.

### 45.4 OAuth/OIDC callback contracts

Cover state/session binding, PKCE verifier matching, exact redirect URI validation, authorization-code expiry and single use, client binding, and replay rejection. For OpenID Connect, validate issuer and audience for ID tokens separately from access-token claims. Assert the resulting identity and session state, not merely the redirect response. Ensure callback errors do not leave partially authenticated sessions.

### 45.5 API-key lifecycle

Test key creation, one-time secret disclosure, non-plaintext storage, owner and tenant binding, scopes, expiry, rotation, and revocation. After rotation or revocation, verify that old keys are rejected by subsequent requests. Check that management endpoints, logs, and audit records never disclose the secret after creation.

### 45.6 Password reset and credential recovery

Test password verification behavior without asserting a particular hash or salt. Reset tokens should be bound to the intended account, expire, be single-use, and fail after password changes or revocation according to the application's contract. MFA enrollment and recovery tests should include confirmation, expiry, replay, attempt limits, single-use recovery codes, and step-up requirements for sensitive operations.

For TOTP, control time and test accepted-window boundaries. Use synthetic secrets only. Recovery paths must not bypass ownership or tenant checks.

### 45.7 Signed webhooks and replay protection

Verify signatures over the exact raw request bytes used by the application. Test valid and invalid signatures, malformed and stale timestamps, wrong secrets, and repeated event identifiers. Signature authenticity, freshness, and event deduplication are separate properties; test each independently. Assert that rejected messages cause no business side effect.

### 45.8 Key rotation and provider failure

Cover unknown or malformed key identifiers, key-set cache staleness, rotation overlap, revoked-key propagation, and key-discovery outages. Use a local fake provider or controlled test server rather than the public identity provider in ordinary tests. Keep a separate integration/operational suite for provider registration, callback configuration, TLS, and deployment secrets.

### 45.9 Secret-handling assertions

Use synthetic values to check response bodies, headers, logs, exception messages, serialized jobs, and audit events. Never log private keys, shared secrets, bearer or refresh tokens, recovery codes, or full authorization headers. Test redaction where the data crosses the logging boundary.

### 45.10 Test layering

- **Unit:** claim rules, expiry boundaries, state transitions, adapter contracts, and error mapping.
- **Integration:** middleware, sessions, revocation persistence, scopes, tenant binding, endpoint behavior, and webhook side effects.
- **Operational/provider:** key rotation propagation, identity-provider outage behavior, cache behavior across instances, and deployment configuration.

A passing unit test does not establish that production key material, TLS, callback URLs, provider registration, or reverse-proxy configuration is correct. Keep these checks explicit and avoid putting real secrets in CI variables unless the test genuinely requires them.

### 45.11 Minitest review checklist

- [ ] Missing, malformed, expired, revoked, wrong-issuer, and wrong-audience credentials are rejected.
- [ ] Tests verify signatures rather than only decoding tokens.
- [ ] Clock and expiry boundaries are deterministic.
- [ ] Refresh rotation and replay behavior are covered, including concurrency where relevant.
- [ ] OAuth state, PKCE, redirect URI, and authorization-code replay are tested.
- [ ] API-key scopes, tenant binding, expiry, rotation, and revocation are covered.
- [ ] MFA, recovery, and step-up authentication cannot bypass security requirements.
- [ ] Webhook authenticity, freshness, and deduplication are separate assertions.
- [ ] Synthetic secrets do not appear in responses, logs, or exceptions.
- [ ] Provider and deployment behavior have dedicated integration/operational coverage.

## 46. File, upload, storage, and data-ingestion testing

File ingestion should be tested as a lifecycle across untrusted request data, validation, temporary files, persistent storage, scanning, parsing, and retrieval. Keep ordinary tests small and deterministic; use provider integration tests only where real adapter behavior matters.

### 46.1 Multipart input and validation outcomes

Cover missing parts, empty files, unexpected parameters, multiple files, malformed payloads, size boundaries, and encoding errors. Assert response status, domain errors, and absence of unintended persistence.

```ruby
class DocumentUploadTest < ActionDispatch::IntegrationTest
  test "rejects a request without a file" do
    assert_no_difference("Document.count") do
      post documents_path, params: { document: { title: "Invoice" } }
    end

    assert_response :unprocessable_entity
  end
end
```

Use `fixture_file_upload` or the project's established upload helper for small fixtures. Keep fixtures synthetic and non-sensitive. Do not allocate enormous strings to test upload limits; exercise the boundary with bounded data or a controlled IO double.

### 46.2 Content type, signatures, and filenames

Test the extension, client-declared MIME type, detected content type, and file signature independently. Include mismatched metadata, truncated content, empty files, and unsupported formats. Assert that rejected content is not persisted as an accessible attachment. Test path traversal tokens, absolute paths, separators, control characters, Unicode normalization, reserved names, and long filenames; storage keys must not be derived unsafely from user-controlled paths.

### 46.3 Active Storage and signed access

Test attach, replace, purge, preview/variant authorization, direct-upload completion, invalid/expired signed identifiers, and cleanup of unattached blobs. Verify authorization at the application's download boundary. A successful direct upload is not proof that content has passed validation, scanning, or tenant authorization.

```ruby
class PrivateDocumentTest < ActionDispatch::IntegrationTest
  test "does not disclose another user's file" do
    sign_in users(:other_user)

    get document_download_path(documents(:private_document))

    assert_includes [403, 404], response.status
  end
end
```

Adapt authentication helpers and expected status to the application policy. Avoid coupling a test to internal signed-token serialization.

### 46.4 Storage failures and streaming

Test upload/read/delete timeouts, transient and permanent failures, interrupted reads, and partial writes through supported adapter seams. Assert that database state and storage state do not falsely indicate success. For streaming, use bounded IO doubles to exercise empty, exact-limit, over-limit, and interrupted streams. Keep throughput and memory benchmarks separate from correctness tests.

### 46.5 Malware scanning and quarantine

Test state transitions using a fake scanner: pending, clean, quarantined, scanner unavailable, retry exhausted, and duplicate/stale callback. Quarantined objects must not be downloaded, previewed, exported, or consumed by downstream jobs. Never use live malware samples in a routine suite.

### 46.6 Archive extraction limits

Use small generated archives to cover traversal entries, absolute paths, symlinks, duplicate paths, corrupt data, excessive entry count, nested archives, and compression-ratio/resource limits. Assert extraction stays within a temporary root and partial files are removed after failure. Tests must not create resource-exhaustion payloads.

### 46.7 CSV, JSON, and XML imports

Cover valid input, malformed syntax, invalid encoding, empty input, missing and unknown fields, duplicate rows, unexpected nesting, coercion boundaries, and configured size/depth/row limits. Assert accepted domain records and rejected-row diagnostics. Use small fixtures with explicit expected outcomes.

### 46.8 Import atomicity, retries, and idempotency

Document whether imports are atomic, row-tolerant, or resumable. Test a failure after earlier rows, constraint violations, storage failure, duplicate submissions, concurrent duplicate imports, and retry after an ambiguous result. Assert that a retry cannot duplicate committed rows or attachments when the import contract promises idempotency.

### 46.9 Cleanup, privacy, and test isolation

Verify temporary-file cleanup after success, validation failure, exceptions, and timeouts. Use per-test temporary directories and ensure cleanup runs even when assertions fail. Assert that logs and error messages omit file contents, credentials, signed URLs, and sensitive filenames. Keep storage namespaces isolated across parallel workers and tenants.

### 46.10 Minitest review checklist

- [ ] Multipart requests cover missing, malformed, empty, and oversized input.
- [ ] MIME metadata and detected file content are validated independently.
- [ ] Filename/path attacks cannot escape the intended storage root.
- [ ] Direct uploads do not bypass authorization, validation, or scanning.
- [ ] Signed access expiry and download authorization are covered.
- [ ] Storage failures cannot leave falsely successful records.
- [ ] Streaming tests use bounded IO and deterministic failure seams.
- [ ] Quarantined content is inaccessible to users and downstream processing.
- [ ] Archive extraction has path and resource limits.
- [ ] CSV/JSON/XML imports cover malformed data and schema boundaries.
- [ ] Partial imports, retries, and duplicate submissions match the contract.
- [ ] Temporary files are cleaned and sensitive metadata is redacted.

## 47. Advanced Rails API and serialization edge-case testing

API tests must exercise the public representation and the application's documented compatibility contract. A model or serializer unit test cannot by itself prove request parsing, content negotiation, HTTP status, response headers, and rendered JSON all work together. Use Rails integration tests for the complete HTTP boundary and focused unit tests for serializer transformations.

### 47.1 Assert parsed response structure

Parse JSON and assert its meaning rather than comparing a complete raw JSON string. JSON object member order is not a reliable contract. Keep request tests representative of a consumer: send the expected `Accept`/`Content-Type` headers and assert status and media type as well as the body.

```ruby
class ProfileApiTest < ActionDispatch::IntegrationTest
  test "returns the documented public representation" do
    profile = profiles(:ada)

    get "/api/v1/profiles/#{profile.id}", headers: { "Accept" => "application/json" }

    assert_response :success
    assert_equal "application/json", response.media_type

    payload = JSON.parse(response.body)
    assert_equal profile.id, payload.fetch("data").fetch("id")
    assert_equal "Ada", payload.fetch("data").fetch("display_name")
  end
end
```

Also cover unsupported media types, malformed JSON, empty bodies, and the application's documented error envelope. Avoid pinning tests to framework exception messages unless those messages are an intentional public contract.

### 47.2 Missing keys, nulls, and empty values

Test omitted keys separately from keys explicitly set to `nil` (JSON `null`), empty strings, empty arrays, and empty objects. Use `Hash#key?` or `assert_includes` to check presence; `fetch(key, nil)` alone cannot distinguish a missing field from a present field whose value is `nil`.

```ruby
class ProfileApiTest < ActionDispatch::IntegrationTest
  test "represents an explicitly unknown nickname as null" do
    profile = profiles(:without_nickname)

    get "/api/v1/profiles/#{profile.id}"

    profile_json = JSON.parse(response.body).fetch("data")
    assert profile_json.key?("nickname")
    assert_nil profile_json.fetch("nickname")
  end
end
```

Add a separate test for fields intentionally omitted because of authorization, sparse-field selection, or API version. Those cases are not equivalent to a nullable attribute.

### 47.3 Decimal precision and numeric representations

Specify whether money and high-precision values are encoded as strings, integer minor units, or JSON numbers. Binary floating-point consumers may not preserve arbitrary decimal fractions exactly. For a decimal-string contract, assert the exact scale and digits; for integer minor units, assert the unit and conversion contract. Include zero, negative, large, boundary, and rounding cases. Do not convert a potentially rounded `Float` back to `BigDecimal` and treat it as proof of precision.

```ruby
class InvoiceApiTest < ActionDispatch::IntegrationTest
  test "preserves the documented decimal string" do
    invoice = invoices(:high_precision_total)

    get "/api/v1/invoices/#{invoice.id}"

    total = JSON.parse(response.body).dig("data", "total")
    assert_equal "12345678901234567890.1234", total
  end
end
```

Change the fixture and expected representation to match the application's actual API contract.

### 47.4 Dates, times, offsets, and precision

Distinguish calendar dates from instants and local date-times. Specify UTC/offset behavior, accepted input formats, fractional-second precision, and database rounding/truncation. Cover midnight boundaries, daylight-saving transitions for supported time zones, and date changes across offsets. Parse timestamps and compare instants when equivalent offsets are permitted; separately assert the wire format when it is fixed by contract.

Prefer explicit time values. Freeze or travel the clock only when the API behavior depends on “now”, expiry, or a time-derived default.

### 47.5 Unicode, escaping, and encoding failures

Cover non-ASCII scripts, combining marks, emoji, right-to-left text, quotes, backslashes, control characters, and bounded long strings. If the application normalizes Unicode (such as NFC), test that policy explicitly; otherwise test preservation. Send malformed byte sequences through the actual request boundary and assert a controlled error or documented replacement behavior. Never assume invalidly encoded strings can be represented safely in JSON.

```ruby
class ProfileApiTest < ActionDispatch::IntegrationTest
  test "round-trips supported Unicode text" do
    label = "Cafe\u0301 東京 🧪"

    post "/api/v1/profiles",
      params: { profile: { display_name: label } },
      as: :json

    assert_response :created
    payload = JSON.parse(response.body)
    assert_equal label, payload.dig("data", "display_name")
  end
end
```

Do not confuse visually equivalent text with identical byte sequences or code-point sequences.

### 47.6 Nested structures and payload limits

Exercise empty objects/arrays, nested nulls, optional keys, mixed array values where permitted, unexpected keys, duplicate identifiers, and maximum supported depth/element count. Test body-size and nesting limits with small bounded payloads. Assert stable application error codes and useful field paths where they are part of the contract. The fact that a JSON parser accepts a value does not imply the domain endpoint should accept it.

### 47.7 Pagination and cursor contracts

For offset pagination, test sorting, stable tie-breakers, page boundaries, empty final pages, invalid limits, and maximum page size. For cursor pagination, test continuation, invalid or expired cursor behavior where applicable, stable ordering when sort values tie, and duplicate/omission behavior across adjacent pages. Document whether concurrent inserts/deletes are handled with snapshot consistency or best-effort traversal; test the promised behavior, not an assumed stronger guarantee.

A useful integration test should assert the consumer-visible ordering and `next_cursor`/link contract. Do not inspect private cursor encoding unless that encoding itself is a documented public contract.

### 47.8 Serializer allowlists, associations, and protected fields

Test included and excluded fields, nested association shape, conditional output, sparse fieldsets, and authorization-dependent serialization. Verify that inaccessible or unloaded associations behave as documented. Add regression assertions that tokens, credentials, internal flags, and private tenant attributes never appear in public payloads. When query count is important, instrument a focused scenario and assert a stable upper bound instead of matching full SQL strings.

Test `serializable_hash`/`as_json` transformations separately when custom Active Model serialization logic is involved, then retain a request-level test proving the rendered response uses that representation correctly.

### 47.9 Version compatibility and schema evolution

Keep representative, sanitized fixtures or schema contracts for supported API versions. Cover additive fields, removals/deprecations, renamed fields, enum expansion, nullability changes, and old consumer expectations. Decide whether clients tolerate unknown fields and whether servers tolerate unknown request keys; test those as separate directions of compatibility.

Prefer semantic hash/schema assertions over raw-body snapshots. Review every snapshot change. Normalize only volatile values such as generated identifiers or timestamps, and never normalize away meaningful ordering, precision, nullability, or privacy regressions.

### 47.10 Property-based and round-trip tests

If the project already has a property-testing library, generate bounded data for parser/serializer invariants: encode/decode preservation, normalization idempotence, pagination continuation, and safe rejection of malformed structures. Set clear bounds for length, nesting, array count, and runtime. Preserve the random seed and minimized failing example. Keep named examples for known boundaries even when generative tests are present.

### 47.11 Minitest review checklist

- [ ] Integration tests assert response status, media type, headers, and parsed body.
- [ ] Missing keys are distinguished from explicit `nil`, empty strings, arrays, and objects.
- [ ] Numeric representation and decimal precision follow an explicit contract.
- [ ] Date/time format, timezone, offsets, and database precision are covered.
- [ ] Unicode preservation/normalization and malformed encodings have defined behavior.
- [ ] Deep nesting, payload size, collection count, and unknown-field behavior are bounded.
- [ ] Pagination uses stable ordering and documents cursor consistency semantics.
- [ ] Serializer allowlists prevent protected/internal fields from leaking.
- [ ] Supported API versions and consumer compatibility are covered by versioned contracts.
- [ ] Property tests are bounded and retain their seed/counterexample for reproduction.

## 48. Advanced GraphQL testing

GraphQL tests should verify both the schema contract and the result of executing representative operations. Use schema/type tests for focused definitions, resolver tests for isolated domain decisions, and Rails integration tests for the public execution path. Full operation tests are necessary for coercion, authorization hooks, null propagation, error paths, and response serialization.

### 48.1 Schema contract checks

Assert important field definitions and nullability through the schema API or introspection when it is a supported client contract. Prefer targeted assertions over a full-schema snapshot. Include enum members, argument types, required arguments, deprecation metadata, and custom scalar behavior that clients rely on.

```ruby
class GraphqlSchemaTest < ActiveSupport::TestCase
  test "profile display name remains nullable" do
    field = ApiSchema.types.fetch("Profile").fields.fetch("displayName")

    refute_kind_of GraphQL::Schema::NonNull, field.type
  end
end
```

Execute representative operations with realistic variables and assert `data` and `errors` independently. Cover unknown fields/arguments, invalid variable types, missing required variables, and invalid enum values. Avoid coupling to parser error wording unless it is intentionally documented.

### 48.2 Authorization at field boundaries

Test anonymous, permitted, denied, wrong-owner, cross-tenant, and revoked identities through the schema execution path. A policy test does not prove that every resolver and nested field invokes the policy. Test parent objects, child fields, list results, and connection edges separately where authorization rules differ.

```ruby
class ProfileQueryTest < ActionDispatch::IntegrationTest
  test "does not expose a profile from another tenant" do
    profile = profiles(:private_profile)
    user = users(:different_tenant_user)

    result = ApiSchema.execute(
      %({ profile(id: "#{profile.id}") { id displayName } }),
      context: { current_user: user }
    )

    assert_nil result.dig("data", "profile")
    assert result.fetch("errors").present?
  end
end
```

The expected denial shape is application-specific. Some schemas return `null`, some return typed errors, and some return top-level execution errors. Assert the documented contract rather than assuming one universal response.

### 48.3 Null propagation and execution errors

Test nullable and non-null fields when resolvers return `nil` or raise expected execution errors. Assert the resulting null boundary, sibling-field availability, and error path. Include nested lists and non-null list-item combinations. Checking only that an error exists can miss accidental loss of valid sibling data.

### 48.4 Mutation atomicity and input coercion

For mutations, assert success payload, persisted state, and emitted jobs/events. For invalid or unauthorized input, assert that no partial writes or side effects occur unless partial success is explicitly specified. Distinguish omitted keys from explicit `nil`, empty strings, empty arrays, invalid enum values, scalar boundary violations, and malformed nested inputs.

### 48.5 Pagination and cursor semantics

Test connection boundaries (`first`/`after`, `last`/`before`), empty pages, stable ordering, cursor reuse, and records deleted or made unauthorized between requests. Ensure tenant/authorization filtering occurs before pagination so page sizes and cursors cannot reveal inaccessible records. Keep fixtures large enough to cross a page boundary without making the test suite slow.

### 48.6 Batching, N+1, and loader isolation

Exercise multiple parent objects in one operation and verify batching reduces repeated lookups. Use query notifications or a bounded query-count assertion at the integration boundary; avoid exact counts that vary with adapter/framework behavior. Verify loader caches are scoped to one operation and do not leak results across users, tenants, or requests.

### 48.7 Query limits and subscriptions

Test depth and complexity just below, at, and above configured limits. Rejected operations should not execute expensive resolvers or enqueue work. Include aliases, fragments, nested connections, and repeated fields. If subscriptions are enabled, test subscribe/delivery authorization, tenant isolation, unsubscribe, disconnect cleanup, and payload compatibility.

### 48.8 Schema evolution and Minitest review checklist

Keep representative client operations and variables as compatibility fixtures. Verify deprecated fields remain available during the documented window and are removed only according to the versioning policy.

- Do integration tests execute the actual schema?
- Are nullable/non-null contracts and error paths explicit?
- Are nested fields and collection edges authorized?
- Do mutation failures leave state and side effects unchanged?
- Are cursor semantics stable under filtering and deletion?
- Are batching checks realistic and loader caches request-scoped?
- Are query limits and subscription lifecycle tested when configured?

## 49. Advanced Action Cable, WebSocket, and real-time testing

Action Cable should be tested at distinct boundaries: connection admission, channel subscription, stream routing, broadcast publication, and browser-visible behavior. The in-process test adapter validates application contracts; it does not prove Redis/PostgreSQL adapter connectivity, cross-process delivery, reverse-proxy WebSocket upgrades, or production capacity.

### 49.1 Connection authentication and rejection

Use `ActionCable::Connection::TestCase` to verify trusted identity assignment and rejection of unauthenticated, expired, revoked, or disabled accounts. Test signed/session cookies using the same authentication mechanism as the application. A client-supplied identifier must never override the authenticated principal.

```ruby
require 'test_helper'

class ApplicationCable::ConnectionTest < ActionCable::Connection::TestCase
  test 'identifies the authenticated user' do
    user = users(:john)
    cookies.signed[:user_id] = user.id

    connect

    assert_equal user, connection.current_user
  end

  test 'rejects a connection without valid authentication' do
    assert_reject_connection { connect }
  end
end
```

Adapt setup to the app's session/cookie contract. Include a forged query parameter case and verify that it cannot impersonate another user.

### 49.2 Subscription authorization and lifecycle

Use `ActionCable::Channel::TestCase` to test authorized subscriptions, rejected subscriptions, missing/deleted resources, cross-tenant IDs, and privilege changes. Assert that denied subscriptions do not start streams. Test custom unsubscribe/disconnect cleanup if channels register external resources.

```ruby
require 'test_helper'

class RoomsChannelTest < ActionCable::Channel::TestCase
  test 'subscribes an authorized member to the room stream' do
    room = rooms(:private_room)
    user = users(:john)
    room.members << user unless room.members.include?(user)
    stub_connection current_user: user

    subscribe room_id: room.id

    assert subscription.confirmed?
    assert_has_stream_for room
  end

  test 'rejects a non-member without opening a stream' do
    room = rooms(:private_room)
    stub_connection current_user: users(:outsider)

    subscribe room_id: room.id

    assert subscription.rejected?
    assert_no_streams
  end
end
```

Fixture names and association APIs are application-specific. Assert the authorization outcome, not merely a stream-name implementation detail.

### 49.3 Stream and tenant isolation

Treat stream names as security-sensitive routing identifiers. Test same resource IDs in separate tenants, private/public streams, user-specific notifications, membership removal, and model-specific `stream_for`/`broadcast_to`. Prove denied subscribers receive no transmissions and cannot observe another tenant's updates. Do not rely only on asserting the generated stream string.

### 49.4 Channel actions and input validation

Call public channel actions through `perform`. Cover malformed/missing fields, unexpected types, oversized messages, invalid identifiers, unauthorized actions, and rate limits where implemented. Assert persistent state and transmissions separately; a channel `transmit` is not the same thing as a server broadcast.

```ruby
class ChatChannelTest < ActionCable::Channel::TestCase
  test 'accepted message is persisted and transmitted' do
    user = users(:john)
    room = rooms(:chat)
    room.members << user unless room.members.include?(user)
    stub_connection current_user: user
    subscribe room_id: room.id

    assert_difference -> { room.messages.count }, 1 do
      perform :speak, message: 'Hello'
    end

    assert_equal 'Hello', transmissions.last['message']
  end
end
```

Adjust the expected transmission to the documented channel payload. Assert that invalid or unauthorized actions leave state unchanged and emit no success event.

### 49.5 Broadcast payload contracts

Use Action Cable's test helpers to assert the target stream, payload, and count when a model, job, service, or controller broadcasts. Prefer `assert_broadcast_on`, `assert_broadcasts`, `assert_no_broadcasts`, and `capture_broadcasts` where appropriate. For `broadcast_to`, derive the stream with the channel's `broadcasting_for` method rather than hard-coding an encoded stream name.

```ruby
class RoomTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test 'publishes a room update' do
    room = rooms(:chat)

    assert_broadcast_on(room, type: 'room_updated') do
      RoomPublisher.call(room)
    end
  end
end
```

Keep payload assertions focused on stable public fields, schema/version, resource identity, and secret exclusion. Assert expected counts to detect duplicate publication.

### 49.6 Delivery semantics, ordering, and reconnect

Action Cable broadcasts are online pub/sub delivery, not a durable event log. Do not expect a disconnected client to receive broadcasts published while it was offline. If the product promises recovery, test the durable cursor/replay or state-refresh mechanism separately.

Test idempotent consumer behavior where duplicate events can occur. Assert ordering only when the application explicitly guarantees it, and scope that guarantee to a room/aggregate/connection rather than assuming global ordering. Reconnection must establish a fresh authorized subscription and use the documented state-recovery path.

### 49.7 Asynchronous behavior without sleeps

Avoid arbitrary `sleep` calls. Use `ActionCable::TestHelper` assertions/capture helpers, execute jobs synchronously when testing job behavior, and use explicit synchronization primitives only for genuine concurrency tests. Keep enqueue, execution, publication, and browser receipt as separate assertions. Ensure teardown prevents subscribers or captured broadcasts leaking between tests.

### 49.8 Adapter and deployment integration

The test adapter does not prove production adapter behavior. Add opt-in integration coverage for the configured Redis/PostgreSQL adapter, cross-process fan-out, adapter outage handling, WebSocket upgrade/proxy configuration, reconnect storms, and operational logging where those risks matter. Keep live infrastructure out of the default fast suite; provision isolated services and namespaces for integration runs.

### 49.9 Turbo Streams and browser-level behavior

Test Turbo Stream templates/payloads at the server boundary, then a small system-test layer for user-visible updates: correct DOM target changes, no cross-tenant updates, and no duplicate subscriptions after navigation/reconnect. Prefer accessible and visible assertions over exact frame timing. Most authorization and payload cases belong in connection/channel/request/job tests, not browser tests.

### 49.10 Real-time test review checklist

- [ ] Authentication uses trusted server-side state; invalid/revoked sessions are rejected.
- [ ] Positive and negative channel authorization cases are covered.
- [ ] Rejected subscriptions create no streams and leak no tenant data.
- [ ] Channel actions validate inputs and avoid side effects when denied.
- [ ] Broadcast stream and payload contracts are explicit and secret-free.
- [ ] Duplicate delivery and ordering are tested against stated guarantees.
- [ ] Reconnect re-authorizes and has a defined missed-state recovery path.
- [ ] Async tests use observable synchronization, not arbitrary sleeps.
- [ ] Test-adapter coverage is not misrepresented as production-adapter coverage.
- [ ] Browser tests cover a small number of critical user-visible real-time flows.

## 50. Advanced Rails caching and cache-invalidation testing

Caching tests must establish freshness, invalidation, and isolation—not merely that a cache API returns a value. Separate fast tests of application cache-key/loading contracts from integration tests of fragment rendering and the configured cache store.

### 50.1 Cache-key contracts and versioning

- Include every dimension that changes the result: record/version, tenant, locale, permissions, feature version, filters, and pagination.
- Test key distinctness across tenants and locales without depending on Rails' private key formatting.
- Cover collection membership, ordering, and dependent-record changes.
- Prefer a dedicated key builder so tests can exercise a stable application contract.

```ruby
class ProductCardCacheKeyTest < ActiveSupport::TestCase
  test 'key differs by locale' do
    product = products(:one)
    tenant = tenants(:one)

    english = ProductCardCacheKey.call(product:, locale: :en, tenant:)
    french = ProductCardCacheKey.call(product:, locale: :fr, tenant:)

    refute_equal english, french
  end

  test 'key isolates tenants' do
    product = products(:one)

    first = ProductCardCacheKey.call(product:, locale: :en, tenant: tenants(:one))
    second = ProductCardCacheKey.call(product:, locale: :en, tenant: tenants(:two))

    refute_equal first, second
  end
end
```

### 50.2 Cache hit, miss, expiry, and deterministic time

- Verify cold-load execution, warm-hit reuse, and recomputation after expiry.
- Use `travel`/`travel_to` from `ActiveSupport::Testing::TimeHelpers`; never wait with real sleeps.
- Assert returned values and loader side effects. Avoid coupling tests to a store's internal data structures.
- Cover nil/false and serialization behavior if those values are valid cache payloads.

```ruby
class ProductSummaryTest < ActiveSupport::TestCase
  test 'reuses a fresh cached summary' do
    calls = 0
    loader = -> { calls += 1; { name: 'Widget' } }

    Rails.cache.clear
    2.times { Rails.cache.fetch('test:product:42', expires_in: 5.minutes, &loader) }

    assert_equal 1, calls
  ensure
    Rails.cache.delete('test:product:42')
  end

  test 'recomputes after expiry' do
    calls = 0
    loader = -> { calls += 1; 'summary' }

    travel_to Time.zone.parse('2026-01-01 10:00') do
      Rails.cache.fetch('test:expiry', expires_in: 1.minute, &loader)
      travel 2.minutes
      Rails.cache.fetch('test:expiry', expires_in: 1.minute, &loader)
    end

    assert_equal 2, calls
  ensure
    Rails.cache.delete('test:expiry')
  end
end
```

Use unique namespaced keys and avoid clearing a shared cache in parallel test environments.

### 50.3 Write invalidation and transaction semantics

- Test invalidation after create/update/destroy and dependent changes.
- Verify commit-driven invalidation does not publish uncommitted state and behaves correctly on rollback.
- Test bulk updates/deletes separately because they may bypass callbacks.
- Cover nested transactions and `after_commit` behavior where relevant.

```ruby
class ProductCacheInvalidationTest < ActiveSupport::TestCase
  test 'expires the summary after a successful update' do
    product = products(:one)
    key = "test:product-summary:#{product.id}"
    Rails.cache.write(key, 'old')

    UpdateProduct.call(product:, attributes: { name: 'Updated' })

    assert_nil Rails.cache.read(key)
  ensure
    Rails.cache.delete(key)
  end

  test 'rollback does not expose an uncommitted value' do
    product = products(:one)
    key = "test:product-summary:#{product.id}"
    Rails.cache.write(key, 'original')

    Product.transaction do
      product.update!(name: 'Temporary')
      raise ActiveRecord::Rollback
    end

    assert_equal 'original', Rails.cache.read(key)
  ensure
    Rails.cache.delete(key)
  end
end
```

The rollback assertion assumes invalidation is commit-driven. Align the expectation with the actual cache consistency design.

### 50.4 Fragment and Russian-doll caching

- Cover rendered output for changed records, nested dependencies, collection membership, locale, and pagination.
- Verify private/user-specific fragments cannot leak into shared fragments.
- Use request, view, or system tests for rendered behavior; avoid asserting internal digest strings.
- Keep framework-generated template digest behavior separate from application key-builder tests.

### 50.5 Tenant and authorization isolation

- Assert cross-tenant cache reads are impossible for identical record identifiers or similar query shapes.
- Cover role/permission changes and access revocation for cached protected representations.
- Include locale, currency, and feature flags when they affect output.
- Treat cache namespaces and key composition as security controls.

### 50.6 Concurrency and stampede prevention

- Test single-flight loading, lock behavior, `race_condition_ttl`, and stale-while-revalidate only when the application promises them.
- Coordinate threads/processes with queues, barriers, or explicit synchronization; do not use timing sleeps.
- Verify lock release after loader exceptions and timeout behavior.
- Test stale refreshes cannot overwrite newer writes when version/CAS semantics are required.
- Run distributed-lock and cross-process assertions against the actual configured adapter; the in-memory test store cannot prove distributed behavior.

### 50.7 Serialization, poisoning, and store failures

- Test supported serialized values and compatibility across application versions where entries survive deploys.
- Cover corrupt entries, deserialization errors, unavailable stores, read/write exceptions, and documented fallback behavior.
- Validate untrusted inputs before key construction and ensure secrets never enter cache payloads.
- Verify cache outages do not trigger unsafe fallback behavior or uncontrolled database load.

### 50.8 Adapter, environment, and parallel-test boundaries

- Distinguish `:memory_store`/test-cache behavior from Redis, Memcached, and database-backed stores.
- Test adapter TTL, namespace, serialization, cross-process visibility, and connection failures in adapter-specific integration tests.
- Use unique keys per test/worker and clean up only owned keys.
- Never clear a shared cache namespace from a test running against shared infrastructure.
- Verify namespace/version changes during rolling deployments when old and new app versions coexist.

### 50.9 Minitest checklist

- [ ] Miss, hit, expiry, and loader failure are covered.
- [ ] Keys vary by tenant, locale, permissions, filters, and representation version.
- [ ] Writes, dependent changes, bulk writes, commit, and rollback are covered.
- [ ] Fragment and nested cache invalidation are covered where used.
- [ ] Revoked access cannot be served from cache.
- [ ] Concurrency and lock guarantees are synchronized deterministically.
- [ ] Serialization, corrupt entries, outages, and fallback behavior are covered.
- [ ] Store-specific claims are tested against the real adapter.

## 51. Advanced Active Storage, external storage, and integration testing

Active Storage tests should prove the application's upload, attachment, access, and cleanup behavior while keeping cloud calls out of the default suite. Separate request tests, attachment lifecycle tests, background-job tests, service adapter tests, and browser-driven direct-upload tests. Use the configured test service for normal CI and explicitly isolate any real-provider checks.

### 51.1 Upload request contracts and file fixtures

- Exercise the public request boundary: authentication, authorization, multipart parameters, validations, persistence, and the response contract.
- Store small deterministic files in `test/fixtures/files`. Use valid files for image/PDF processing tests; renaming arbitrary text to `.png` does not create a valid image fixture.
- Cover valid uploads and policy failures: missing/empty files, size boundaries, disallowed extension, misleading MIME type, and content mismatch.
- Assert the persisted attachment and user-visible response rather than internal storage keys or generated signed URLs.

```ruby
class ProfileUploadsTest < ActionDispatch::IntegrationTest
  test 'persists an authorized profile image' do
    user = users(:one)
    sign_in user # Replace with the application's authentication helper.

    patch profile_path, params: {
      profile: {
        avatar: file_fixture_upload('avatar.png', 'image/png')
      }
    }

    assert_response :redirect
    assert user.reload.avatar.attached?
    assert_equal 'image/png', user.avatar.blob.content_type
  end
end
```

The route, fixture, parameter shape, authentication helper, and expected response are illustrative. Keep the target application's established integration-test conventions.

### 51.2 Attachment persistence, replacement, and rollback

- Cover both `has_one_attached` and `has_many_attached` if the application uses both.
- Verify attachment state after a successful save, replacement versus append behavior, removal of a single collection item, and validation failure.
- Test rollback and partial success explicitly. Active Record rollback does not automatically delete bytes already written to a service.
- Verify ownership rules when attaching a previously uploaded blob to another record or tenant.
- Prefer public attachment behavior such as `attached?`, blob metadata, and downloaded bytes instead of tightly coupling tests to Active Storage tables.

```ruby
class UserAttachmentTest < ActiveSupport::TestCase
  test 'stores the uploaded bytes with the saved attachment' do
    user = User.new(name: 'Example')
    user.avatar.attach(
      io: StringIO.new('small fixture payload'),
      filename: 'avatar.txt',
      content_type: 'text/plain'
    )

    user.save!

    assert user.reload.avatar.attached?
    assert_equal 'small fixture payload', user.avatar.blob.download
  end
end
```

Keep in-memory payloads small. Use a bounded integration test for large-file streaming and memory behavior.

### 51.3 Metadata, content validation, and upload security

- Distinguish client-provided MIME metadata from server-side content identification. Test the application's actual validation policy.
- Test normalized filenames, dangerous extensions, path separators, Unicode, empty names, and long names.
- Test size limits one byte below, exactly at, and one byte above the configured maximum.
- Verify checksum/integrity failures do not leave an attachment that appears usable.
- Treat user-supplied keys, service names, and metadata as untrusted. Do not let request parameters select arbitrary buckets, prefixes, or public/private storage behavior.
- Confirm rejected files cannot be downloaded and that errors/logs do not reveal credentials, signed URLs, or private object details.

### 51.4 Direct uploads and signed blob identifiers

Direct uploads first create blob metadata and a signed reference, then transfer file bytes to the service. Test metadata creation, byte transfer, and final attachment as distinct outcomes.

- Verify only authorized users can request upload metadata. Cover anonymous, wrong-tenant, oversized, and invalid-content requests.
- Test signed blob ID handling in the final create/update action: tampering, expiry, malformed values, existing attachment, and cross-tenant use.
- A valid signed ID proves integrity of the reference, not permission to attach that blob. Re-check record ownership and user authorization in the final application action.
- Cover form validation failure after a successful direct upload and the application's policy for retaining or purging unattached files.
- Where custom JavaScript exists, test progress/completion/error behavior at the browser boundary. Verify provider CORS and required headers in deployment checks, not in a Rails controller test.

```ruby
class DirectUploadBlobReferenceTest < ActiveSupport::TestCase
  test 'rejects a modified signed blob identifier' do
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: 'report.pdf',
      byte_size: 12,
      checksum: Base64.strict_encode64(Digest::MD5.digest('hello world!')),
      content_type: 'application/pdf'
    )

    assert_equal blob, ActiveStorage::Blob.find_signed!(blob.signed_id)
    assert_raises(ActiveSupport::MessageVerifier::InvalidSignature) do
      ActiveStorage::Blob.find_signed!("#{blob.signed_id}tampered")
    end
  end
end
```

This covers signature integrity only. The controller/service that receives the signed ID must still enforce tenant and record authorization.

### 51.5 Test storage configuration and adapter boundaries

- Route every storage service used by the application to a dedicated Disk service in test. This includes services selected directly on individual attachments.
- Fail fast if the test environment resolves to a production bucket, shared account, or developer storage path.
- Test application-specific adapter behavior at its public boundary. Stub provider SDK calls or use the provider SDK's stub mode; do not mock every internal Active Storage method.
- Cover request options such as bucket/container, metadata, encryption, ACL, and content disposition only when application code owns those options.
- Keep live-provider checks in a separately gated suite with dedicated credentials, disposable resources, and cleanup guarantees.

Example `config/storage/test.yml` override (adapt service names and roots):

```yaml
test:
  service: Disk
  root: <%= Rails.root.join("tmp/storage-test") %>

s3:
  service: Disk
  root: <%= Rails.root.join("tmp/storage-s3-test") %>
```

A named service declared on an attachment can bypass the default `test` service unless it is overridden. Give each parallel process/worker its own root.

### 51.6 Variants, previews, and processor dependencies

- Use valid, small fixture files and the processor actually configured by the application.
- Test the requested transformation and the resulting representation separately from remote storage behavior.
- Cover missing processor dependencies as setup failures; do not convert an unavailable processor into a passing application test.
- Test PDF/video previews only when the product depends on them, because their processors may require external binaries.
- Verify processing failures do not return a successful representation or leave an incorrect processed state.
- Bound image dimensions, memory use, input size, and processing duration for hostile or unusually large files.

```ruby
class AvatarRepresentationTest < ActionDispatch::IntegrationTest
  test 'serves a processed thumbnail for a valid image' do
    user = users(:with_avatar_fixture)

    get avatar_thumbnail_path(user)

    assert_response :success
    assert_equal 'image/webp', response.media_type
  end
end
```

The route and media type are application-specific. In a focused processor integration test, also assert the dimensions/transformation using a known valid fixture.

### 51.7 Analysis jobs, purge jobs, and file cleanup

- Verify analysis is enqueued at the expected point and that metadata is persisted after successful analysis. Cover failures and retries when they are part of the application policy.
- Assert `purge_later` enqueues `ActiveStorage::PurgeJob`; separately test execution against the isolated test service.
- Test attachment removal separately from blob deletion when a blob can be shared or referenced by multiple records.
- Cover unattached direct-upload cleanup with an age cutoff, retention policy, and protection for new/in-flight uploads.
- Database rollback does not remove files already uploaded. Explicitly clean the dedicated test storage root; never delete a shared root.

```ruby
class ActiveStoragePurgeTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test 'schedules a blob for asynchronous purge' do
    blob = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new('temporary payload'),
      filename: 'temporary.txt',
      content_type: 'text/plain'
    )

    assert_enqueued_with(job: ActiveStorage::PurgeJob, args: [blob]) do
      blob.purge_later
    end
  end
end
```

Use teardown/ensure cleanup and unique keys. Fixture blobs uploaded at suite setup need a dedicated fixture service root that is removed only after the suite ends.

### 51.8 Mirroring, migrations, and multiple services

- Mirror replication is not atomic. Test primary upload success separately from secondary replication failure and verify recovery/alerting behavior.
- For direct uploads with mirroring, test that the secondary copy is scheduled after the blob is attached, using the job behavior for the Rails version in the application.
- Verify which service is used for reads during migration; do not assume every mirror is a read replica.
- Before changing the primary service, verify inventory completeness, byte integrity, metadata, access policy, and a rollback path.
- Test delete propagation and orphaned objects on secondary services. Primary success does not prove every replica is clean.
- Use isolated service roots or disposable buckets/prefixes for migration tests.

### 51.9 Provider failures, retry behavior, checksums, and ambiguous outcomes

- Simulate timeouts, throttling, authentication errors, missing objects, checksum mismatches, connection resets, and provider 5xx responses at the adapter boundary.
- Define whether a failure is retryable, terminal, or ambiguous. A timeout after upload may mean the provider stored the object even though the caller did not receive confirmation.
- Test idempotent retry/reconciliation. Do not blindly repeat non-idempotent storage operations after an ambiguous timeout.
- Verify retry count/backoff and the durable outcome after retries are exhausted.
- Cover partial success across database and storage boundaries: saved record/upload failed, upload succeeded/database rolled back, primary succeeded/mirror failed, and blob row removed/object deletion failed.
- Redact storage secrets, signed URLs, and sensitive file metadata from logs and exception reports.

### 51.10 Download authorization, URLs, and privacy

- Test authorization at the actual download or representation endpoint. A protected page that contains a file link does not make the file endpoint protected.
- Cover anonymous access, wrong tenant, revoked membership, expired signed access, and private/public attachment policies.
- Verify private provider URLs are not exposed in HTML, analytics, logs, or third-party referrers when the application promises to hide them.
- Test content disposition and content type for inline and attachment downloads, including untrusted filenames.
- Verify URL expiry and caching headers match revocation and confidentiality requirements.

### 51.11 Active Storage test checklist

- [ ] Requests cover authentication, authorization, multipart shape, validations, and persistence.
- [ ] Fixtures are valid files for the format under test and remain small/deterministic.
- [ ] Replacement, append, removal, failed validation, and rollback behavior are covered.
- [ ] MIME/content, filename, size, checksum, and untrusted metadata boundaries are tested.
- [ ] Direct-upload metadata, signed-ID integrity, final attachment, and orphan cleanup are covered.
- [ ] Every attachment-level service name is redirected to an isolated test service.
- [ ] Variants/previews run in focused tests with required processors installed.
- [ ] Analysis and purge jobs have deterministic enqueue, execution, and failure tests.
- [ ] Mirror failure, partial success, and migration verification are covered where relevant.
- [ ] Provider timeout, retry, idempotency, and checksum failure policies are explicit.
- [ ] File-serving endpoints enforce authorization and privacy expectations.
- [ ] Storage roots are cleaned safely after failures and across parallel workers.
- [ ] Default CI cannot upload to production or shared cloud storage.

## 52. Advanced Action Mailbox and Action Text testing

Action Mailbox receives untrusted external messages and processes them asynchronously. Action Text persists user-controlled rich text and can render embedded files or model references into HTML. Tests must prove business outcomes, authorization, idempotency, safe rendering, retention, and cleanup—not merely that a message or rich-text row was stored.

### 52.1 Inbound email test setup and processing

- Use `ActionMailbox::TestCase` and `ActionMailbox::TestHelper` to construct inbound messages without contacting a real email provider.
- Include `ActiveJob::TestHelper` when the processing path enqueues routing or mailbox jobs. Run the queued work inside the example and assert the resulting application records and ownership.
- Use raw MIME fixtures for multipart, binary attachment, transfer-encoding, and charset edge cases. Helper keyword arguments are useful for ordinary messages but do not replace realistic MIME fixtures.
- Keep test addresses, IDs, bodies, and attachments synthetic. Never commit customer messages or provider secrets.

```ruby
class SupportMailboxTest < ActionMailbox::TestCase
  include ActiveJob::TestHelper

  test 'creates one ticket for a valid authorized inbound message' do
    customer = customers(:one)

    assert_difference -> { Ticket.count }, 1 do
      perform_enqueued_jobs do
        receive_inbound_email_from_mail(
          to: 'support@example.test',
          from: customer.email,
          subject: 'Cannot sign in',
          body: 'Please help with my account.'
        )
      end
    end

    ticket = Ticket.order(:id).last
    assert_equal customer, ticket.customer
    assert_equal 'Cannot sign in', ticket.subject
  end
end
```

Replace the mailbox, fixture, route, and model names with the consuming application's actual contracts. The test should use the same `ApplicationMailbox` routing configuration as production.

### 52.2 Routing, ingress authentication, and provider contracts

- Cover routing for `to`, `cc`, and `bcc`, including case handling, aliases, subdomains, overlapping patterns, and unmatched messages as configured by the application.
- Test ingress endpoint authentication, malformed requests, replay defenses, and provider signature validation at the request boundary. Use fake credentials and provider-specific fixtures; do not call a live service in the default test suite.
- Keep ingress authentication distinct from sender authentication. A valid provider callback or ingress password does not prove that the `From` address belongs to a particular user.
- Verify an unmatched or rejected message does not mutate unrelated data or trigger unintended mail.

### 52.3 MIME parsing and hostile messages

- Cover plain text, multipart/alternative, multipart/mixed, HTML, attachments, non-ASCII characters, quoted-printable/base64 data, and malformed boundaries where supported.
- Test absent/duplicate headers, invalid dates, long subjects, malformed addresses, empty bodies, and oversized messages.
- Verify the application extracts the intended body part and never treats attachment bytes or quoted/forwarded text as trusted commands or authenticated identity.
- Apply and test size limits for raw messages, decoded bodies, attachment counts, per-file bytes, and processing time. Exercise below, at, and above each configured boundary.
- Keep malformed-message outcomes explicit: reject, quarantine, bounce, or record a controlled failure according to the application's contract.

### 52.4 Authorization and mailbox callbacks

- Cover known, unknown, disabled, unverified, aliased, and cross-tenant sender addresses.
- Test that headers cannot select another account, tenant, project, or recipient. Verify authorization for every action triggered by inbound email, including create/update, attachment, state transition, and outbound reply.
- Exercise mailbox prerequisites and processing callbacks (`before_processing`, `after_processing`, `around_processing`) where used. Verify bounce/rejection paths leave protected records unchanged.
- Assert that a bounced or rejected email does not create a domain record or send a success notification.

### 52.5 Idempotency, retries, and lifecycle

- Deliver the same provider message more than once and assert the promised business effect occurs once. Use the application's durable deduplication key; similar subjects or bodies are not sufficient identifiers unless that is an explicit rule.
- Simulate retry after partial processing and verify that already committed business effects are not duplicated. Use transaction/outbox semantics for multi-step external side effects.
- Test mailbox exceptions, retry exhaustion, bounce behavior, and outbound notification failures separately.
- Assert the `InboundEmail` status lifecycle only where it is part of the application's Rails dependency contract. Avoid asserting transient states that a synchronous test adapter may never expose.
- Verify duplicate inbound work does not generate duplicate outbound replies unless explicitly intended.

### 52.6 Outbound mail and privacy

- Use the Action Mailer test delivery adapter and Active Job test helpers to assert enqueued/delivered mail independently from real SMTP/provider delivery.
- Verify recipient, sender, subject, body, attachments, and threading headers when these are public behavior.
- Test newline/header injection and invalid recipient values. Escape or validate sender-controlled content before inserting it into mail headers or HTML.
- Ensure logs, error reports, job arguments, and audit records do not contain raw private messages, passwords, tokens, or sensitive attachments.
- Verify inbound message retention/incineration and attachment cleanup against the app's configured policy; retained extracted domain data should survive deletion of the original message when required.

### 52.7 Action Text persistence and plain-text behavior

- Test rich-text persistence through the app's model or request interface and reload the record before asserting. Check formatting and plain-text extraction without depending on internal serialized column layout.
- Distinguish sanitized HTML rendering from `to_plain_text`; plain text is not safe HTML by default.
- Cover blank/whitespace content, Unicode, long content, malformed markup, and model/attribute polymorphic identity where relevant.
- Use integration or system tests when view partials, form submissions, editor behavior, or actual browser rendering matter.

```ruby
class ArticleRichTextTest < ActiveSupport::TestCase
  test 'persists formatted rich text and exposes plain text' do
    article = articles(:one)
    article.update!(content: '<p>Release <strong>notes</strong></p>')

    reloaded = Article.find(article.id)

    assert_includes reloaded.content.to_s, '<strong>notes</strong>'
    assert_includes reloaded.content.to_plain_text, 'Release notes'
  end
end
```

### 52.8 Sanitization and XSS regression testing

- Exercise malicious markup through the actual Action Text rendering path: scripts, event-handler attributes, `javascript:` URLs, dangerous embedded elements, malformed nesting, and encoded payload variants.
- Assert executable constructs are removed while intended safe formatting survives. Do not snapshot the complete sanitizer allowlist; it may change across Rails, sanitizer, and parser versions.
- Test custom partials and URL policies separately. A safe default renderer does not automatically make application-defined attachable partials safe.
- Prohibit bypasses such as marking user content `html_safe`. Verify plain text is escaped when placed into HTML.

```ruby
class ArticleRichTextSecurityTest < ActiveSupport::TestCase
  test 'does not render executable markup from untrusted rich text' do
    article = articles(:one)
    article.update!(
      content: '<p>hello</p><script>alert(1)</script><img src="x" onerror="alert(1)">' 
    )

    html = article.reload.content.to_s

    assert_includes html, '<p>hello</p>'
    refute_match(/<script\b/i, html)
    refute_match(/\sonerror\s*=/i, html)
    refute_match(/javascript\s*:/i, html)
  end
end
```

This is a focused regression example, not a complete XSS proof. Keep a bounded hostile-payload corpus tied to the app's supported HTML and sanitizer versions.

### 52.9 Embedded blobs, Signed GlobalIDs, and authorization

- Cover Active Storage attachments and model attachables separately. Test valid, malformed, expired (where configured), and unresolved signed identifiers.
- Treat a Signed GlobalID as a signed reference, not as authorization. Test cross-tenant, private, revoked, and deleted records in the application's attachable/rendering policy.
- Verify missing records render the configured fallback and do not fail the full page.
- Test custom attachable partials for correct locals, escaping, safe URLs, and visibility rules. Do not assume that every viewer of a rich-text record may view every referenced object.
- Reuse the Active Storage tests for direct-upload cleanup, unattached blobs, storage service isolation, and attachment lifecycle.

```ruby
class ActionTextAttachableTest < ActiveSupport::TestCase
  test 'resolves an explicitly attachable record from its signed global id' do
    person = people(:one)
    html = %(<action-text-attachment sgid="#{person.attachable_sgid}"></action-text-attachment>)

    content = ActionText::Content.new(html)

    assert_includes content.attachables, person
  end
end
```

The model must support Action Text attachment resolution (for example, by including `ActionText::Attachable` where required). Authorization still belongs in the application's rendering/visibility rules.

### 52.10 Browser behavior, performance, and end-to-end flow

- Use system tests for editing rich text, uploading an embedded attachment, saving, reloading, and verifying rendered output. Prefer labels and accessible selectors over selectors tied to Trix's private DOM.
- Test customized direct-upload progress/error handling in a browser; model tests do not verify JavaScript event behavior.
- Verify failed preview generation or missing image-processing dependencies follows a documented fallback.
- Add measured query/performance assertions for embedded attachables where N+1 behavior is a risk. Use the correct rich-text preload scope for the Rails version and attribute name.
- If the product connects Action Mailbox to Action Text, include one end-to-end application workflow from inbound message through authorized record creation and safe rich-text display. Keep ingress and outbound provider calls fake.

### 52.11 Minitest checklist

- [ ] Inbound helper and raw MIME fixture tests cover routing, authentication, malformed input, and size limits.
- [ ] Sender identity, tenant isolation, and mailbox operation authorization are verified.
- [ ] Duplicate delivery, partial work, retry, bounce, and outbound mail behavior are deterministic.
- [ ] Retention, cleanup, and sensitive-data redaction are covered.
- [ ] Rich-text persistence and browser-visible rendering are both tested where applicable.
- [ ] Sanitization, dangerous URLs, custom partials, and missing/unauthorized attachables are covered.
- [ ] Browser tests validate customized editor/upload behavior without relying on brittle vendor internals.

## 53. Advanced Action Mailer and outbound email testing

Action Mailer testing should distinguish message construction, enqueueing, delivery-job execution, and provider interaction. A test proving that a mailer renders a subject does not prove that a request enqueues it; an enqueue assertion does not prove successful delivery. Keep the delivery adapter fake in normal tests and assert observable application behavior at the boundary that owns it.

### 53.1 Isolate the delivery adapter and delivery state

- Configure the Rails test environment to use the `:test` delivery method (or an isolated fake) so tests never send to a real provider.
- `ActionMailer::TestCase` provides mailer-specific cleanup behavior; for other test classes, understand whether `ActionMailer::Base.deliveries` is reset and isolate it deliberately.
- Do not clear or replace the process-global deliveries collection while parallel tests may be using it.
- Restore global Action Mailer configuration, delivery methods, interceptors, observers, preview interceptors, and queue settings after tests that modify them.
- Keep Active Job on its test adapter when asserting `deliver_later` behavior.

```ruby
class ReceiptMailerTest < ActionMailer::TestCase
  test "builds a message using the test delivery adapter" do
    user = users(:buyer)
    mail = ReceiptMailer.receipt(user)

    assert_equal [user.email], mail.to
    assert_equal "Your receipt", mail.subject
    assert_equal :test, ActionMailer::Base.delivery_method
  end
end
```

Adapt the action and expected adapter to the application's test configuration. Do not switch the global delivery method in an example without restoring it.

### 53.2 Assert meaningful headers and recipient routing

- Assert the product-relevant message headers: `to`, `from`, `cc`, `bcc`, `reply_to`, `return_path`, `subject`, and selected custom headers.
- Verify tenant/account sender identity, reply routing, and notification category. Defaults shared by multiple tenants must not leak one tenant's address or branding into another message.
- Distinguish message headers from the delivery envelope. BCC recipients must not be disclosed to other recipients; test the actual exposed/delivered representation rather than assuming header inspection alone proves privacy.
- Test CR/LF and control characters at the application validation boundary for untrusted subjects, display names, addresses, and custom header values.
- Prefer semantic assertions over comparing the entire encoded email string.

```ruby
class InvitationMailerTest < ActionMailer::TestCase
  test "uses the invitee and inviter reply address" do
    inviter = users(:owner)
    invitation = invitations(:pending)

    mail = InvitationMailer.invitation(invitation)

    assert_equal [invitation.email], mail.to
    assert_equal ["notifications@example.test"], mail.from
    assert_equal [inviter.email], mail.reply_to
  end
end
```

Ensure the fixture's inviter is the same inviter referenced by the invitation in the actual application model.

### 53.3 Test multipart text and HTML representations independently

- When the action has both text and HTML templates, assert multipart behavior and inspect each part's decoded body separately.
- Verify essential facts are consistent across formats: recipient name, amount, date, action URL, and required notification content.
- Assert semantic HTML content and escaped user-controlled values. Avoid brittle full-template snapshots unless exact HTML is a public contract.
- Test single-part fallback only if the application deliberately supports it.

```ruby
class ReceiptMailerTest < ActionMailer::TestCase
  test "renders the same essential receipt facts in both parts" do
    order = orders(:paid)
    mail = ReceiptMailer.receipt(order)

    assert mail.multipart?
    assert_includes mail.text_part.body.decoded, order.number
    assert_includes mail.html_part.body.decoded, order.number
  end
end
```

### 53.4 Cover parameterized mailer inputs and delivery serialization

- Test `with(...)` parameters as explicit inputs, including missing, nil, stale, malformed, and unauthorized values when relevant.
- Keep mailer parameters distinct from action arguments. Assert the intended action, arguments, and parameter set when the delivery is queued.
- Test deleted or inaccessible records at job execution time. Enqueue-time access must not automatically authorize later delivery of sensitive content.
- Prefer small serializable values and stable record identifiers/GlobalID-compatible objects. Do not enqueue request objects, open files, provider clients, or arbitrary runtime state.

```ruby
class TenantMailerTest < ActionMailer::TestCase
  test "uses the supplied tenant sender" do
    tenant = tenants(:acme)
    user = users(:acme_member)

    mail = ReceiptMailer.with(tenant: tenant, user: user).receipt

    assert_equal [user.email], mail.to
    assert_equal [tenant.mail_from], mail.from
  end
end
```

### 53.5 Make generated URLs, locale, and time zone deterministic

- Set a deterministic default URL host/protocol for test. Assert absolute mail links use the expected HTTPS host and tenant/account context.
- Test URL encoding for user-controlled query/path data and avoid dependence on DNS or a browser request host.
- Use an explicit I18n locale for locale-sensitive rendering; check the subject and body together and verify fallback behavior only when defined by the application.
- Use controlled time and explicit time zones for dates, deadlines, and appointment times. Do not depend on the CI machine's local zone or locale.

### 53.6 Verify attachments and inline resources safely

- Assert attachment filename, MIME type, disposition, and decoded content using small synthetic fixtures.
- For inline resources, verify the content ID referenced by HTML corresponds to an inline attachment without asserting generated IDs byte-for-byte.
- Cover missing/unreadable source files, unexpected file types, oversized input, and normalized filenames where those are application responsibilities.
- Verify that sensitive statements/documents are attached only to authorized recipients and are not included in unrelated notifications.
- Test Active Storage authorization/lifecycle in the storage suite; test the mailer's decision to attach the authorized file here.

```ruby
class StatementMailerTest < ActionMailer::TestCase
  test "attaches a PDF statement" do
    mail = StatementMailer.monthly_statement(accounts(:one), file_fixture("statement.pdf").read)
    attachment = mail.attachments.first

    assert_equal "statement.pdf", attachment.filename
    assert_equal "application/pdf", attachment.mime_type
    refute_empty attachment.body.decoded
  end
end
```

Adapt fixture loading and mailer arguments to the application. Keep test files small and controlled.

### 53.7 Separate enqueued email assertions from delivered email assertions

- Use `assert_enqueued_email_with`/`assert_enqueued_emails` for the scheduling contract and `assert_emails`/`deliver_enqueued_emails` for test delivery execution, subject to the Rails version's helper API.
- Test the message object separately for content. An enqueue assertion does not prove that a provider accepted or delivered the email.
- Verify queue, scheduled time, or priority only when part of the operational contract. Use time helpers rather than `sleep`.
- Assert that rejected, unauthorized, duplicate, or opted-out requests do not enqueue mail when that is the intended policy.
- `deliver_later` schedules Active Job work; `deliver_now` executes delivery immediately; test `deliver_later!` deliberately because bang delivery has different semantics.

```ruby
class InvitationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "enqueues one invitation email" do
    assert_enqueued_email_with InvitationMailer, :invitation do
      post invitations_path, params: { email: "guest@example.test" }
    end
  end
end
```

Ensure the application uses the Active Job test adapter. Match parameterized-mailer arguments with `params:`/`args:` when the locked Rails version supports the required helper signature.

### 53.8 Test delayed delivery and execution-time policy

- Assert scheduled delivery time and queue only when the product depends on them. Freeze or travel time to an exact boundary.
- Execute only the relevant mail-delivery job in a test. Avoid draining unrelated jobs and obscuring the source of failure.
- Cover deleted records, changed email addresses, revoked membership, and changed notification preferences between enqueue and execution.
- Verify retry, backoff, discard, and terminal failure behavior for the configured delivery job. Do not blindly retry an ambiguous provider outcome if that can send duplicate mail.
- For an outbox or custom delivery job, test its state transitions and idempotency independently of message rendering.

### 53.9 Verify callbacks and suppression behavior

- Test `before_action`/`after_action` when they change message content or headers, and delivery callbacks when they govern actual delivery.
- Assert the resulting message, delivery outcome, or durable audit record—not just that a callback method ran.
- Test unsubscribe, notification preference, invalid-recipient, and policy suppression rules. Whether suppressed mail is enqueued or rejected before enqueue is a separate product contract.
- Ensure retrying a job does not duplicate callback-driven audit rows or follow-up jobs.
- Assert callback order only when it is an explicit application dependency.

### 53.10 Test interceptors and observers without global-state leakage

- Interceptors modify a message before delivery; observers react after delivery. Test their distinct responsibilities.
- Cover sandbox recipient rewriting in non-production environments and ensure it does not rewrite legitimate production recipients.
- Verify observers record intended metadata without logging bodies, reset links, authentication tokens, attachment contents, or provider secrets.
- Restore global interceptor/observer registrations after tests. Do not allow one test's registration to affect later tests.
- Test preview interceptors separately from delivery interceptors.

### 53.11 Isolate provider adapters and simulate delivery failures

- Keep normal tests on the test adapter. Use a fake adapter, local stub server, or HTTP stubs for provider-specific request/response contracts.
- Assert envelope recipients, sender, message payload, selected provider metadata, and idempotency key where supported.
- Simulate authentication failure, throttling, timeout, connection reset, invalid recipient, provider 4xx/5xx, and malformed responses.
- Distinguish definite rejection from an ambiguous timeout after the provider may have accepted the message. At-least-once job retries may duplicate email; test reconciliation/deduplication policy instead of assuming exactly-once delivery.
- Test configured `raise_delivery_errors` and `perform_deliveries` behavior. Treat `deliver_later!` as a separate code path if the application uses it.
- Keep real credentials out of fixtures, logs, assertion output, and CI artifacts.

### 53.12 Test recipient privacy, authorization, and header-injection defenses

- Authorize the content and recipient before constructing or enqueuing sensitive messages. An email address alone is not proof of access to a record or attachment.
- Cover cross-tenant addresses, changed addresses, revoked access, unsubscribed recipients, and suppression lists according to the application's policy.
- Test CR/LF/control characters in untrusted subject, display name, reply address, custom headers, and URL values at the application boundary.
- Verify private data and secrets are not exposed through recipients, headers, URL query parameters, previews, logs, or exception reporting.
- Ensure unsubscribe/reset links are recipient-scoped and tamper-resistant according to the application's design.
- Prefer explicit policy assertions over coupling to an exact exception raised by the Mail gem.

### 53.13 Test previews separately from delivery

- Test important preview actions return the intended message using synthetic records and safe test addresses.
- Test custom preview paths/interceptors only where configured.
- A preview proves rendering and fixture setup; it does not prove enqueueing, delivery, provider acceptance, or authorization.
- Never use real customer data, active credentials, reset tokens, or private signed URLs in preview fixtures.

### 53.14 Cover bulk fan-out, digests, and recipient partitioning

- Assert the exact intended recipient set, tenant partitioning, per-recipient personalization, and enqueue count for fan-out workflows.
- Test bounded batching/chunking and throttling behavior. Verify duplicate scheduling is prevented where the application promises deduplication.
- Test whether one invalid recipient fails only that recipient or the entire batch according to the documented policy.
- Use controlled time and recipient zones for digest windows and cutoff boundaries. Confirm each digest includes only records the recipient may still access.
- Avoid asserting implementation-specific job arrays when recipient set and delivery semantics are the public contract.

### 53.15 Action Mailer review checklist

- [ ] The test delivery adapter is isolated from all live mail providers.
- [ ] Message headers, sender identity, recipient routing, and tenant context are correct.
- [ ] Multipart text and HTML parts contain consistent essential facts.
- [ ] Parameterized mailers and serialized arguments are covered.
- [ ] URL host/protocol, locale, and time-zone behavior are deterministic.
- [ ] Attachments and inline resources have correct metadata and authorization.
- [ ] Enqueueing and actual delivery are asserted independently.
- [ ] Queue/schedule/retry/failure behavior is deterministic.
- [ ] Callbacks, interceptors, observers, and suppression behavior are covered when customized.
- [ ] Provider contracts and ambiguous outcomes are tested with fakes/stubs.
- [ ] Header injection, recipient privacy, consent/preferences, and secret leakage are covered.
- [ ] Previews use synthetic data and are not treated as delivery tests.
- [ ] Bulk fan-out is bounded, tenant-safe, and duplicate-aware.

## 54. Advanced Rails internationalization (I18n) and localization testing

Minitest localization coverage should verify the application's public locale contract: accepted locale sources, per-request scoping, fallback policy, pluralization, interpolation, formatted values, Rails-generated labels/errors, and Unicode handling. Use the Rails/I18n versions and translation backend resolved by the consuming application; do not assume that every locale follows English plural rules or that application-content translation is part of the I18n catalog.

### 54.1. Test supported and unsupported locales

- Assert the configured `I18n.available_locales`, default locale, and invalid-locale behavior through application behavior.
- Test every locale source that the app supports: path/query parameter, user preference, cookie/session, domain, or `Accept-Language` header.
- Cover precedence when multiple locale sources are present. Use integration tests for routing/controller/middleware behavior rather than directly invoking private methods.
- Assert the actual invalid-locale policy: exception, redirect, or default-locale fallback. Do not write an assertion for `I18n::InvalidLocale` unless the configured application behavior really raises it.
- Verify that untrusted input cannot expand the permitted locale list or disable available-locale enforcement.

```ruby
class LocalizedPagesTest < ActionDispatch::IntegrationTest
  test "renders the requested supported locale" do
    get root_path(locale: :fr)

    assert_response :success
    assert_includes response.body, "Bienvenue"
  end

  test "rejects an unsupported locale" do
    assert_raises(I18n::InvalidLocale) do
      get root_path(locale: :zz)
    end
  end
end
```

Adapt the rejection assertion if the app intentionally redirects or falls back instead of raising.

### 54.2. Protect locale state between tests and requests

- Prefer application code using `I18n.with_locale` around a request or operation. This scopes locale changes and restores the previous value even when the block raises.
- In test setup/teardown, preserve global locale state if a test directly changes it. Do not let one test's locale affect later tests.
- Test sequential requests under different locales in the same integration test. Include a request with no explicit locale after a translated request to catch stale state.
- Test restoration after exceptions and job failures.
- Do not assume locale automatically propagates across threads, processes, jobs, or queues. Assert the explicit application propagation rule.

```ruby
class LocaleScopeTest < ActiveSupport::TestCase
  test "with_locale restores the previous locale" do
    previous_locale = I18n.locale

    I18n.with_locale(:fr) do
      assert_equal :fr, I18n.locale
    end

    assert_equal previous_locale, I18n.locale
  end

  test "with_locale restores locale when the block raises" do
    previous_locale = I18n.locale

    assert_raises(RuntimeError) do
      I18n.with_locale(:fr) { raise "failure" }
    end

    assert_equal previous_locale, I18n.locale
  end
end
```

### 54.3. Audit required translations separately from fallback behavior

- Maintain an explicit list of business-critical keys and check them in each locale that must provide its own translation.
- Use `I18n.exists?(key, locale)` to check key presence without assuming fallback output proves a local translation exists.
- Test fallback-enabled keys separately. A translated page can appear complete while many strings silently come from the default language.
- Include nested, scoped, interpolated, and pluralized keys in the inventory.
- Test missing-translation errors only under the app's configured `raise_on_missing_translations` and exception-handler policy.
- Avoid requiring all Rails framework translations to be duplicated in every application locale.

```ruby
class RequiredTranslationsTest < ActiveSupport::TestCase
  REQUIRED_KEYS = %w[
    navigation.home
    checkout.submit
    checkout.payment_failed
  ].freeze

  SUPPORTED_LOCALES = %i[en fr].freeze

  test "all required keys exist in every release locale" do
    missing = SUPPORTED_LOCALES.flat_map do |locale|
      REQUIRED_KEYS.filter_map do |key|
        [locale, key] unless I18n.exists?(key, locale)
      end
    end

    assert_empty missing, "Missing translations: #{missing.inspect}"
  end
end
```

If some keys are allowed to fall back, keep that set separate from keys that must be defined in every locale.

### 54.4. Assert fallback order and regional overrides

- Verify the configured chain for regional locales, such as a region-specific locale falling back to a language locale and then to the default locale.
- Add a case where the regional key exists and prove it overrides the fallback value.
- Add a missing regional key and prove it resolves to the intended fallback.
- Where multiple fallback candidates contain a key, assert the configured precedence.
- Avoid depending on a backend's undocumented fallback default; configure and test the policy explicitly.

```ruby
class LocaleFallbackTest < ActiveSupport::TestCase
  test "regional locale uses its own translation when present" do
    assert_equal "Expected regional value",
      I18n.t("checkout.delivery_note", locale: :fr_CA)
  end

  test "regional locale falls back for an approved shared key" do
    assert_equal "Example",
      I18n.t("shared.application_name", locale: :fr_CA)
  end
end
```

Replace illustrative key/value pairs with the application's real catalog and configured fallback map.

### 54.5. Test pluralization categories and boundary counts

- Test zero, one, two, and larger values for pluralized messages. Add category boundaries appropriate to each supported language.
- Do not assume `one` and `other` are sufficient for all locales. The default I18n pluralization behavior is not a complete linguistic ruleset for every language.
- Test the actual backend and locale data selected by the application, including `rails-i18n` or custom pluralization rules where used.
- Verify both category selection and interpolation of `count`.
- Test zero-specific wording only when the locale dictionary defines it.

```ruby
class InboxPluralizationTest < ActiveSupport::TestCase
  test "uses singular wording for one message" do
    assert_equal "1 message",
      I18n.t("inbox.messages", count: 1, locale: :en)
  end

  test "uses plural wording for multiple messages" do
    assert_equal "3 messages",
      I18n.t("inbox.messages", count: 3, locale: :en)
  end
end
```

For complex plural systems, use a table of approved expected outputs and boundary counts; do not reuse English expectations across locales.

### 54.6. Test interpolation, missing variables, and HTML safety

- Cover dynamic values containing Unicode, punctuation, whitespace, markup-looking strings, and long text.
- Assert missing interpolation variables follow the configured exception policy.
- Test HTML-safe translation keys (`*_html` or nested `html`) through rendered HTML, with hostile user-controlled interpolation values.
- Translation catalogs are trusted application content only when their write/edit pipeline is controlled. Do not allow untrusted users to author HTML-safe translations.
- Verify dangerous tags, event handlers, script URLs, and malformed markup are handled at the rendering boundary.
- Do not use `raw` in a view simply to satisfy a test.

```ruby
class LocalizedProfileTest < ActionDispatch::IntegrationTest
  test "escapes user-controlled markup inside an HTML translation" do
    user = users(:malicious_name)
    sign_in user

    get profile_path(locale: :en)

    assert_includes response.body, "&lt;img"
    refute_includes response.body, '<img src=x onerror='
  end
end
```

Use the consuming app's authentication helper and fixture. Assert the exact escaping boundary that the rendered page promises.

### 54.7. Verify localized date, time, number, and currency formatting

- Freeze or explicitly construct an instant; set the intended `Time.zone`. Never depend on the CI host's local timezone or current time.
- Test the locale-specific display format separately from the time-zone conversion.
- Cover midnight/day changes, month/year boundaries, leap days, DST transitions, and ambiguous/nonexistent times where relevant.
- Verify decimal/grouping separators, currency placement, precision, negative values, and rounding with the app's actual formats and helpers.
- Prefer assertions through the same Rails/I18n formatting helper used by the UI.

```ruby
class LocalizedFormattingTest < ActiveSupport::TestCase
  test "formats an instant using the selected locale and time zone" do
    instant = Time.utc(2026, 3, 1, 12, 0, 0)

    formatted = I18n.with_locale(:en) do
      Time.use_zone("Asia/Kolkata") do
        I18n.l(instant.in_time_zone, format: :short)
      end
    end

    assert_equal "Mar 01, 05:30 PM", formatted
  end
end
```

The expected string depends on the app's `:short` format. Use a stable locale fixture instead of relying on a platform default.

### 54.8. Cover model labels, validation messages, and forms

- Verify `human_attribute_name`, translated model names, enum labels, and validation messages where Rails I18n conventions are used.
- Exercise form labels and error summaries in integration/system tests; a model-level translated error does not prove the page renders it correctly.
- Test custom full-message formats only when enabled by application configuration.
- Keep interface translations separate from multilingual user content stored in records.
- For Mobility, Globalize, custom translated attributes, or another database-backed translation layer, test persistence/query/fallback/uniqueness/validation contracts using its adapter. Ordinary `I18n.t` assertions are not sufficient.

```ruby
class UserLocalizationTest < ActiveSupport::TestCase
  test "localizes the email attribute label" do
    label = I18n.with_locale(:fr) do
      User.human_attribute_name(:email)
    end

    assert_equal "Adresse e-mail", label
  end

  test "localizes validation messages" do
    user = User.new(email: "invalid")

    I18n.with_locale(:fr) { user.valid? }

    assert_includes user.errors.full_messages,
      "Adresse e-mail n'est pas valide"
  end
end
```

The expected strings must match the application's locale dictionary and validation configuration.

### 54.9. Test localized routes, links, redirects, and canonical metadata

- Assert generated URLs preserve locale in route segments, query parameters, or domains according to the app's policy.
- Cover redirects, pagination, nested resource links, form actions, and navigation across pages.
- Verify default-locale URL behavior and unsupported locale route behavior.
- Use integration tests for externally visible URLs; route helper unit assertions alone do not prove request locale selection.
- Test canonical and alternate-language metadata when the app emits it. Ensure locale switching does not preserve untrusted or irrelevant query parameters.

### 54.10. Test localized templates and Accept-Language negotiation

- When localized template variants exist, test the locale-specific view and the generic fallback view.
- Test `Accept-Language` negotiation only when the app supports it. Include quality values, multiple tags, unsupported tags, and no-header default behavior.
- Assert precedence among route locale, profile preference, cookie/session, domain, and header.
- Keep HTML assertions focused on meaningful translated content, not incidental whitespace or the entire document.

### 54.11. Test Unicode, encoding, normalization, and RTL behavior

- Include accents, combining sequences, non-Latin scripts, emoji, right-to-left text, and mixed-direction input in relevant persistence/display/search/export tests.
- Distinguish bytes, code points, grapheme clusters, and user-perceived characters. Test the application's explicit length rule.
- Test normalization only if the app implements it; do not assume all databases or translation backends normalize Unicode automatically.
- Verify encoding round trips through HTTP, database, mailer, exports, and jobs.
- Use system/browser tests for bidi layout and RTL presentation. String assertions cannot prove the visual layout is correct.

### 54.12. Verify locale propagation in jobs, mailers, and concurrent requests

- Document whether locale comes from explicit job arguments, a user preference, a request context, or execution-time defaults. Test that policy.
- Enqueue under one locale and execute under another to expose accidental reliance on ambient thread state.
- Verify mail subjects, bodies, links, date/number formatting, and time zones under the intended locale.
- Ensure retries and exceptions restore scoped locale state.
- Do not mutate global backend translations in parallel tests. Use isolated fixtures and restore any modified I18n configuration.
- Where concurrent requests are possible, test that each response uses its own requested locale and does not leak state to another request.

### 54.13. Validate catalogs, backend adapters, and release artifacts

- Parse locale files and check required structure/keys in CI. YAML syntax alone does not prove translation completeness.
- Test duplicate/overwritten keys and backend reload/cache invalidation only if the application depends on those behaviors.
- For alternate backends, define adapter contract tests for lookup, interpolation, fallback, pluralization, reload/invalidation, and backend failure.
- Verify locale files are included in packaged gems, containers, and deployment artifacts. Tests running from the checkout can miss missing release files.
- Use catalog linting/auditing for broad key drift; use Minitest for critical application behavior and explicit policy.

### 54.14. Minitest structure and cleanup

- Use `ActiveSupport::TestCase` for model/helper/backend behavior, `ActionDispatch::IntegrationTest` for locale selection and URL behavior, and system tests for rendered RTL/template behavior.
- Prefer `I18n.with_locale` in individual examples. If a test changes global configuration directly, capture and restore the prior value in `teardown` or an `ensure` block.
- Keep assertions explicit: expected locale, key, fallback, formatted output, and request outcome should be clear from the failure message.
- Avoid shared mutable locale fixtures and hidden dependencies on test order.

### 54.15. Review checklist

- [ ] Supported locales, default locale, and invalid-locale policy are explicit.
- [ ] Locale source precedence is tested at the request boundary.
- [ ] Locale state is restored across sequential requests and exceptions.
- [ ] Required keys are audited separately from keys allowed to fall back.
- [ ] Fallback order and local overrides are verified.
- [ ] Pluralization cases reflect each locale's real rules.
- [ ] Interpolation and HTML escaping are covered.
- [ ] Date/time assertions use fixed instants and explicit zones.
- [ ] Currency and number formatting match approved conventions.
- [ ] Model labels, validation errors, forms, and localized views are tested.
- [ ] URLs, redirects, and locale negotiation preserve locale safely.
- [ ] Unicode, normalization, bidi, and export boundaries are covered where relevant.
- [ ] Jobs, mailers, and concurrent requests follow an explicit propagation contract.
- [ ] Translation catalogs and required locale assets are present in release artifacts.

## 55. Advanced Active Record Encryption and sensitive-data persistence testing

Test encrypted persistence at three levels: model behavior, application confidentiality boundaries, and operational key lifecycle. A simple write/read assertion does not establish that secrets stay out of logs, SQL instrumentation, jobs, exports, or exception reports. Use dedicated test keys and never assert fixed ciphertext bytes unless a narrowly scoped compatibility fixture explicitly requires it.

### 55.1 Encrypted attribute round trips

```ruby
require 'test_helper'

class CustomerEncryptionTest < ActiveSupport::TestCase
  test 'round trips an encrypted tax identifier' do
    customer = Customer.create!(tax_identifier: 'TEST-1234')

    assert_equal 'TEST-1234', customer.reload.tax_identifier
    refute_equal 'TEST-1234', customer.reload.read_attribute_before_type_cast(:tax_identifier)
  end
end
```

Prefer public model behavior. Internal storage inspection can be useful for a focused persistence invariant, but avoid coupling broad application tests to ciphertext serialization details.

### 55.2 Deterministic and non-deterministic modes

Test deterministic attributes through the lookup operations the application actually supports. For non-deterministic attributes, test confidentiality and round-trip behavior; do not require equal plaintext values to produce equal ciphertext.

```ruby
class EncryptedLookupTest < ActiveSupport::TestCase
  test 'finds a record using its supported deterministic attribute' do
    user = User.create!(email: 'person@example.test')

    assert_equal user, User.find_by(email: 'person@example.test')
  end

  test 'does not assume arbitrary query support for randomized attributes' do
    first = User.create!(private_note: 'same text')
    second = User.create!(private_note: 'same text')

    assert_equal 'same text', first.reload.private_note
    assert_equal 'same text', second.reload.private_note
  end
end
```

Do not assume encrypted attributes support arbitrary `LIKE`, range, ordering, or SQL-function operations. Verify case-folding and normalization policy explicitly, including database uniqueness constraints where concurrent writes matter.

### 55.3 Key configuration and environment separation

Use dedicated test credentials, fail-fast configuration validation, and secret-safe test output. Never load production encryption keys in test or CI environments. Prefer testing a configuration policy or injected key provider rather than printing or comparing raw secret material in failure output.

```ruby
class EncryptionConfigurationTest < ActiveSupport::TestCase
  test 'test environment has an encryption key configured' do
    assert Rails.application.config.active_record.encryption.primary_key.present?
    assert Rails.application.config.active_record.encryption.deterministic_key.present?
    assert Rails.application.config.active_record.encryption.key_derivation_salt.present?
  end
end
```

The exact configuration accessors depend on the Rails version and application setup. Keep key material out of fixtures, snapshots, logs, and generated test artifacts.

### 55.4 Rotation and previous encryption schemes

Test old-data readability while a previous scheme is configured, new writes under the active scheme, and safe removal of old schemes only after migration verification. Historical fixtures must actually have been produced with the old test key/scheme; fixtures regenerated under current keys do not prove compatibility.

```ruby
class EncryptionRotationTest < ActiveSupport::TestCase
  test 'reads a historical encrypted fixture during rotation' do
    record = LegacyEncryptedRecord.find(legacy_encrypted_records(:historical).id)

    assert_equal 'legacy-value', record.secret
  end
end
```

Test backfill jobs separately for bounded batches, progress, retry, idempotency, and interruption recovery. Do not assume key rotation automatically rewrites every row.

### 55.5 Tenant and encryption-context isolation

Where keys or encryption contexts vary by tenant, verify that tenant context is selected from trusted server-side identity and cannot be supplied by a request parameter. Test application authorization separately from cryptographic key-provider behavior.

```ruby
class TenantEncryptedDataTest < ActiveSupport::TestCase
  test 'scopes encrypted records to the active tenant' do
    secret = tenant_secrets(:alpha_private)
    Current.tenant = tenants(:beta)

    refute_includes TenantSecret.where(tenant: Current.tenant), secret
  ensure
    Current.reset
  end
end
```

### 55.6 Serialization, exports, and background jobs

Test encrypted attributes across serializers, API representations, job arguments, and exports. Prefer passing record identifiers or opaque references to jobs instead of plaintext secrets. Verify that public exports omit confidential fields and that authorized internal consumers receive only the required data.

```ruby
class UserExportTest < ActiveSupport::TestCase
  test 'omits encrypted recovery codes from public exports' do
    user = users(:with_recovery_code)

    payload = UserExporter.new(user).as_json

    refute payload.key?('recovery_code')
    refute_includes payload.to_json, 'private-code'
  end
end
```

### 55.7 Logs, SQL instrumentation, and error reporting

Use unique sentinel values and exercise success and failure paths. Assert the sentinel is absent from application logs, SQL text/binds, exception messages, tracing attributes, and audit events unless a specifically authorized sink is designed to contain it.

```ruby
class EncryptedDataRedactionTest < ActiveSupport::TestCase
  test 'does not write plaintext secrets to application logs' do
    record = users(:ordinary)
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    original_logger = Rails.logger
    Rails.logger = logger

    record.update!(recovery_code: 'SENTINEL-SECRET')
    logger.flush

    refute_includes output.string, 'SENTINEL-SECRET'
  ensure
    Rails.logger = original_logger if original_logger
  end
end
```

For SQL instrumentation, subscribe to the relevant Active Support notification and inspect both statement text and bind values. Encryption does not automatically redact request logs, exception reporters, traces, or application-defined audit payloads.

### 55.8 Corrupt ciphertext and unavailable keys

Specify a controlled failure contract for malformed ciphertext, missing keys, unsupported message versions, and key-provider outages. Do not silently turn undecryptable values into empty strings or overwrite them during reads.

```ruby
class EncryptedReadFailureTest < ActiveSupport::TestCase
  test 'does not silently accept unreadable encrypted data' do
    record = encrypted_profiles(:corrupt_payload)

    assert_raises(ActiveRecord::Encryption::Errors::Decryption) do
      record.secret
    end
  end
end
```

Exception types and translation behavior are version- and application-dependent. If the application maps framework exceptions to domain errors, assert the domain contract at the application boundary.

### 55.9 Migration and rollout coverage

Test schema changes and data compatibility through the rollout phases: preparation, dual-read, encrypted writes, backfill, verification, and legacy plaintext removal. Include interrupted batches, reruns, partial failure, and rollback constraints. Verify representative historical records, not just the schema version.

### 55.10 Review checklist

- [ ] Encrypted attributes round-trip and remain authorization-protected.
- [ ] Query behavior matches the configured encryption mode.
- [ ] Tests do not rely on stable randomized ciphertext.
- [ ] Test keys are isolated from production credentials.
- [ ] Historical fixtures validate previous-scheme readability.
- [ ] Rotation and backfill are resumable and idempotent.
- [ ] Tenant context is server-controlled and isolated.
- [ ] Plaintext sentinels are absent from logs, SQL binds, errors, exports, and job payloads.
- [ ] Corrupt data and unavailable keys produce controlled failures.
- [ ] Concurrency-sensitive uniqueness is enforced at the database layer.
- [ ] Examples are checked against the consuming application's locked Rails version.

## 56. Advanced Rails credentials, secrets, and key-management testing

### 56.1. Make secret resolution an explicit test contract

Test the application's public configuration interface rather than depending on Rails credential internals. Define the source precedence for encrypted credentials, environment overrides, and any external secret manager. Cover required versus optional values, blank values, malformed data, wrong types, and behavior when a mandatory secret is missing.

```ruby
class GatewayConfigurationTest < ActiveSupport::TestCase
  test "rejects a missing required key" do
    assert_raises(Payments::ConfigurationError) do
      Payments::GatewayConfiguration.new(
        endpoint: "https://gateway.test.invalid",
        api_key: nil
      )
    end
  end

  test "accepts an explicitly supplied test key" do
    configuration = Payments::GatewayConfiguration.new(
      endpoint: "https://gateway.test.invalid",
      api_key: "synthetic-test-key"
    )

    assert_equal "https://gateway.test.invalid", configuration.endpoint
    assert_equal "synthetic-test-key", configuration.api_key
  end
end
```

Do not put real secrets into fixtures, recorded HTTP cassettes, test output, or exception assertions.

### 56.2. Isolate process environment changes

`ENV` is process-global. Restore it even when an assertion fails, and avoid parallel tests that mutate the same variable in a shared process.

```ruby
class CredentialResolverTest < ActiveSupport::TestCase
  test "uses the documented environment override" do
    key = "PAYMENTS_API_KEY"
    original = ENV[key]

    begin
      ENV[key] = "synthetic-override"
      resolver = Payments::CredentialResolver.new(
        credentials: { payments: { api_key: "credential-value" } }
      )

      assert_equal "synthetic-override", resolver.api_key
    ensure
      ENV[key] = original
    end
  end
end
```

Also test the no-override branch and the case where the variable exists but is blank. If configuration is cached, verify the documented reload boundary rather than clearing undocumented framework state.

### 56.3. Exercise encrypted credentials safely

For tests that need to prove Rails can decrypt an environment-specific credentials file, create a temporary application or subprocess with synthetic files and keys. Cover valid pair, missing key, wrong key, unreadable file, malformed encrypted payload, and missing required entry. Do not alter a developer's real `config/master.key`, production credential file, or shared CI environment.

- Assert safe boot failure and no plaintext leakage.
- Keep `RAILS_MASTER_KEY` out of source control and test reports.
- Confirm the test process does not fall back to a production secret source.
- Avoid running interactive `credentials:edit` from an automated test.
- Verify a clean-process boot without a developer-local master key.

### 56.4. Test secret-manager adapters independently

Use a fake provider at the adapter boundary. Cover successful lookup, requested version, missing secret, revoked access, timeout, throttling, unavailable provider, malformed response, and recovery. Assert bounded retries and that authorization headers are never included in error details.

### 56.5. Test key rotation and compatibility windows

Model rotation as a sequence: old key active; new key introduced; reads accept approved old and new versions; new writes use the new key; dependent data is migrated or expires; old key is retired. Assert each transition, unknown key IDs, revoked versions, and restart behavior. Coordinate encrypted attribute compatibility with the dedicated Active Record Encryption section instead of relying on ciphertext equality here.

### 56.6. Prove secret redaction

Use a synthetic canary string, trigger failures, and inspect captured logs, notification payloads, job arguments, exception messages, and error-reporting adapters. The canary must not appear. Assert safe context remains available, such as provider name, request ID, and error category.

### 56.7. CI and deployment boundaries

- Unit/integration tests use dedicated test-only values.
- CI jobs receive the fewest secrets possible and do not receive production access.
- Check credential-file existence or decryptability without printing content.
- Keep deployment permission and secret-store smoke tests separate from routine test suites.
- Test rotation rollback and retry procedures in an isolated environment.

### 56.8. Review checklist

- [ ] Secret precedence and environment-specific policy are explicit.
- [ ] `ENV` changes are restored in `ensure`.
- [ ] Missing, malformed, revoked, and unavailable secrets fail safely.
- [ ] Master-key tests use temporary files and synthetic keys.
- [ ] Rotation windows and old-key retirement are verified.
- [ ] Canary secrets are absent from logs, errors, jobs, and CI output.
- [ ] Tests cannot contact production secret stores.

## 57. Advanced database migration, schema evolution, and production-safe migration testing

### 57.1. Treat migrations as database transitions

Migration tests need an isolated database/schema and should use the same database engine as production for adapter-sensitive behavior. SQLite tests are not substitutes for PostgreSQL/MySQL lock, index, constraint, collation, and DDL behavior.

Cover fresh schema creation, historical upgrades, forward migration, supported rollback, schema dump, migration bookkeeping, foreign keys, unique/check constraints, nullability, defaults, precision, and adapter-specific DDL.

### 57.2. Execute migration tests against disposable schemas

Do not migrate the normal application test database backward and forward from arbitrary examples. Provision an isolated schema/database, prepare the pre-migration shape, run the migration, assert schema and data, then drop the resource even after failure.

```ruby
class AddReferenceToInvoicesMigrationTest < ActiveSupport::TestCase
  test "migration adds the account reference contract" do
    migration = AddReferenceToInvoices.new
    migration.migrate(:up)

    connection = ActiveRecord::Base.connection
    assert connection.column_exists?(:invoices, :account_id)
    assert connection.index_exists?(:invoices, :account_id)
    assert connection.foreign_key_exists?(:invoices, :accounts)
  end
end
```

This example assumes the test has prepared an isolated schema containing the pre-migration tables. It is not safe to run against the shared test schema. Use a disposable database or schema and guarantee teardown.

### 57.3. Forward, rollback, and irreversible behavior

For reversible migrations, verify both directions against representative rows. For irreversible transformations, verify that rollback raises the documented error and record the supported recovery procedure. Recreating an old column is not a rollback if the original data cannot be reconstructed.

Test null/default changes with existing rows, uniqueness constraints with duplicates, foreign keys with orphan records, and data transformations containing null or malformed legacy values.

### 57.4. Expand/contract and mixed-version compatibility

Test the transitional period in which old and new application versions may run together. An additive expansion should not break old code; transitional code should tolerate old and new values; backfills should be safe to resume; reads should switch only after verification; destructive cleanup should happen after old versions are retired.

### 57.5. Backfill properties

Backfills must be bounded, idempotent, restartable, and safe under concurrent writes. Test stable cursor ordering, duplicate execution, failures midway through a batch, checkpoint durability, stale-source detection, already-migrated rows, and no giant all-table transaction. Assert progress metrics without logging row contents or sensitive attributes.

### 57.6. Adapter-specific migration tests

Run critical DDL tests on the production database engine. For PostgreSQL, cover concurrent index creation and its transaction constraints, lock timeouts, partial indexes, and constraint validation. For MySQL/MariaDB, test supported online DDL and locking behavior. Strong Migrations can catch known hazards, but it does not establish safety at production scale; review explicit bypasses.

### 57.7. Schema and migration history checks

- Build a clean database from the schema dump.
- Verify every configured database has the expected migration history.
- Detect schema changes without corresponding migrations or dumps.
- Keep already-deployed migration files immutable by policy.
- Test migration paths independently for primary, secondary, and engine databases.
- Ensure setup does not depend on seed data.

### 57.8. Review checklist

- [ ] Destructive migration tests use disposable resources.
- [ ] CI represents production database semantics.
- [ ] Existing rows, legacy values, and constraint conflicts are covered.
- [ ] Rollback and irreversible behavior are documented.
- [ ] Backfills are bounded, repeatable, and checkpoint-safe.
- [ ] Mixed application versions remain compatible during rollout.
- [ ] Lock/index/constraint behavior is tested on the production adapter.

## 58. Advanced multi-database, sharding, replica, and connection-switching testing

### 58.1. Verify database routing explicitly

Test connection ownership, role, and shard for each model path. Include writer/reader routing, replica lag, tenant shard resolution, unknown tenants, read-only behavior, role restoration, connection failure, and database task coverage. Do not assume every request or every read is safe to send to a replica.

### 58.2. Verify block-scoped role switching

Use the application's abstract connection class and a configured reading role. Assert both the behavior inside the block and restoration afterward.

```ruby
class DatabaseRoleRoutingTest < ActiveSupport::TestCase
  test "reading role prevents writes and restores the prior role" do
    previous_role = ApplicationRecord.current_role

    ApplicationRecord.connected_to(role: :reading, prevent_writes: true) do
      assert_equal :reading, ApplicationRecord.current_role
      assert_raises(ActiveRecord::ReadOnlyError) do
        Account.create!(name: "must-not-write")
      end
    end

    assert_equal previous_role, ApplicationRecord.current_role
  end
end
```

Role names, adapter enforcement, and exception classes depend on the configured Rails version. Also enforce read-only permissions at the database level; a Rails-side guard alone is insufficient.

### 58.3. Shard and tenant isolation

Create identifiable fixtures on at least two shards. Exercise the actual request or job resolver and assert that a tenant can only observe its assigned shard. Cover unknown tenants, malformed host/header values, attempted tenant switching mid-request, and restoration after exceptions. Never silently fall back to a default shard on an invalid tenant mapping.

### 58.4. Replica lag and read-after-write policy

Test the application's consistency policy: newly written records use the writer during the configured stickiness window; stale-tolerant pages may read a replica; critical authorization and financial decisions use sufficiently current data; failed replicas follow the documented fallback or failure policy. Use deterministic replica state rather than arbitrary sleeps.

### 58.5. Cross-database transactions and retries

Transactions do not become globally atomic merely because two models use the same Rails process. Test partial commit, retry, idempotency, outbox/inbox, and compensation for workflows spanning connection pools. Assert the actual recoverable invariant, not fictional cross-database rollback.

### 58.6. Parallel tests and database tasks

Give each worker isolated database resources for every configured database/shard. Assert cleanup and migration setup for primary, secondary, and engine databases. Test all schema dumps and task paths from a clean environment.

### 58.7. Review checklist

- [ ] Writer/reader/shard routing is verified through the real application path.
- [ ] Read-after-write behavior and replica lag policy are explicit.
- [ ] Invalid tenant resolution fails closed.
- [ ] Read-only access is enforced by the database as well as the app.
- [ ] Role/shard state restores after exceptions.
- [ ] Cross-database partial failure is recoverable and idempotent.
- [ ] Parallel workers isolate every configured database.

## 59. Advanced Rails authorization policy and permission-regression testing

### 59.1. Start with an actor/action/resource matrix

Define expected access for anonymous, member, owner, administrator, suspended, revoked, and cross-tenant actors. Cover object operations, collection scopes, field visibility, nested resources, exports, jobs, GraphQL, channels, and downloads. Include explicit negative cases for every sensitive allow case.

### 59.2. Test policy decisions without stubbing the decision

```ruby
class InvoicePolicyTest < ActiveSupport::TestCase
  test "member can view an invoice in their account" do
    account = accounts(:primary)
    user = users(:member)
    invoice = invoices(:primary_account_invoice)

    assert InvoicePolicy.new(user, invoice).show?
  end

  test "member cannot view another account invoice" do
    user = users(:member)
    invoice = invoices(:other_account_invoice)

    refute InvoicePolicy.new(user, invoice).show?
  end
end
```

Keep fixtures explicit about account ownership. If the app uses Pundit, test its policy scope contract as well as predicates; if it uses another library or custom policies, use that framework's actual interface.

### 59.3. Test collection scopes and data leakage

Assert the authorized collection contains exactly the visible records. Also verify pagination totals, search results, exports, and counts do not include hidden records. Test same-tenant and cross-tenant records with overlapping or guessable identifiers.

### 59.4. Test the request boundary

A passing policy test does not prove every controller action calls the policy. Exercise protected routes with authorized and unauthorized users. For a denial, assert the response and prove that the record was not changed and no job, broadcast, mail, or external call was triggered.

If Pundit verification hooks are configured, test that the application applies `verify_authorized` or `verify_policy_scoped` where intended. Those hooks are safeguards, not authorization enforcement by themselves.

### 59.5. Test state transitions and revocation

Cover membership removal, role downgrade, account suspension, ownership transfer, revoked sessions/tokens, and policy changes during an active session. Authorization caches must be invalidated when any decision input changes. Test stale cached allow decisions explicitly.

### 59.6. Test non-request entry points

Jobs, service objects, exports, GraphQL fields, Action Cable subscriptions, and file downloads can bypass controller filters. Test their authorization boundary directly. Ensure an unauthorized action causes no persisted mutation or external side effect.

### 59.7. Review checklist

- [ ] Authorization matrix covers actor, action, resource, and tenant.
- [ ] Policy predicates and collection scopes have independent tests.
- [ ] HTTP endpoints prove authorization is invoked.
- [ ] Denied operations have no state changes or side effects.
- [ ] Privilege transitions revoke access immediately according to policy.
- [ ] Cached authorization decisions are invalidated correctly.
- [ ] Background jobs and non-HTTP entry points enforce authorization.

## 60. Advanced Rails performance, query-budget, allocation, and N+1 regression testing

### 60.1. Protect observable performance contracts

Use a stable operation boundary and representative data. Useful checks include query budgets, N+1 growth, bounded allocations, pagination memory behavior, cache hit/miss cost, and benchmark trends. Avoid tight wall-clock assertions in ordinary unit tests.

### 60.2. Use Rails query assertions where supported

Recent Rails versions expose query assertion helpers such as `assert_queries_count` and `assert_no_queries`; verify availability and semantics against the application's locked Rails version. Keep setup outside the measured block.

```ruby
class InvoiceLookupPerformanceTest < ActiveSupport::TestCase
  test "loads the invoice in one query" do
    invoice = invoices(:one)

    assert_queries_count(1) do
      Invoice.find(invoice.id)
    end
  end
end
```

Exact query budgets depend on the measured boundary, adapter, and Rails version. If the project needs a flexible budget or custom filtering, subscribe to `sql.active_record` and explicitly ignore schema, transaction, and cached events as appropriate.

### 60.3. Detect N+1 query growth

Exercise the actual rendering or serialization path with zero, one, and multiple records. Verify query count remains bounded as collection size grows when associations are preloaded. Include nested associations, policy scopes, and conditional rendering. Disable or control query caching so cached repeated reads do not hide N+1 behavior.

Do not assert every SQL statement emitted by Rails. Assert a meaningful budget and the expected association-loading contract.

### 60.4. Allocation and retained-memory checks

```ruby
class InvoiceExportAllocationTest < ActiveSupport::TestCase
  test "keeps allocations within the measured budget" do
    records = Array.new(100) { |index| Invoice.new(number: "INV-#{index}") }
    GC.start
    before = GC.stat(:total_allocated_objects)

    InvoiceExportBuilder.new(records).call

    allocated = GC.stat(:total_allocated_objects) - before
    assert_operator allocated, :<, 25_000
  end
end
```

The threshold is illustrative and must be established on the supported Ruby/Rails runtime. Avoid RSS assertions in routine tests. For memory leaks, use repeated operations in a subprocess and compare trends after controlled GC rather than relying on a single measurement.

### 60.5. Benchmarking and large-data behavior

Use a production-like database and indexes, representative dataset sizes, repeated samples, warm-up where appropriate, and recorded runtime metadata. Separate benchmark jobs from deterministic correctness tests. Test pagination, cursor ordering, streaming exports, and bounded batches without materializing the entire dataset.

### 60.6. Cache state and parallelism

Measure cold and warm cache behavior separately. Ensure test namespaces are worker-specific and do not clear shared cache keys used by other workers. Keep benchmark fixtures and background cleanup from polluting the measured block.

### 60.7. Review checklist

- [ ] Query measurement excludes unrelated setup intentionally.
- [ ] Query budgets are based on stable behavior, not incidental framework statements.
- [ ] N+1 tests use realistic multi-record data and actual consumer paths.
- [ ] Allocation thresholds are measured on supported runtimes.
- [ ] Benchmarks use repeated samples and separate CI policy.
- [ ] Large result paths are paginated/streamed with bounded memory.
- [ ] Cache state is deterministic and parallel-safe.

## 61. Advanced Rails engine, plugin, and reusable component integration-contract testing

### 61.1. Use the dummy app, then verify real host contracts

The engine dummy application is a controlled host for unit, request, routing, and integration tests. It does not prove compatibility with all consuming applications. Add host-app contract tests for authentication, middleware, routes, database configuration, assets, and other integration points.

### 61.2. Test mounted routes and route isolation

The Rails engine guide demonstrates that integration tests run through the dummy host and must use the engine route set where appropriate.

```ruby
module Billing
  class InvoicesControllerTest < ActionDispatch::IntegrationTest
    include Billing::Engine.routes.url_helpers

    setup do
      @routes = Billing::Engine.routes
    end

    test "serves the invoice index" do
      get invoices_path
      assert_response :success
    end
  end
end
```

Also test the host mount path, host route collisions, engine/host helper distinction, namespaced models, polymorphic URLs, and redirects. Include at least one test through the actual mounted path in the dummy application's routes.

### 61.3. Initializers, configuration, and middleware

Test default configuration, host overrides, invalid values, initializer ordering, and middleware behavior. Ensure loading the engine does not make network calls or mutate external systems. Verify middleware preserves request IDs, authentication context, exception handling, and security headers. Avoid coupling tests to private framework stack internals unless ordering is an explicit public contract.

### 61.4. Migrations and install tasks

Run migration installation against a temporary host application and disposable database. Verify files are copied once, ordering is preserved, and existing host migrations are not overwritten. Test namespace/table prefixes, missing installation behavior, task prerequisites, and repeated task invocation.

### 61.5. Generators, assets, and locales

Run generators in a temporary directory and assert namespace, output paths, defaults, and repeat behavior. Ensure engine assets do not collide with host assets. Verify locale load paths, engine defaults, and host override precedence.

### 61.6. Optional dependencies and compatibility

Test optional dependency absent/present paths, clean require behavior, minimum supported Ruby/Rails versions, relevant adapter versions, and host configuration variants. Make the supported compatibility matrix executable in CI rather than leaving it as prose.

### 61.7. Build and install the actual gem

Build the gem and inspect its manifest. Install it into an isolated bundle or temporary host application, then boot and exercise a minimal integration path. Verify runtime dependencies, migrations, generators, assets, locales, license, and documentation are included. A source checkout or path dependency does not validate the packaged artifact.

### 61.8. Review checklist

- [ ] Dummy app exercises the mounted engine and route set.
- [ ] Host contract tests cover middleware/auth/database integration.
- [ ] Route and namespace collisions are tested.
- [ ] Migration and task installation is repeatable and safe.
- [ ] Generators run only in temporary host applications.
- [ ] Assets and locale overrides are tested.
- [ ] Optional dependency paths and compatibility matrix run in CI.
- [ ] Built gem is installed and tested as a consumer would use it.

## 62. Advanced CLI, Rake task, and Rails command-entry testing

A command-line feature includes parsing, dispatch, process I/O, exit status, environment, and sometimes Rails boot. Test these as separate contracts. Keep the main command behavior in fast in-process tests, add subprocess tests for the real executable, and reserve Rails boot/runner tests for behavior that actually depends on the application context.

### 62.1. Separate command-object tests from process tests

Use three levels:

- **In-process tests** for parsing, validation, collaborator calls, prompt logic, and output formatting.
- **Subprocess tests** for executable path, process exit status, stdout/stderr, environment, working directory, and stdin.
- **Rails command smoke tests** for application boot, command/task registration, and `runner` behavior.

Do not spawn a process for every parser example. A process test is slower and should prove a process-level contract that an in-process test cannot.

### 62.2. Keep OptionParser tests deterministic

Pass a fresh argument array to each test. `OptionParser#parse!` removes recognized options from the array it parses, so do not share one mutable `ARGV` fixture between tests. Inject `StringIO` streams and collaborators into the command object instead of globally replacing `$stdin`, `$stdout`, or `$stderr`.

Cover defaults, short/long flags, required/optional option values, repeated flags, allowed values, positional arguments, unknown options, missing arguments, `--help`, `--`, filenames beginning with a dash, empty input, and Unicode paths. Assert that help does not call the command's main collaborator. Keep parser validation separate from the export/import operation itself.

```ruby
# The application's test helper loads Minitest; these helpers add the mock
# integration and the standard-library stream used by this example.
require "minitest/mock"
require "stringio"

class ExportCommandTest < Minitest::Test
  def setup
    @out = StringIO.new
    @err = StringIO.new
    @exporter = Minitest::Mock.new
    @command = ExportCommand.new(out: @out, err: @err, exporter: @exporter)
  end

  def test_passes_parsed_options_and_positional_path
    @exporter.expect(:call, true, [{ format: "json", input: "reports/weekly.csv" }])

    status = @command.run(["--format", "json", "reports/weekly.csv"])

    assert_equal 0, status
    @exporter.verify
    assert_empty @err.string
  end
end
```

`ExportCommand` is an illustrative application class. Its constructor and `run` interface are not provided by Minitest; adapt the test to the actual command object. Prefer a recording fake when the collaborator's call shape is complex or when a mock would make the test brittle.

### 62.3. Assert stdout, stderr, and exit status separately

For success, assert the documented result appears on stdout, stderr is empty or contains only documented warnings, and the returned/observed status is successful. For failures, assert a non-zero status and a useful diagnostic on stderr without leaking secrets. Do not rely on a log message to prove a task failed safely; inspect the relevant state too.

Avoid snapshotting every byte of help output unless exact formatting is a public compatibility contract. Prefer stable usage lines, option names, and meaningful error fragments. Verify quiet/verbose modes do not mix diagnostics into machine-readable JSON or CSV output.

### 62.4. Run the actual executable with Open3

Use `Open3.capture3` with an executable and separate arguments. It returns stdout, stderr, and a `Process::Status`. Supply a controlled environment and explicit working directory. A command string built from user input can invoke shell parsing; use the argument form instead.

```ruby
class ExportExecutableTest < ActiveSupport::TestCase
  test "prints JSON and exits successfully" do
    stdout, stderr, status = Open3.capture3(
      { "RAILS_ENV" => "test" },
      RbConfig.ruby,
      Rails.root.join("bin/export").to_s,
      "--format", "json",
      chdir: Rails.root.to_s
    )

    assert_predicate status, :success?
    assert_empty stderr
    assert_includes JSON.parse(stdout).keys, "records"
  end
end
```

This example assumes a Ruby script, a bootable Rails application, and a JSON output contract containing `records`. Adapt it to the real command. A native executable should be invoked directly. Add a bounded timeout in the process harness where a hang is possible, and ensure a timed-out child is terminated and reaped. Keep subprocess tests few and focused.

Test failure status, invalid flags, unreadable files, missing dependencies, empty output, and diagnostics. Assert stdout and stderr independently; merged output can hide a broken contract.

### 62.5. Isolate process environment and filesystem state

Use `chdir:` and a minimal explicit environment hash. Create input/output files under `Dir.mktmpdir`; do not rely on the developer's current directory, home directory, shell profile, locale, timezone, or global executable path. Assert only the environment variables the command promises to read or set. Do not snapshot the entire parent process environment.

When in-process tests must modify `ENV`, `ARGV`, `$stdin`, `$stdout`, `$stderr`, or the current directory, restore the original state in `ensure`/`teardown`, including when assertions fail. Avoid process-global mutation in parallel tests; dependency injection or a subprocess is safer.

### 62.6. Test prompts and stdin without requiring a terminal

For unit tests, pass a `StringIO` as input. Cover valid/invalid answers, blank input, EOF, confirmation defaults, and retry limits. For subprocess tests, pass `stdin_data:` to `Open3.capture3` and assert the resulting output/status. Use a PTY only when the behavior under test depends on terminal detection, password masking, color, or job control; a pipe does not emulate a terminal.

### 62.7. Test Rake task contracts with an isolated application

Verify task names/namespaces, argument mapping, prerequisite ordering, and observable side effects. `Rake::Task#invoke` follows the task lifecycle and invokes prerequisites; `#execute` calls the task actions directly and does not prove the normal prerequisite path. Choose the method according to the behavior being tested.

Rake tasks remember that they have already been invoked. A second `invoke` normally skips an already-invoked task. `reenable` resets the task invocation state; prerequisites that must run again may need to be reenabled too. Use a fresh `Rake::Application` for each isolated test and restore the previous application during teardown.

```ruby
class DailyReportTaskTest < ActiveSupport::TestCase
  def setup
    @previous_application = Rake.application
    Rake.application = Rake::Application.new
    Rake.application.init
    @calls = []

    calls = @calls
    dsl = Object.new.extend(Rake::DSL)
    dsl.instance_eval do
      namespace :reports do
        task :daily, [:period] do |_task, args|
          calls << args[:period]
        end
      end
    end
  end

  def teardown
    Rake.application = @previous_application
  end

  def test_passes_the_period_argument
    Rake::Task["reports:daily"].invoke("2026-12")

    assert_equal ["2026-12"], @calls
  end
end
```

This isolated definition tests Rake argument/invocation semantics. It does not prove the application's real `.rake` file is loaded or its Rails task registration works. Add a separate smoke test that loads the real task file or boots the application and verifies the actual task is registered.

### 62.8. Prevent task-state and global Rake leakage

Restore `Rake.application` even if setup, task execution, or assertions fail. Do not clear tasks on the shared suite application unless the test owns that application. Repeatedly loading a task file into the same application can append actions or retain invocation state; a fresh application is often safer.

Test repeat invocation intentionally. If the task must run once, assert that contract. If it must run again, explicitly reenable it and any prerequisite whose execution must repeat. Do not add `reenable` as a blanket cleanup step because it changes the behavior under test.

### 62.9. Test Rails commands and runner without touching external systems

Set `RAILS_ENV=test` explicitly in subprocesses. `bin/rails runner` executes code in the Rails application context; use it only when application boot and integration are the behavior under test. Prefer a harmless test script or known output, not an arbitrary maintenance script that can write to shared data.

For custom commands, test parsing and dispatch in process, then add a narrow boot test for command discovery/registration. For generators, test generated files and executable modes, followed by a smoke test in a temporary or dummy application. Do not point maintenance/database tasks at development, staging, or production databases during tests.

### 62.10. Destructive task safeguards and dry-run contracts

For import, export, cleanup, maintenance, and migration tasks, test that dry-run performs no writes, deletes, external calls, or enqueues. Verify a missing or refused confirmation is a no-op. Check environment guards before side effects, safe tenant/account scope defaults, idempotent retries, partial-failure recovery, and correct exit status. Verify persisted state, file state, and job queue state; an informational log is not proof of safety.

### 62.11. Test Rake file tasks without sleeping

Create source/destination files in a temporary directory. Use `File.utime` to create controlled timestamp relationships and assert the documented file-task behavior. Avoid arbitrary `sleep` calls; filesystem timestamp precision differs across filesystems and operating systems. Keep timestamp dependency tests separate from business logic and use timestamps with a sufficient margin.

### 62.12. Verify installed gem executables and package contents

A passing test from the source checkout does not prove the packaged artifact includes its executable and task files. Build the gem/package in a temporary directory, inspect package contents, install into an isolated bundle or gem home, and run the installed command. Verify executable mode, require paths, runtime dependencies, and behavior when optional integrations are absent. Keep package tests in a small integration tier.

### 62.13. Command-boundary security cases

Treat arguments, environment values, filenames, task arguments, and stdin as untrusted. Test shell metacharacters as literal data, path traversal and symlink escapes, invalid encodings, oversized input, and secret redaction. Use `Open3` argument arrays rather than shell-interpolated command strings. Canonicalize and constrain paths to the intended root. A `--force` flag or missing scope must not bypass authorization or environment guards.

### 62.14. CLI/Rake/Rails command review checklist

- Are command-object tests fast and process tests limited to actual process contracts?
- Does each parser test use a fresh argument array?
- Are stdout, stderr, and exit status asserted separately?
- Do subprocesses use explicit executable/arguments, environment, working directory, and temporary files?
- Are stdin, timeouts, and child-process cleanup deterministic?
- Is `Rake.application` restored and task invocation/prerequisite state isolated?
- Is the actual task file/command registration verified separately from an in-memory task definition?
- Do destructive tasks prove dry-run, refusal, environment guard, and idempotent failure behavior?
- Are installed package executables tested independently of source-checkout behavior?
- Are secrets and user-controlled paths protected from diagnostics and command injection?

### 62.15. Sources and version-sensitive API boundaries

- [Rake::Task API](https://ruby.github.io/rake/Rake/Task.html) — prerequisites, invocation lifecycle, task state, and `reenable`.
- [Rakefile documentation](https://github.com/ruby/rake/blob/master/doc/rakefile.rdoc) — task DSL, namespaces, arguments, and file tasks.
- [Rails Command Line Guide — Rails 8.1](https://guides.rubyonrails.org/v8.1/command_line.html) — Rails commands and `runner` application context.
- [Ruby OptionParser tutorial](https://docs.ruby-lang.org/en/master/optparse/tutorial_rdoc.html) — parsing, `parse!`, help, and invalid options.
- [Ruby Open3 API](https://docs.ruby-lang.org/en/master/Open3.html) — process streams, argument forms, environment, and exit status.

Confirm exact APIs against the consuming application's Ruby, Rake, and Rails versions. The examples use Rails test-case classes and Ruby standard-library interfaces; they are not a claim that these libraries are direct dependencies of every repository.

## 63. Advanced Rails boot, initialization, Zeitwerk autoloading, and reload lifecycle testing

Some Rails defects appear only during application boot, eager loading, constant resolution, initializer execution, or code reload. Keep unit tests fast, but add a small number of lifecycle tests in a real or isolated Rails application. Do not attempt to emulate Rails reload behavior by manipulating constants or loader internals.

### 63.1. Choose the right lifecycle boundary

Use ordinary Minitest tests for configuration objects and initializer collaborators. Use a dedicated boot/eager-load test for application-wide load failures, and an isolated dummy application or subprocess for behavior that depends on environment-specific boot, reload callbacks, or file watching. Avoid reinitializing the application's global Rails state inside a normal test case.

### 63.2. Add an eager-load check to CI

Rails test environments commonly do not eager load all application code. An application can therefore pass the ordinary test suite while a file fails only when production eager loading runs. Add a focused test using the public application API:

```ruby
class ZeitwerkEagerLoadTest < ActiveSupport::TestCase
  test "eager loads all configured application code" do
    assert_nothing_raised do
      Rails.application.eager_load!
    end
  end
end
```

Run the check in a dedicated CI process or a test configuration that supports eager loading. Do not rescue missing-constant/load errors to make the check pass. Test optional components through their explicit configured and unconfigured paths.

### 63.3. Verify path, constant, and namespace conventions

For Zeitwerk-managed paths, directory names represent namespaces and file basenames map to constants. Test representative public constants and eager-load the application. Include custom acronyms/inflections, nested namespaces, explicit namespaces, ignored/collapsed directories, case-sensitive path differences, and files that accidentally define the wrong constant.

Avoid reproducing Zeitwerk's private inflector or asserting internal loader registry state. A public constant lookup and successful eager load are more stable contracts.

### 63.4. Distinguish reloadable and stable code

Know which loader owns each path. Reloadable application code is managed by the main loader; autoload-once code remains available across reloads; Ruby standard-library and gem dependencies are loaded through Ruby/Bundler. The `lib` directory is not universally autoloaded by default across all Rails versions/configurations, so test the app's explicit path configuration.

Do not add `require` calls for reloadable application classes merely to make an initializer test pass. Such requires can bypass Rails' loader and leave stale references after reload.

### 63.5. Test initializer dependencies through observable behavior

Avoid asserting Rails' entire internal initializer sequence. Boot a dummy/temporary app and assert the contract that depends on order: a configured service is ready before use, a middleware/configuration entry exists, or a gem extension is installed after its dependency has initialized. Keep initializers free from network calls and non-idempotent writes.

A clean-boot test must run in a fresh process. Requiring application files twice in the same test process is not a substitute for a fresh initialization lifecycle.

### 63.6. Prevent initializers from retaining stale reloadable classes

Initializers run at boot and are not automatically rerun after every code reload. A reloadable class stored in a middleware stack, serializer list, registry, callback, or long-lived object can become stale. Verify that long-lived references point to stable/autoload-once code or are rebuilt through the appropriate preparation callback.

Rails' `to_prepare` callback runs during boot and after reloads. Rails documents historical cases where it may run more than once, so its body must be idempotent. Assert the effective configuration is not duplicated; avoid asserting an exact callback count.

### 63.7. Exercise to_prepare and reload behavior in a dummy application

Use a dedicated dummy application with a recording collaborator. Trigger the supported reload mechanism and assert repeated preparation leaves one effective registration and no repeated external side effect. Do not call `Object.remove_const`, mutate Zeitwerk internals, or manually `load` application files to simulate reload behavior.

If file-watcher behavior is the contract, use a separate subprocess configured for development reloading. Keep filesystem detection and callback idempotence as separate tests because watcher timing depends on the environment.

### 63.8. Test stale references across reload boundaries

When Rails reloads a class, the constant can refer to a new class object while old instances, subclasses, registries, or cached references still point to the original. Test application-level outcomes: no reloadable class is retained in a long-lived registry; callbacks and middleware use stable code or reload-safe indirection; and code resolves a reloadable constant at the time it is needed.

Avoid asserting `object_id` as a general Rails guarantee. If class identity is the behavior under test, isolate it in a controlled process and explain why identity matters.

### 63.9. Verify environment-specific boot behavior

Boot separate processes for settings that are established during initialization. Cover test/development/production differences in eager loading, reloading, file watchers, credentials, logging, cache classes, and external service configuration. Set `RAILS_ENV` explicitly and provide a minimal environment hash. Do not change `Rails.env` in an already initialized application and assume its settings are recomputed.

Assert test boot never connects to production services and that production-like eager loading detects missing constants before deployment.

### 63.10. Test configuration defaults, overrides, and fallback behavior

Assert public configuration values and their effective behavior: defaults, environment overrides, invalid settings, optional dependency absence, and precedence between environment variables, credentials, and explicit app configuration. Restore mutable global configuration in teardown or use a disposable application. Avoid environment-dependent tests that pass only because a developer's shell or CI has an untracked secret.

### 63.11. Verify custom autoload, ignored, once, and eager-load paths

When paths are customized, test the intended public behavior:

- Constants resolve from configured application paths without extra `require` calls.
- Ignored assets/tasks/generators/templates are not treated as application namespaces.
- Eager-load paths include code required during production boot.
- Autoload-once paths contain stable classes intentionally retained across reloads.
- Custom inflections resolve the expected constants.

Use public Rails configuration APIs supported by the target version. Do not mutate internal/deprecated dependency path arrays directly.

### 63.12. Include host-loader checks for engines and gems

Engine constants participate in the parent application's loading, reloading, and eager-loading lifecycle. Add a dummy/host app eager-load test for namespaced constants, custom inflections, ignored paths, middleware, and configuration. For gems, distinguish Rails-managed code from files loaded through normal `require`, then verify clean installation and host-app boot in an isolated bundle when packaging/load paths are part of the contract.

### 63.13. Keep loading tests concurrency-safe

Do not call loader internals concurrently. Exercise constants through supported request/application paths. If concurrent requests may trigger lazy loads, verify callers observe fully initialized application code and that application registries are not mutated unsafely from load callbacks. Keep bounded stress checks separate from deterministic unit tests.

### 63.14. Boot/reload review checklist

- Is a fresh process/dummy app used for clean boot and environment-specific behavior?
- Does CI run a dedicated eager-load assertion?
- Are file paths, namespaces, acronyms, and constants checked through public behavior?
- Are reloadable, autoload-once, gem, and explicitly required files distinguished?
- Are initializer dependencies tested by observable results rather than private order internals?
- Is `to_prepare` idempotent if called more than once?
- Are reloadable class objects kept out of long-lived registries and middleware?
- Are development/test/production configurations booted separately where needed?
- Are custom paths and ignored directories verified through supported Rails APIs?
- Do engines/gems load in a real host context?

### 63.15. Sources and version-sensitive API boundaries

- [Autoloading and Reloading Constants — Rails Guide](https://guides.rubyonrails.org/autoloading_and_reloading_constants.html) — Zeitwerk paths, naming, eager loading, reloads, stale objects, and initialization restrictions.
- [Testing Rails Applications — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/testing.html) — eager-load testing in CI and with `Rails.application.eager_load!`.
- [Configuring Rails Applications — Rails Guide](https://guides.rubyonrails.org/configuring.html) — initializer locations, initialization events, `to_prepare`, and environment configuration.
- [The Rails Initialization Process — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/initialization.html) — boot stages and initialization lifecycle.

Check the consuming application's Rails version before applying `config.autoload_lib`, `config.autoload_lib_once`, or any particular reload hook. Do not assume defaults are identical across Rails releases.

## 64. Advanced Ruby and Rails upgrade-compatibility, deprecation, and support-matrix testing

Upgrade tests verify the supported runtime contract across Ruby, Rails, Minitest, database adapters, and critical integrations. A successful dependency resolution is not proof that the application behaves correctly. Base the matrix on the project's declared support policy and the versions actually installed in each CI job.

### 64.1. Define required and advisory matrix legs

- Record minimum supported and primary Ruby/Rails versions, plus the resolved Minitest and adapter versions.
- Keep required combinations blocking. Label newest/experimental combinations as advisory without treating them as proof of minimum-version support.
- Exercise lower dependency bounds instead of testing only the latest release.
- Re-check the Rails and Minitest compatibility notes when either major changes.

```ruby
# test/compatibility/framework_contract_test.rb
require 'test_helper'

class FrameworkCompatibilityTest < ActiveSupport::TestCase
  test 'application boots and eager loads' do
    assert_nothing_raised { Rails.application.initialize! }
    assert_nothing_raised { Rails.application.eager_load! }
  end

  test 'database adapter is available' do
    refute_empty ActiveRecord::Base.connection.adapter_name
  end
end
```

The matrix is supplied by CI; this test checks a public runtime contract and intentionally avoids private framework constants.

### 64.2. Make deprecations visible without hiding dependency noise

- Capture deprecations in an isolated upgrade job and fail on newly introduced application-owned warnings.
- Attribute dependency warnings separately and assign an owner/review deadline.
- Do not silence all warnings globally or assert the entire warning sentence verbatim.
- Restore process-global warning handlers even if the test raises.

If interception of `Warning.warn` is necessary, isolate the test in its own process. `Warning.warn` is global state; mutating it in parallel tests can contaminate unrelated examples. Prefer the framework's configured deprecation behavior where available.

### 64.3. Separate framework upgrade from new framework defaults

Rails framework versions and `config.load_defaults` are related but distinct. Keep the previous defaults during the framework upgrade when following the Rails upgrade guide, then enable new defaults in a separate, reviewable change. Test actual behavior affected by defaults, such as cookies, serialization, cache formats, time handling, Active Record, autoloading, and security settings.

### 64.4. Test lower bounds, optional dependencies, and clean installation

- Run `bundle check` and tests against the lowest declared dependency set.
- Build and install gems from the package artifact in a clean bundle.
- Verify core loading when optional adapters are absent.
- Test intermediate upgrade paths only when the support policy promises them.

```ruby
require 'open3'
require 'rbconfig'

class OptionalDependencyCompatibilityTest < Minitest::Test
  def test_core_library_loads_without_optional_adapter
    _out, err, status = Open3.capture3(
      RbConfig.ruby, '-e', "require 'my_library'"
    )

    assert status.success?, err
  end
end
```

Run this in a clean subprocess/bundle so a dependency loaded by the main test process cannot create a false positive.

### 64.5. Preserve historical compatibility fixtures

Keep immutable examples of serialized records, API responses, tokens, and other data written by previously supported releases. Verify read compatibility or an intentional, documented rejection. Never regenerate historical fixtures during the test run.

### 64.6. Upgrade rehearsal and rollback boundaries

Test boot, eager loading, representative requests, job execution, mail rendering, schema migration, and packaged installation after an upgrade. If downgrade is supported, test the old release against data written by the new release. Otherwise state that rollback requires a forward fix or restore rather than implying database rollback is safe.

### 64.7. Review checklist

- Are supported runtime combinations explicit?
- Are minimum and primary versions tested?
- Are deprecations visible and attributed?
- Are framework defaults tested independently?
- Are historical fixtures preserved?
- Are optional dependencies tested absent?
- Is the built artifact installed in a clean environment?
- Is the persisted-data rollback contract documented?

### 64.8. Sources and version-sensitive boundaries

- [Upgrading Ruby on Rails](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) — upgrade sequence, deprecations, and framework-default transitions.
- [RSpec Rails repository and supported versions](https://github.com/rspec/rspec-rails) — adapter compatibility policy (reference when the application also maintains RSpec integrations).
- [Minitest repository](https://github.com/minitest/minitest) — Minitest compatibility and release information.

Verify the installed Rails/Minitest/Ruby versions before using any exact API or matrix value.

## 65. Advanced CI test-pipeline reliability, matrix execution, sharding, and failure-evidence testing

A CI pass is trustworthy only when the intended tests ran in an isolated environment and all failures remained visible. Test selection, sharding, randomization, service readiness, retries, and artifact aggregation as separate pipeline contracts.

### 65.1. Test-selection and required-suite coverage

- Prove each test directory/suite is mapped to a CI command.
- Verify security, migration, integration, and system suites are not silently omitted by path filters or labels.
- Keep the required aggregate dependent on all mandatory jobs and shards.
- Run a scheduled full suite when pull-request runs are selective.

### 65.2. Reproduce random-order failures

Minitest supports a seed that helps reproduce randomized test ordering. Preserve it with the failing job's environment and worker identity:

```sh
bundle exec ruby -Itest test/models/order_test.rb --seed 48123
```

Avoid changing to alphabetical order just to hide pollution. A seed reproduces order only when the relevant test set, test framework version, and environment are the same.

### 65.3. Parallel resource isolation

Give each worker unique database/schema, Redis namespace, storage prefix, temp path, and external-service namespace. Shared mutable fixtures and process-global state require explicit synchronization or isolation. Ensure the result aggregator fails if a shard did not publish a report.

### 65.4. CI service readiness and hermetic boundaries

Pin service versions, use provider health checks, and verify the app connects to the CI-provisioned host. Do not rely on arbitrary sleeps. Use disposable data and test credentials; keep production secrets and customer data out of CI. Network-dependent contract tests should be explicit jobs, not hidden dependencies of unit tests.

### 65.5. Retries do not erase flakiness

A retry that eventually passes is still a flaky-test signal. Preserve first-failure output, seed, worker, retry count, and duration. Quarantined tests need an owner, issue, expiry, and visible report; they must not silently disappear from release confidence.

### 65.6. Failure artifacts and redaction

Retain test reports, logs, screenshots, browser console output, database diagnostics, and crash traces when useful. Upload artifacts on failure and redact secrets, tokens, cookies, and personal data before publishing them.

### 65.7. CI matrix example

```yaml
strategy:
  fail-fast: false
  matrix:
    ruby: ['3.3', '3.4']
    rails: ['7.2', '8.1']
    include:
      - ruby: '3.5'
        rails: '8.2'
        experimental: true
```

This is illustrative only. Do not use a Cartesian product until every combination is supported by the dependency constraints. Mark experimental legs explicitly and preserve their results.

### 65.8. Pipeline review checklist

- Are required test suites included and aggregated?
- Are test seeds, shards, and workers recorded?
- Do workers use unique mutable resources?
- Are services pinned and health-checked?
- Are retry failures still visible?
- Does missing shard output fail the pipeline?
- Are diagnostic artifacts retained and redacted?
- Are experimental matrix results distinguishable from required gates?

### 65.9. Sources and version-sensitive boundaries

- [Rails Testing Guide — CI and parallel testing](https://guides.rubyonrails.org/testing.html) — Rails test commands and parallel execution.
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — matrix, fail-fast, and continuation semantics.
- [GitHub Actions job matrix guide](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/run-job-variations) — matrix construction and failure handling.
- [Minitest repository](https://github.com/minitest/minitest) — test runner options and seed behavior; verify against the resolved Minitest version.

Validate the actual CI workflow using the provider's parser and at least one controlled failing-shard scenario.

## 66. Advanced mutation testing, assertion effectiveness, and test-suite adequacy

Coverage measures execution; mutation testing probes whether assertions detect plausible defects. Treat mutation output as a diagnostic tool rather than a universal quality score. Minitest suites need explicit verification that the chosen mutation runner supports the project's test style and version.

### 66.1. Prioritize high-risk behavior

Start with authorization predicates, money/quantity calculations, state transitions, tenant scopes, time boundaries, retries, idempotency, and serialization. A small, focused mutation scope is more actionable than a noisy repository-wide run.

### 66.2. Assert behavior and domain boundaries

```ruby
class Discount
  def self.apply(total_cents, percentage)
    raise ArgumentError unless total_cents >= 0
    raise ArgumentError unless percentage.between?(0, 100)

    (total_cents * (100 - percentage) / 100.0).round
  end
end

class DiscountTest < Minitest::Test
  def test_applies_percentage_and_rounds_to_whole_cents
    assert_equal 1_699, Discount.apply(1_999, 15)
  end

  def test_accepts_zero_and_full_discount_boundaries
    assert_equal 500, Discount.apply(500, 0)
    assert_equal 0, Discount.apply(500, 100)
  end

  def test_rejects_values_outside_the_domain
    assert_raises(ArgumentError) { Discount.apply(-1, 10) }
    assert_raises(ArgumentError) { Discount.apply(100, 101) }
  end
end
```

Tests should detect meaningful changes to arithmetic, comparisons, rounding, and guards without duplicating the implementation structure.

### 66.3. Review surviving mutants systematically

For every survivor determine whether it is reachable, equivalent under the domain contract, untested behavior, dead code, or an unsupported compatibility branch. Record why an equivalent mutant is excluded. Add assertions only when they express an actual requirement; do not add tests merely to improve a score.

### 66.4. Probe negative and security paths

Focus mutation review on authorization checks, validation guards, tenant filters, idempotency, retry ceilings, rollback behavior, and safe defaults. Tests should fail when a deny predicate is inverted or a failure guard is removed.

### 66.5. Reproducibility and CI boundaries

Pin the mutation tool and configuration; preserve source revision, mutant identifier, command, timeout, and output. Distinguish killed, survived, timed out, and unexecuted mutants. Keep mutation workers isolated from shared mutable databases/files. Use focused runs in pull requests and broader runs on schedule/release candidates.

### 66.6. Verify Minitest tool compatibility explicitly

Do not assume a mutation tool that supports RSpec automatically supports `Minitest::Test`, Rails test cases, or the installed Minitest release. Prove compatibility with a deliberately introduced, known mutation in a small test before making the tool a gate. If the tool cannot execute Minitest correctly, use framework-neutral mutation harnesses or retain manual mutation review rather than reporting a misleading score.

### 66.7. Review checklist

- Are high-risk domain rules prioritized?
- Are boundaries and negative paths asserted?
- Are surviving/equivalent mutants classified?
- Are killed, timed-out, and unexecuted results distinct?
- Can a specific survivor be reproduced?
- Is the tool proven compatible with the actual Minitest runner?
- Are scores reviewed with coverage and behavioral risk, not alone?

### 66.8. Sources and tool-version boundaries

- [Mutation Testing — Martin Fowler](https://martinfowler.com/articles/micro-mutations.html) — how to interpret mutation testing as feedback on test effectiveness.
- [Mutant](https://github.com/mbj/mutant) — Ruby mutation tooling; verify current adapter support before use.
- [Minitest](https://github.com/minitest/minitest) — installed runner and assertion behavior.

Do not equate a mutation score with overall quality. Integration, security, concurrency, and external-boundary requirements still need explicit tests.

## 67. Advanced accessibility regression testing for Rails browser and system tests

Accessibility testing verifies whether people can identify, understand, and operate the application. Combine semantic markup assertions, keyboard interaction, automated rules, and manual assistive-technology testing. An automated scan alone cannot establish WCAG conformance.

### 67.1. Assert semantic controls and form labels

```ruby
class SignInAccessibilityTest < ApplicationSystemTestCase
  test 'sign-in page has labeled controls and main content' do
    visit new_session_path

    assert_selector 'main'
    assert_selector 'h1', text: 'Sign in'
    assert_selector 'label[for="email"]', text: 'Email'
    assert_selector 'label[for="password"]', text: 'Password'
    assert_selector 'button[type="submit"]', text: 'Sign in'
  end
end
```

Adapt selectors to the actual markup. A selector match does not prove the computed accessible name; use browser accessibility inspection or an appropriate scanner as an additional layer.

### 67.2. Test keyboard and focus behavior

- Complete critical flows without mouse interaction.
- Confirm focus is visible and not obscured.
- Check dialog focus entry, containment, keyboard close behavior, and focus restoration.
- Verify tab order after validation errors and after Turbo/JavaScript updates.
- Avoid custom clickable elements that lack keyboard semantics.

### 67.3. Forms, errors, and asynchronous status

Test label/instruction association, required-field guidance, error summary links, invalid-field descriptions, and status changes. Assert accessible state and DOM relationships, not an exact screen-reader utterance that can vary by platform.

### 67.4. Dynamic content states

For asynchronous regions, test loading, empty, success, and error states. Verify that stale hidden content is not exposed and focus does not unexpectedly jump. Check live-region semantics when updates need to be announced.

### 67.5. Automated scans and manual review

Use a maintained scanner in browser/system tests where available. Pin its version, review baseline violations, and fail on new critical issues. Do not suppress a full page or entire rule for convenience. Scanner output does not replace keyboard, screen-reader, zoom, and contextual review.

### 67.6. Visual and shared-component contracts

Test non-color cues, contrast, zoom/reflow, focus indicators, and forced-color behavior where supported. Reuse contracts for buttons, dialogs, menus, tabs, forms, alerts, and navigation across themes and host layouts. Check disabled, busy, invalid, expanded, and selected states.

### 67.7. Review checklist

- Are native elements used before custom ARIA?
- Do fields have meaningful labels and instructions?
- Can the workflow be completed with keyboard only?
- Is focus visible and restored appropriately?
- Are errors and dynamic status changes exposed?
- Are hidden/expanded/selected states correct?
- Are scanner findings reviewed rather than broadly suppressed?
- Are manual assistive-technology checks included for critical paths?

### 67.8. Sources and version-sensitive boundaries

- [W3C WCAG 2.2 Quick Reference](https://www.w3.org/WAI/WCAG22/quickref/) — success criteria and techniques.
- [WAI-ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/) — keyboard patterns for common widgets.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — browser/system test support.
- [Capybara documentation](https://github.com/teamcapybara/capybara) — browser interaction APIs.

Automated checks identify only some accessibility defects. Include manual keyboard, screen-reader, zoom, and content-context review.

## 68. Advanced feature-flag, configuration-rollout, and progressive-delivery testing

Feature flags introduce runtime branches that should be explicit and testable. Wrap provider SDKs in an application-owned interface. The sample `FeatureFlags` API is illustrative; adapt it to the consuming application rather than coupling domain tests to a vendor singleton or live flag service.

### 68.1. Cover enabled, disabled, and fallback paths

```ruby
class CheckoutFeatureFlagTest < Minitest::Test
  FakeFeatureFlags = Struct.new(:enabled) do
    def enabled?(_flag, actor:)
      enabled
    end
  end

  def test_selects_new_flow_when_flag_is_enabled
    actor = Object.new
    flags = FakeFeatureFlags.new(true)
    flow = CheckoutFlow.new(feature_flags: flags)

    assert_equal :new, flow.mode_for(actor)
  end

  def test_preserves_legacy_flow_when_flag_is_disabled
    actor = Object.new
    flags = FakeFeatureFlags.new(false)
    flow = CheckoutFlow.new(feature_flags: flags)

    assert_equal :legacy, flow.mode_for(actor)
  end
end
```

The stub syntax above is supported by Minitest's `Object#stub` on supported Ruby/Minitest versions; confirm the resolved versions. Prefer injecting a small fake wrapper when keyword arguments or provider-specific context make a simple stub ambiguous.

### 68.2. Validate targeting and context isolation

Test targeting key, tenant, role, plan, locale, missing context, malformed context, and conflicting values. Ensure one request or job cannot leak actor/tenant data into the next evaluation. Minimize personal data sent to the provider and test any required pseudonymization. Administrative overrides require authorization and audit tests.

### 68.3. Stable cohort assignment

A subject assigned to a percentage rollout should not flip randomly between requests. Test stability for the same approved targeting key and expected cohort transitions. Do not hard-code a vendor's internal hash output unless the provider documents it as a stable contract.

### 68.4. Provider failure and fallback policy

Test timeout, unavailable provider, missing flag, malformed value, type mismatch, and stale cache. Define fail-open/fail-closed/local-default behavior per flag risk. Payment, security, and authorization flags need stricter reasoning than cosmetic experiments.

### 68.5. Kill switches and rollout propagation

Test emergency disable, authorization to change overrides, audit records, propagation delay, and persisted-state compatibility. Assert only the consistency guarantee the provider actually offers; do not assume instant propagation to every worker.

### 68.6. Jobs, caches, threads, and deploy overlap

Verify whether jobs evaluate the flag at execution time or use a documented enqueue-time snapshot. Test cache staleness/invalidation, long-lived worker context reset, and behavior while old/new application versions coexist during deployment.

### 68.7. Retiring flags

Record flag owner, intent, creation date, removal condition, and affected code paths. Test the permanent selected behavior before deleting obsolete branches. Remove stale tests only after the rollout is complete and the compatibility window has closed.

### 68.8. Review checklist

- Are flags accessed through an application-owned wrapper?
- Are enabled/disabled/missing/error states covered?
- Is evaluation context explicit and isolated?
- Is cohort assignment stable for the same subject?
- Is fallback behavior risk-appropriate?
- Are kill-switch authorization and propagation tested?
- Are jobs, caches, and long-lived workers covered?
- Does every temporary flag have an owner and removal plan?

### 68.9. Sources and version-sensitive boundaries

- [OpenFeature Evaluation Context specification](https://openfeature.dev/specification/sections/evaluation-context/) — targeting keys and context fields.
- [OpenFeature Evaluation Context concepts](https://openfeature.dev/docs/reference/concepts/evaluation-context/) — context propagation and PII considerations.
- [W3C Evaluating Web Accessibility Overview](https://www.w3.org/WAI/test-evaluate/) — explains the limits of fully automated accessibility evaluation.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — request and system test boundaries.

Flag-provider SDKs differ in default values, caching, bucketing, hooks, and propagation. Verify exact semantics against the dependency version used by the application.

## 69. Documentation correctness, executable examples, and API-version audit

A testing handbook must make the evidence behind its examples and compatibility claims visible. This section defines a review method for the Minitest reference. It does not imply that all snippets have been run in every consuming Rails application or against every adapter.

### 69.1. Use the consuming application's versions as the baseline

Start with `Gemfile.lock`, `.ruby-version`, CI configuration, Rails environment configuration, and adapter versions. Then consult the matching Ruby, Rails, Minitest, and library API documentation. Do not assume that a method described in the latest Rails Guides exists in an older application.

Minitest itself and Rails' integration helpers have separate version boundaries. A plain `Minitest::Test`, `ActiveSupport::TestCase`, `ActionDispatch::IntegrationTest`, and specialized Rails test case do not necessarily share identical setup, fixture, or assertion APIs. Verify the exact test superclass and its helpers before copying examples.

### 69.2. Label the strength of evidence

Distinguish among:

- **Syntax-checked:** Ruby parses under the declared Ruby version.
- **Isolated-executed:** the snippet ran with its explicitly listed dependencies.
- **Application-executed:** the example ran in the target Rails test environment.
- **Adapter-verified:** the example was checked against the named production-like adapter.
- **Illustrative:** application-specific fixtures, tables, or helper methods are intentionally omitted.

A successful `ruby -c` proves syntax only. An in-memory queue or storage test adapter does not establish behavior of the production backend. State when examples depend on Rails fixtures such as `users(:member)`, helper methods such as `sign_in`, or project-specific records.

### 69.3. State setup and teardown assumptions

A good example makes its test class, required helper, fixtures, setup, action, assertion, and cleanup visible. Identify whether the example relies on Rails transactional tests, parallel test workers, global fixture configuration, a specific queue adapter, or system-test driver. Do not hide essential setup in a vague `test_helper` reference.

Prefer test-owned temporary files, disposable databases, isolated environment variables, and deterministic clocks. Do not include real secrets, production data, live provider calls, or unguarded destructive commands.

### 69.4. Use public Rails and Minitest interfaces

Favor documented assertions, test-case helpers, fixture APIs, and lifecycle methods. Avoid private runner internals, implementation-specific callback chains, or undocumented adapter state. Assertions should describe externally meaningful behavior rather than unstable SQL strings, object IDs, hash order, or incidental exception messages.

When testing an instrumentation event or framework hook, identify its public contract and the exact Rails version. Adapter-specific behavior should be tested with the real adapter in a focused integration suite, not inferred from a substitute adapter.

### 69.5. Keep Minitest examples distinct from RSpec

Use `test_` methods, `assert_*`/`refute_*`, setup/teardown, Rails test cases, and Minitest's own mock/stub APIs where appropriate. Do not introduce `RSpec.describe`, RSpec metadata, `let`, RSpec hooks, or RSpec matchers into this handbook. Explain framework-neutral principles in prose, then implement them with Minitest's own lifecycle and assertions.

### 69.6. Validate syntax and runtime independently

Run every Ruby fence through the intended Ruby interpreter. Execute selected snippets in a small test harness with dependencies stated. Execute Rails examples inside a disposable application matching the declared Rails version. Run adapter-dependent examples against the named backend. Record what was not run; never convert a static check into a runtime claim.

### 69.7. Maintain internal links and source traceability

Each local link should resolve to an existing document and heading. Prefer versioned Rails API/Guide pages and official Minitest documentation for version-sensitive claims. Explain why a source is relevant instead of appending unexplained URLs. Recheck anchors whenever headings are edited.

### 69.8. Avoid duplicated guidance and stale indexes

Search the README and both handbooks before adding a new explanation. Keep one canonical home for a topic and reference it from related chapters. After renumbering, validate the coverage index and references. Shared principles may be cross-framework; code examples and lifecycle claims must remain Minitest-specific.

### 69.9. Documentation release review checklist

- [ ] Ruby, Rails, Minitest, and adapter versions are stated or clearly described as assumptions.
- [ ] APIs and method signatures are checked against the target release.
- [ ] Examples identify whether they are illustrative, syntax-checked, executed, or adapter-verified.
- [ ] Test superclass, fixtures, setup/teardown, and host helper dependencies are explicit.
- [ ] No production credentials, network dependencies, or unsafe destructive operations are introduced.
- [ ] RSpec syntax and lifecycle APIs do not appear in Minitest examples.
- [ ] Fences, numbering, local links, source references, README coverage, and release metadata pass checks.
- [ ] Release notes describe validation limitations accurately.


## 70. Test architecture and reusable testing-pattern design

Minitest suites should reuse real contracts and small support modules without hiding behavior behind a custom testing framework. The simplest test boundary that proves the behavior is usually the most maintainable one.

### 70.1. Choose the test boundary from the risk

Use `Minitest::Test` for isolated Ruby behavior, a focused Rails test case for Rails integration, an integration test for HTTP/request behavior, and a system test when browser-visible outcomes matter. Keep expensive tests for failures that cannot be detected reliably at a narrower boundary.

### 70.2. Express reusable behavior as a contract module

A contract module can supply `test_` methods to several implementations. Each including test class supplies the minimal factory method or collaborator needed by the contract. Keep the interface explicit and do not rely on Minitest discovering behavior from private implementation state.

```ruby
module SlugNormalizerContract
  def test_trims_surrounding_whitespace
    assert_equal "rails-testing", build_normalizer.call("  Rails Testing  ")
  end

  def test_normalization_is_stable
    normalizer = build_normalizer
    value = normalizer.call("Rails Testing")

    assert_equal value, normalizer.call(value)
  end
end

class FastSlugNormalizerTest < Minitest::Test
  include SlugNormalizerContract

  def build_normalizer
    FastSlugNormalizer.new
  end
end
```

Keep contract modules small. A test class should not need a large collection of unrelated factory methods just to include them.

### 70.3. Keep helper modules cohesive and explicit

Use support modules for repeated mechanics, not for entire test workflows. A helper such as `sign_in_as(user)` should state its inputs and effects. Avoid generic helper methods with many boolean switches or implicit fixture creation. Keep Rails-specific helpers in the appropriate Rails test support layer.

### 70.4. Choose real objects, fakes, and mocks intentionally

Prefer real deterministic collaborators. Use a fake when stateful behavior matters and a mock when a specific interaction is itself the contract. Keep mock expectations close to the example. Minitest mocks are not a thread-safe substitute for a concurrent fake; do not share one mock across worker threads.

### 70.5. Avoid over-generalized setup and inheritance

Do not build deep test inheritance trees to share a few assertions. Use a module or small helper with an explicit contract. Avoid setup methods that create large unrelated object graphs for every test. A test's relevant state should be understandable from the test class and setup path.

### 70.6. Make setup and teardown exception-safe

If helpers allocate files, threads, environment variables, global stubs, or external resources, use teardown or an exception-safe block to restore them. Avoid load-time side effects. Prefer per-test state over mutable class variables and process globals.

### 70.7. Separate shared contracts from adapter-specific capability tests

Apply the same contract to implementations only when they genuinely promise the same behavior. Keep tests for database-specific locking, provider-specific metadata, or optional capabilities in their adapter-specific suites. Do not make the contract silently skip the only test for a required capability.

### 70.8. Keep failure diagnostics direct

Use named test methods and domain-relevant assertions. Avoid assertion helpers that swallow multiple failures into one vague message. If a helper performs setup, make its error message identify the missing fixture or collaborator rather than failing later with `NoMethodError`.

### 70.9. Test architecture review checklist

- [ ] The test case type matches the boundary being verified.
- [ ] Contract modules encode common behavior rather than shared implementation.
- [ ] Support helpers are narrow, deterministic, and explicit about side effects.
- [ ] Setup and teardown restore state after failures.
- [ ] Minitest mocks are not shared across threads.
- [ ] Adapter-specific behavior has a dedicated test location.
- [ ] Test failures identify the relevant behavior without following several helper layers.


## 71. Advanced test-data reliability, reproducibility, and reference-dataset lifecycle

Test records, fixture files, and reference datasets are part of the test contract. Reliable Minitest suites define who owns each record, when it is persisted, how it is isolated, and how it is cleaned up. This section extends the earlier test-data engineering material with reproducible reference-data and dataset lifecycle practices.

### 71.1. Keep scenario data minimal

Use only the records required by the assertion. Large fixture graphs make failures hard to understand and slow every test that loads them. Use small named fixture sets for stable shared facts and create scenario-specific records explicitly.

### 71.2. Give reference data an explicit lifecycle

Plan catalogues, permission codes, and workflow states should have a documented source and update policy. Decide whether the test suite should load version-controlled fixtures or exercise an idempotent seed task. Do not assume production seed data exists in the test database.

### 71.3. Use named fixtures for stable shared records

Rails fixtures are useful for small, stable reference records. Use meaningful names instead of relying on generated numeric IDs. Keep fixture relationships explicit and avoid using a single mutable fixture as shared state across tests.

```ruby
class SubscriptionTest < ActiveSupport::TestCase
  fixtures :accounts, :plans

  test "persists the selected plan for an account" do
    account = accounts(:active_account)
    plan = plans(:team_monthly)

    subscription = Subscription.create!(account: account, plan: plan)

    assert_equal plan, subscription.reload.plan
  end
end
```

This is a Rails fixture example. The fixture keys and model associations must exist in the consuming application's test fixtures and schema.

### 71.4. Make dynamic data deterministic

Use fixed values for business-relevant attributes. Generate uniqueness values from a test-local sequence or unique token only where a database constraint requires it. Never let a test infer business meaning from insertion order, a generated primary key, or shared class-level counters.

### 71.5. Match persistence to the behavior under test

Use unsaved objects for pure validation and object behavior. Persist records when callbacks, constraints, scopes, locking, or database types are part of the contract. Reload before asserting persisted state. Do not treat an in-memory object mutation as proof that a database write succeeded.

### 71.6. Fix time, locale, and identity inputs

Use explicit times and zones for temporal data. Set the locale and currency when they affect behavior. Avoid assumptions about the machine's current date, default time zone, collation, or auto-increment values. Assert stable domain identifiers rather than database implementation details.

### 71.7. Isolate tenant and parallel-worker data

Associate tenant-owned rows with the intended tenant and verify that another tenant cannot access them. Parallel workers should receive isolated database and external-resource namespaces. Do not mutate fixture records globally or share a file path, cache key, or object-storage key between workers.

### 71.8. Protect privacy in larger datasets

Use synthetic data for scale and edge-case tests where feasible. If anonymized data is required, remove direct identifiers and inspect free text, timestamps, tokens, metadata, and quasi-identifiers. Use only the fields needed for the test. Never embed production credentials or personal data in committed fixtures.

### 71.9. Make cleanup safe after partial setup

Use Rails transactional tests when they match the behavior. For explicit commits, separate connections, files, or remote resources, use targeted cleanup that tolerates missing or partially created records. Keep cleanup separate from business assertions so a cleanup failure is diagnosable.

### 71.10. Capture enough evidence to reproduce failures

Record the test seed, fixture names, generated attributes, locale, time zone, tenant, shard, adapter, and dataset revision. A seed does not reproduce a test if its reference fixtures or external state have changed. Minimize the failing dataset while preserving the cause.

### 71.11. Test-data reliability review checklist

- [ ] Fixtures are small, named, and stable.
- [ ] Reference data has an explicit source and lifecycle.
- [ ] Dynamic values are deterministic and independent of global creation order.
- [ ] Persisted behavior is asserted after reload.
- [ ] Time, locale, tenant, shard, and identity inputs are explicit.
- [ ] Parallel workers do not share mutable data or external-resource names.
- [ ] Test datasets contain no production secrets or unnecessary personal data.
- [ ] Cleanup tolerates partial setup and does not erase shared reference data.
- [ ] Failure evidence includes data and environment versions, not only a random seed.


## 72. Final testing coverage assessment, release gates, and maintenance governance

This section is the final review framework for the Minitest reference. It helps teams assess whether a change has adequate behavioral evidence; it does not require every test type in every application, and a high coverage percentage is not proof of correctness.

### 72.1. Inventory behavior and rank risk

List externally visible outcomes, state transitions, security boundaries, failure conditions, and operational consequences. Prioritize authorization, tenant isolation, irreversible changes, financial/data integrity, privacy, and recovery. Document accepted and deferred risks explicitly.

### 72.2. Map behavior to the narrowest reliable test case

| Behavior | Primary test boundary | Additional evidence when needed |
|---|---|---|
| Pure domain rule | `Minitest::Test` | Property/mutation test for complex invariants |
| Database constraint/transaction | Rails model/integration test | Production database adapter test |
| HTTP authorization/serialization | `ActionDispatch::IntegrationTest` | System test for browser-visible behavior |
| Job retry/idempotency | `ActiveJob::TestCase` | Queue adapter and duplicate-delivery integration test |
| External provider contract | Adapter test with controlled transport | Provider contract/sandbox test |
| Critical user journey | Rails system test | Accessibility and recovery-path coverage |

Avoid repeating the same assertion at every layer. Add a wider integration test when it checks a distinct integration or adapter failure mode, not merely because a test pyramid diagram says to.

### 72.3. Review success, denial, invalid, and recovery behavior

For each critical operation, consider valid input, invalid input, unauthorized actor, wrong tenant, missing record, duplicate request, timeout, partial failure, retry exhaustion, and recovery. Add empty/null and boundary values where they can change behavior. Keep the matrix tied to realistic domain states.

### 72.4. Verify asynchronous and external side effects independently

Distinguish job enqueueing from job execution, mail enqueueing from delivery, database commit from external publication, and provider acceptance from application-level success. Test duplicates, ordering only when guaranteed, retry exhaustion, idempotency, and recovery. Synchronize concurrent tests rather than sleeping.

### 72.5. Include privacy and security in cross-cutting review

Inspect HTTP responses, logs, trace metadata, audit events, errors, exports, attachments, caches, and job arguments for sensitive values. Verify authorization at each public entry point. Check tenant boundaries in background jobs and cache keys as well as database access.

### 72.6. Interpret coverage and mutation results carefully

Line and branch coverage show which code executed. Mutation testing asks whether selected changes are detected. Neither alone measures correctness. Review surviving meaningful mutations and high-risk untested paths. Do not optimize for a percentage by excluding hard-to-test code or adding assertions with no behavioral value.

### 72.7. Require reproducible CI evidence

Record Ruby/Rails/dependency versions, database and adapter versions, Minitest seed, worker/shard, test command, retries, and failure artifacts. A test that passes only after retry is still a reliability issue until diagnosed or deliberately quarantined with an owner and expiry. Preserve the original failure evidence.

### 72.8. Track unresolved gaps explicitly

Classify each gap as **not applicable**, **covered elsewhere**, **deferred with owner/date**, **blocked by infrastructure**, or **accepted risk**. Link the decision to the affected behavior and the test evidence. Do not use “integration tests cover it” without naming the test suite and behavior.

### 72.9. Minitest release-readiness checklist

- [ ] Critical behavior inventory and risk ranking are current.
- [ ] High-risk behavior maps to a named Minitest/Rails test case.
- [ ] Success, denial, invalid, boundary, and recovery paths are covered where applicable.
- [ ] Adapter-sensitive behavior is tested against the required adapter.
- [ ] Async tests distinguish enqueue, execution, delivery, and external publication.
- [ ] Security/privacy checks include logs, caches, jobs, and exports.
- [ ] Coverage and mutation results are treated as diagnostics, not targets.
- [ ] CI seed, worker, retries, and failure evidence are preserved.
- [ ] Every deferred gap has an explicit classification, owner, and review date.


## 73. Sources and provenance

### Framework/API version verification references

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — current Rails test lifecycle, fixtures, integration/system testing, jobs, mailers, and test configuration; use the guide matching the application Rails version rather than assuming 8.1 APIs apply everywhere.
- [Rails 8.1 API documentation](https://api.rubyonrails.org/v8.1/) — authoritative public API reference for the matching Rails release; confirm exact method availability and behavior against the target application.
- [Minitest documentation](https://docs.seattlerb.org/minitest/) — assertion, lifecycle, and runner APIs; verify the installed Minitest version with the consuming application lockfile.
- [Minitest change history](https://github.com/minitest/minitest/blob/master/History.rdoc) — Minitest 6 compatibility changes, including removed legacy namespaces and Object-mixed expectations, removed assertions, opt-in plugin loading, runner/parallel configuration changes, and the mock extraction.
- [minitest-mock project](https://github.com/minitest/minitest-mock) — separate mock/stub gem extracted from Minitest core; verify its released version alongside Minitest.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Rails integration points layered on Minitest; distinguish Rails test helpers from standalone Minitest APIs.

### Advanced Rails engine, plugin, and reusable component integration-contract testing references

- [Rails Engines Guide — Testing an Engine](https://guides.rubyonrails.org/engines.html#testing-an-engine) — dummy host application, route context, and engine integration tests.
- [Rails Engines Guide](https://guides.rubyonrails.org/engines.html) — engine namespaces, mounting, migrations, generators, assets, and host integration.
- [RubyGems Specification Reference](https://guides.rubygems.org/specification-reference/) — packaged gem file manifest and metadata used by consumer-install tests.


### Advanced Rails performance, query-budget, allocation, and N+1 regression testing references

- [ActiveRecord::Assertions::QueryAssertions API](https://api.rubyonrails.org/classes/ActiveRecord/Assertions/QueryAssertions.html) — Rails query-count and no-query assertions; verify availability in the target Rails version.
- [Active Support Instrumentation Guide](https://guides.rubyonrails.org/active_support_instrumentation.html) — `sql.active_record` events and instrumentation payloads.
- [Rails Performance Testing/Benchmarking Guide](https://guides.rubyonrails.org/performance.html) — application performance measurement and profiling context.


### Advanced Rails authorization policy and permission-regression testing references

- [Pundit README](https://github.com/varvet/pundit) — policy objects, scopes, `verify_authorized`, and `verify_policy_scoped`; these are Pundit-specific contracts, not Rails built-ins.
- [Rails Security Guide](https://guides.rubyonrails.org/security.html) — security boundaries and authorization-adjacent request risks.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — integration and system tests for request-boundary verification.


### Advanced multi-database, sharding, replica, and connection-switching testing references

- [Multiple Databases with Active Record](https://guides.rubyonrails.org/active_record_multiple_databases.html) — writers, replicas, automatic switching, sharding, and database tasks.
- [ActiveRecord::ConnectionHandling API](https://api.rubyonrails.org/classes/ActiveRecord/ConnectionHandling.html) — `connected_to`, role/shard switching, and connection-context behavior.
- [Active Record Transactions API](https://api.rubyonrails.org/classes/ActiveRecord/Transactions/ClassMethods.html) — transaction boundaries; transactions do not automatically span independent database connections.


### Advanced database migration, schema evolution, and production-safe migration testing references

- [Active Record Migrations Guide](https://guides.rubyonrails.org/active_record_migrations.html) — migration lifecycle, schema dumps, reversible operations, and referential integrity.
- [Strong Migrations](https://github.com/ankane/strong_migrations) — adapter-specific dangerous-operation checks and safer rollout patterns; verify gem compatibility and configured checks.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — database setup, fixtures, and test lifecycle. Migration-specific tests should use disposable databases.


### Advanced Rails credentials, secrets, and key-management testing references

- [Rails Security Guide — Custom Credentials](https://guides.rubyonrails.org/security.html#custom-credentials) — encrypted credentials, master-key handling, and secret storage boundaries.
- [Rails Command Line Guide — Credentials](https://guides.rubyonrails.org/command_line.html#bin-rails-credentials) — `credentials:edit` and `credentials:show` command behavior; do not print plaintext in automated tests.
- [Rails Configuration Guide](https://guides.rubyonrails.org/configuring.html) — environment-specific configuration and boot-time behavior.


- Rails Guides: Active Record Encryption — https://guides.rubyonrails.org/active_record_encryption.html
- Rails API: ActiveRecord::Encryption — https://api.rubyonrails.org/classes/ActiveRecord/Encryption.html
- Rails API: Active Record Encryption configuration — https://api.rubyonrails.org/classes/ActiveRecord/Encryption/Config.html

### Internationalization and localization references

- [Rails Internationalization (I18n) Guide](https://guides.rubyonrails.org/i18n.html) — locale selection across requests, translation lookup, interpolation, pluralization, HTML-safe translations, localized views, date/time formats, Active Record labels, and alternate backends. Match behavior to the application's Rails and `i18n` versions.
- [Rails Configuration Guide — I18n](https://guides.rubyonrails.org/configuring.html#configuring-i18n) — available locales, default locale, available-locale enforcement, missing-translation behavior, load paths, and fallback configuration.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Rails integration and system test boundaries used to verify locale behavior through application requests.
- [Ruby String API](https://docs.ruby-lang.org/en/master/String.html) — encoding and Unicode string operations; verify the Ruby version used by the application.

- [FactoryBot Getting Started](https://github.com/thoughtbot/factory_bot/blob/main/GETTING_STARTED.md) — factory strategies, traits, associations, and callbacks; verify against the installed version.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — fixtures, transactional tests, and parallel worker setup.
- [Active Record Migrations Guide](https://guides.rubyonrails.org/active_record_migrations.html) — migration lifecycle, schema changes, and rollback behavior.

- [Rails Active Job Basics](https://guides.rubyonrails.org/active_job_basics.html) — job execution, retries, and queue adapters; verify behavior against the Rails version in the application.
- [Active Record Transactions API](https://api.rubyonrails.org/classes/ActiveRecord/Transactions/ClassMethods.html) — transaction boundaries and limitations across connections.
- [Active Record Pessimistic Locking API](https://api.rubyonrails.org/classes/ActiveRecord/Locking/Pessimistic.html) — row-locking behavior and adapter considerations.
- [Active Record Optimistic Locking API](https://api.rubyonrails.org/classes/ActiveRecord/Locking/Optimistic.html) — stale-object detection and `lock_version`.
- [Rails Testing Guide — Parallel Testing](https://guides.rubyonrails.org/testing.html#parallel-testing) — worker isolation and parallel test execution.
- [Ruby Thread API](https://docs.ruby-lang.org/en/master/Thread.html) — thread lifecycle, synchronization, and exception behavior.


- [Rails Testing Guide — System Testing](https://guides.rubyonrails.org/testing.html#system-testing) — system-test scope, driver configuration, screenshots, and trade-offs.
- [Capybara README](https://github.com/teamcapybara/capybara) — drivers, sessions, selectors, synchronization, uploads, and troubleshooting.
- [ActionDispatch::SystemTestCase API](https://api.rubyonrails.org/classes/ActionDispatch/SystemTestCase.html) — Rails system-test integration and driver setup.



### Source books used

- *Ruby - Code Reasoning & Benchmark* — *Job Description of Ruby - Code Reasoning & Benchmark for Turing - USA* (2-page role description). Directly reviewed both pages. It calls for robust, comprehensive test suites with edge-case coverage, clear and unambiguous technical problem statements, test automation/benchmarking experience, correctness and performance evaluation, and structured task metadata. It supplies no test cases, benchmark harness, measurement protocol, RSpec/Minitest API, or concrete framework practice. These broad competency statements are already reflected in the handbooks' edge-case/regression guidance and in the separate benchmark-discipline sections; no duplicate rule or example was added.

- Refactoring.Guru, *Design Patterns in Ruby* catalogue (the supplied three-page PDF). Reviewed the catalogue entries for creational, structural, and behavioral patterns. The extracted source contains pattern descriptions and links to pattern articles/code examples, but no RSpec or Minitest APIs, test examples, or testing-specific practices. No testing rule was added from this source; it is retained here as an audited non-contributing source boundary.

- Noel Rappin and Dave Thomas, *Programming Ruby 3.3* (2024), Chapter 13, “Testing Ruby Code” (PDF pp. 95–102: “Why Unit Test?”, “Testing with Minitest”, “Structuring Tests”, “Creating Mock Objects in Minitest”, and “Organizing and Running Tests”). Direct review confirmed that unit isolation, `minitest/autorun`, verified interaction mocks, random-seed output, and name-filtered execution are already covered in this guide; no duplicate practices were added.
- Adam Notodikromo, *Learn Rails 6: Accelerated Web Development with Ruby on Rails* (2021), relevant testing material in Chapters 4, 6–8, and 10. Used only as historical Rails test-boundary context; its framework examples are RSpec-oriented and are not copied or translated as Minitest API guidance.
- David A. Black, *The Well-Grounded Rubyist*, 2nd edition (2014), Chapter 15.5, “Callbacks and method inspection in practice” (PDF pp. 689–693). Directly reviewed the MiniTest example, autorun behavior, `setup` before each test, `assert_equal`, seed-bearing runner output, and the distinction between assertion failures, errors, and skips. These concepts are already covered by the current Minitest lifecycle, assertion, runner, and failure-diagnostics sections. The chapter uses historical `MiniTest::Unit::TestCase` naming; treat that API spelling as historical context, not current copy/paste guidance.
- Akshat Paul, Peter Philips, Dániel Szabó, and Cheyne Wallace, *The Ruby Workshop* (2019), testing-oriented exercises in Chapters 6–7. Reviewed Minitest test classes/method discovery, `minitest/autorun`, assertions, exception testing, scoped stubs, and fixture/service-object examples. These practices are already covered; no additional framework rule was needed.
- Kevin Marshall, Chad Pytel, and Jon Yurek, *Pro Active Record: Databases with Ruby and Rails* (2007), Chapter 6. Used only for historical Active Record testing, fixtures, and database-testing context; old APIs and transaction assumptions must be checked against the target Rails version.
- Carleton DiLeo, *Clean Ruby* (2019), Chapter 7 (printed pp. 101–108). Used for the framework-neutral Red–Green–Refactor loop, explicit behavior, and test readability. Its homemade assertion helper is not a replacement for Minitest.
- Sandi Metz, *Practical Object-Oriented Design: An Agile Primer Using Ruby*, Second Edition (2019), Chapter 9, “Designing Cost-Effective Tests” (printed pp. 193–244; PDF pp. 216–267). Directly reviewed its Minitest examples and guidance on cost-effective testing, incoming/outgoing messages, dependency injection, reusable role tests, validating test doubles, and inherited interfaces. The source uses historical `MiniTest::Test` capitalization in examples; the current handbook uses `Minitest::Test` and preserves only the framework-neutral design lessons.


### Action Mailer and outbound email references

- [Action Mailer Basics — Rails Guide](https://guides.rubyonrails.org/action_mailer_basics.html) — actions, templates, multipart content, attachments, callbacks, previews, interceptors, observers, and delivery configuration.
- [Rails Testing Guide — Action Mailer](https://guides.rubyonrails.org/testing.html#testing-action-mailer) — test adapter, deliveries collection, and enqueued-email testing.
- [ActionMailer::TestHelper API](https://api.rubyonrails.org/classes/ActionMailer/TestHelper.html) — `assert_emails`, `assert_enqueued_email_with`, `assert_enqueued_emails`, and `deliver_enqueued_emails`; verify signatures against the locked Rails version.
- [ActionMailer::Base API](https://api.rubyonrails.org/classes/ActionMailer/Base.html) — mailer actions, callbacks, message creation, and delivery configuration.
- [ActionMailer::MessageDelivery API](https://api.rubyonrails.org/classes/ActionMailer/MessageDelivery.html) — synchronous, asynchronous, and bang delivery behavior.
- [Rails Configuration Guide — Action Mailer](https://guides.rubyonrails.org/configuring.html) — delivery method, error handling, interceptors, observers, and preview configuration.

### Official framework and tool references

- [Minitest official README](https://github.com/minitest/minitest#running-your-tests) — seed, name/exclude filters, and `Minitest::TestTask` diagnostics.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Active Job tests, database transactions, parallel tests, and time helpers.
- [ActiveJob::TestHelper API](https://api.rubyonrails.org/classes/ActiveJob/TestHelper.html) — enqueue/performance assertions and execution helpers.
- [Active Job `retry_on` API](https://api.rubyonrails.org/classes/ActiveJob/Exceptions/ClassMethods.html) — retry policy options; verify against the app's Rails version.
- [Minitest Mock](https://github.com/minitest/minitest-mock) — mock expectations, verification, and the explicit limitation that mocks do not support multi-threaded use.
- [WebMock README](https://github.com/bblimke/webmock) — HTTP stubs and network connection controls.
- [Mutant](https://github.com/mbj/mutant) — Ruby mutation testing and the Minitest integration; follow the docs for the locked Mutant version.
- [Mutant Minitest integration](https://github.com/mbj/mutant/blob/main/docs/mutant-minitest.md) — `mutant-minitest`, `mutant/minitest/coverage`, and `cover` declarations.
- [PropCheck](https://github.com/Qqwy/ruby-prop_check) — property-based generators, shrinking, and Minitest/RSpec integration.
- [SimpleCov](https://github.com/simplecov-ruby/simplecov) and [coverage configuration](https://github.com/simplecov-ruby/simplecov/blob/main/docs/Configuration.md) — line/branch/method coverage configuration.

- [Rails Security Guide](https://guides.rubyonrails.org/security.html) — CSRF, session security, uploads, logging, SQL injection, security headers, and credentials.
- [Action Controller Parameters API](https://api.rubyonrails.org/classes/ActionController/Parameters.html) — permitted parameter behavior; confirm `expect` availability in the target Rails version.
- [OWASP Authorization Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) — deny-by-default and permission validation on every request.
- [OWASP Multi-Tenant Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Multi_Tenant_Security_Cheat_Sheet.html) — tenant isolation, cross-tenant access, and IDOR risks.
- [OWASP File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) — extension, MIME/content, signature, filename, size, and authorization checks.
- [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html) — sensitive values that should not be logged directly.

- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Action Cable connection/channel tests, broadcasts, fixtures, transactions, and system tests.
- [Action Cable TestHelper API](https://api.rubyonrails.org/classes/ActionCable/TestHelper.html) — `assert_broadcast_on`, broadcast counts, and related helpers.
- [Active Storage Overview — Testing](https://guides.rubyonrails.org/active_storage_overview.html#testing) — `file_fixture_upload` and test-file cleanup guidance.
- [ActionMailer::TestHelper API](https://api.rubyonrails.org/classes/ActionMailer/TestHelper.html) — delivered and enqueued email assertions.
- [Turbo Streams Handbook](https://turbo.hotwired.dev/handbook/streams) — stream actions, targets, and delivery modes.
- [GraphQL-Ruby Integration Testing](https://graphql-ruby.org/guides/testing/integration_tests_md.html) and [Testing Helpers](https://graphql-ruby.org/testing/helpers.html) — schema and transport-level tests.
- [Caching with Rails](https://guides.rubyonrails.org/caching_with_rails.html) — cache dependencies, expiry, invalidation, and stores.
- [OWASP Webhook Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Webhook_Security_Cheat_Sheet.html) and [OWASP Inbound Webhooks Testing Guide](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/12-API_Testing/09-Inbound_Webhooks) — signature, replay, duplicate, tenant-binding, and lifecycle testing.

- [Minitest `Minitest::Test` API](https://docs.seattlerb.org/minitest/Minitest/Test.html) — test ordering, `parallelize_me!`, and execution lifecycle; confirm details against the installed Minitest version.
- [Minitest source](https://github.com/minitest/minitest) — current implementation and version-specific parallel executor behavior.
- [Rails Testing Guide — Parallel Testing](https://guides.rubyonrails.org/testing.html#parallel-testing) — process/thread parallelism, per-worker databases, deterministic reproduction, and transaction limitations.
- [parallel_tests](https://github.com/grosser/parallel_tests) — process-level partitioning for Minitest/Rails and worker-specific database setup.
- [DatabaseCleaner](https://github.com/DatabaseCleaner/database_cleaner) — ORM-specific database cleanup strategies where transactional testing is insufficient.
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — CI matrices, parallel jobs, and failure handling.

- [RubyGems Guide — Creating a Gem](https://guides.rubygems.org/creating_gem/) — gem structure, gemspec metadata, and Minitest/RSpec test-suite examples for distributable gems.
- [Bundler — Using Bundler with Gems](https://bundler.io/guides/rubygems.html) — development dependency setup and gemspec integration.
- [Rails Guides — Getting Started with Engines](https://guides.rubyonrails.org/engines.html) — dummy applications, engine mounting, isolation, and host application integration.
- [Appraisal](https://github.com/thoughtbot/appraisal) — named dependency sets and testing Ruby libraries across dependency versions.

- [Rails Active Model Basics — Serialization](https://guides.rubyonrails.org/active_model_basics.html#serialization) — `serializable_hash`, included attributes, nested serialization, and JSON serialization behavior.
- [ActiveModel::Serialization API](https://api.rubyonrails.org/classes/ActiveModel/Serialization.html) — serialization fields and supported hash options.
- [ActiveModel::Serializers::JSON API](https://api.rubyonrails.org/classes/ActiveModel/Serializers/JSON.html) — `as_json`, `from_json`, and root behavior; verify against the target Rails version.
- [Ruby JSON standard library](https://docs.ruby-lang.org/en/master/JSON.html) — parsing/generation APIs and parser behavior; verify against the installed Ruby version.
- [RFC 8259 — The JSON Data Interchange Format](https://www.rfc-editor.org/rfc/rfc8259) — JSON data model, Unicode interoperability, and object-member ordering considerations.
- [Ruby String API — Unicode normalization](https://docs.ruby-lang.org/en/master/String.html#method-i-unicode_normalize) — normalization APIs; apply only when normalization is part of the application contract.

### Maintenance rule

Update the version and review date when making substantive changes. Append a change-log entry. Verify API-sensitive guidance against the exact Minitest/Rails version in the target project. Preserve historical source notes but do not treat them as current API authority. The official references above were checked on 2026-12-23; use documentation for the dependency version resolved by the target application's lockfile.


Action Cable and Rails testing references:
- Rails Testing Guide — Action Cable connection, channel, and broadcast testing: https://guides.rubyonrails.org/testing.html
- Rails Action Cable test guide source: https://github.com/rails/rails/blob/main/guides/source/testing.md
- Action Cable Channel::TestCase API: https://api.rubyonrails.org/classes/ActionCable/Channel/TestCase.html
- Turbo Streams handbook: https://turbo.hotwired.dev/handbook/streams



### Active Storage and external file-service references

- [Active Storage Overview](https://guides.rubyonrails.org/active_storage_overview.html) — attachment lifecycle, storage services, mirroring, direct uploads, CORS, processing, previews, testing, and orphan cleanup.
- [Rails Testing Guide — Active Storage](https://guides.rubyonrails.org/testing.html#testing-active-storage) — `file_fixture_upload`, explicit storage cleanup, fixture attachment setup, and test service overrides.
- [ActiveStorage::Blob API](https://api.rubyonrails.org/classes/ActiveStorage/Blob.html) — blob creation, signed IDs, integrity behavior, download, and purge APIs.
- [ActiveStorage::FixtureSet API](https://api.rubyonrails.org/classes/ActiveStorage/FixtureSet.html) — fixture blob creation and upload to a dedicated service.
- [ActiveStorage::Service API](https://api.rubyonrails.org/classes/ActiveStorage/Service.html) — adapter method contracts for upload, download, delete, and URL generation.
- [ActiveStorage::Variant API](https://api.rubyonrails.org/classes/ActiveStorage/Variant.html) — variant processing and storage semantics.
- [OWASP File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) — upload validation and file-serving security considerations.

### Action Mailbox and Action Text references

- [Action Mailbox Basics — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/action_mailbox_basics.html) — inbound routing, mailbox processing, lifecycle states, test helpers, and incineration.
- [ActionMailbox::TestHelper API](https://api.rubyonrails.org/classes/ActionMailbox/TestHelper.html) — inbound message test helpers; verify exact methods against the target Rails version.
- [ActionMailbox::TestCase API](https://api.rubyonrails.org/classes/ActionMailbox/TestCase.html) — Rails mailbox test case support.
- [Action Text Overview — Rails Guide](https://guides.rubyonrails.org/action_text_overview.html) — rich-text persistence/rendering, sanitization, attachments, Signed GlobalID attachables, and preload scopes.
- [ActionText::RichText API](https://api.rubyonrails.org/classes/ActionText/RichText.html) — rich-text rendering and plain-text behavior.
- [ActionText::Content API](https://api.rubyonrails.org/classes/ActionText/Content.html) — content parsing and attachable resolution.
- [Rails Security Guide](https://guides.rubyonrails.org/security.html) — XSS, sanitization, and safe handling of untrusted input.



### CLI, Rake, and Rails command references

- [Rake::Task API](https://ruby.github.io/rake/Rake/Task.html) — prerequisites, invocation lifecycle, task state, and `reenable`.
- [Rakefile documentation](https://github.com/ruby/rake/blob/master/doc/rakefile.rdoc) — task DSL, namespaces, arguments, and file tasks.
- [Rails Command Line Guide — Rails 8.1](https://guides.rubyonrails.org/v8.1/command_line.html) — Rails commands and `runner` application context.
- [Ruby OptionParser tutorial](https://docs.ruby-lang.org/en/master/optparse/tutorial_rdoc.html) — parsing, `parse!`, help, and invalid options.
- [Ruby Open3 API](https://docs.ruby-lang.org/en/master/Open3.html) — process streams, argument forms, environment, and exit status.

Confirm exact APIs against the consuming application's Ruby, Rake, and Rails versions. The Rails references are versioned; use the matching Rails documentation when the target application is not on Rails 8.1.



### Boot, autoloading, and reload lifecycle references

- [Autoloading and Reloading Constants — Rails Guide](https://guides.rubyonrails.org/autoloading_and_reloading_constants.html) — Zeitwerk paths, constant naming, eager loading, reloads, stale objects, and initialization restrictions.
- [Testing Rails Applications — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/testing.html) — eager-load testing in CI and with `Rails.application.eager_load!`.
- [Configuring Rails Applications — Rails Guide](https://guides.rubyonrails.org/configuring.html) — initializer locations, initialization events, `to_prepare`, and environment configuration.
- [The Rails Initialization Process — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/initialization.html) — boot stages and initialization lifecycle.

Check the consuming application's Rails version before applying configuration helpers; autoloading defaults and reload APIs vary across Rails releases.



### 2.34.0 references

- [Upgrading Ruby on Rails](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) — staged framework upgrades, deprecations, and framework defaults.
- [RSpec Rails supported versions](https://github.com/rspec/rspec-rails) — adapter-specific Rails compatibility policy.
- [RSpec Rails upgrade notes](https://rspec.info/features/8-0/rspec-rails/upgrade/) — version-specific adapter migration notes.
- [Minitest](https://github.com/minitest/minitest) — runtime compatibility and release policy.



### 2.35.0 references

- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — test commands, CI, and parallel execution.
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — matrices, fail-fast, continue-on-error, and concurrency.
- [GitHub Actions matrix guide](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/run-job-variations) — matrix expansion and failure handling.
- [RSpec Core documentation](https://rspec.info/documentation/) — random execution and seed reproduction.
- [Minitest](https://github.com/minitest/minitest) — runner behavior and seed options.



### 2.36.0 references

- [Mutation Testing — Martin Fowler](https://martinfowler.com/articles/micro-mutations.html) — interpreting mutations and test effectiveness.
- [Mutant](https://github.com/mbj/mutant) — Ruby mutation tool; verify current test-adapter support.
- [RSpec Core documentation](https://rspec.info/documentation/) — RSpec matcher and execution behavior.
- [Minitest](https://github.com/minitest/minitest) — runner and assertion reference.



### 2.37.0 references

- [W3C WCAG 2.2 Quick Reference](https://www.w3.org/WAI/WCAG22/quickref/) — accessibility success criteria and techniques.
- [WAI-ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/) — keyboard interaction patterns and widget semantics.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — browser/system testing integration.
- [Capybara](https://github.com/teamcapybara/capybara) — browser interaction and selector APIs.



### 2.38.0 references

- [OpenFeature Evaluation Context specification](https://openfeature.dev/specification/sections/evaluation-context/) — targeting keys and evaluation context.
- [OpenFeature Evaluation Context concepts](https://openfeature.dev/docs/reference/concepts/evaluation-context/) — context propagation and privacy concerns.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — request/system integration boundaries.

### 2.39.0 references

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — Rails/Minitest test cases, fixtures, integration/system testing, and lifecycle; select the guide matching the application.
- [Minitest official repository](https://github.com/minitest/minitest) — public Minitest runner, assertions, lifecycle, and version information.
- [Rails API documentation](https://api.rubyonrails.org/) — public Rails test helper APIs; use the version matching the lockfile.

### 2.40.0 references

- [Minitest official repository](https://github.com/minitest/minitest) — test case lifecycle, test discovery, assertions, and mock support.
- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — Rails-specific test case selection and lifecycle; verify against the target Rails version.
- [GitLab testing best practices](https://docs.gitlab.com/development/testing_guide/best_practices/) — large Rails application examples for reusable support and data setup; treat as a case study rather than a framework contract.

### 2.41.0 references

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — Rails fixtures, transactional tests, test database lifecycle, and parallel execution; use the target Rails version.
- [Minitest official repository](https://github.com/minitest/minitest) — test execution and lifecycle APIs.
- [OWASP Testing Guide](https://owasp.org/www-project-web-security-testing-guide/) — privacy and test-data security considerations for synthetic/anonymized datasets.

### 2.42.0 references

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — Rails test boundary and test execution reference; version-match to the application.
- [Minitest official repository](https://github.com/minitest/minitest) — runner, seed, assertions, and lifecycle APIs.
- [Mutant](https://github.com/mbj/mutant) — mutation testing as a diagnostic for test effectiveness; interpret surviving and equivalent mutations individually.
- [W3C accessibility evaluation overview](https://www.w3.org/WAI/test-evaluate/) — accessibility requires human evaluation alongside automated checks.

## 74. Change log

- **2026-12-27 — 2.75.0:** Synchronized shared release metadata after the Rails / Active Support RSpec audit. No Minitest API guidance or examples changed; Minitest 6.1.0 and `minitest-mock` 5.27.0 runtime verification remains blocked by package access.

- **2026-12-27 — 2.74.0:** Synchronized the shared release metadata. Minitest guidance and examples were not changed in this iteration.

- **2026-12-26 — 2.73.0:** Shared release metadata update only. No Minitest APIs, guidance, or examples changed; this iteration audits RSpec Core configuration/expectation fragments and improves a plain-Ruby polling helper in the RSpec handbook.

- **2026-12-26 — 2.72.0:** Shared release metadata update only. No Minitest APIs, guidance, or examples changed; this iteration audits current RSpec Core readiness and records the package-network blocker.

- **2026-12-26 — 2.71.0:** Shared release metadata update only. No Minitest APIs, guidance, or examples changed; the new isolated RSpec Core execution bundle is maintained outside the Minitest handbook.

- **2026-12-26 — 2.70.0:** Synchronized the shared release version. No Minitest guidance or examples changed; this iteration corrects an RSpec optional-dependency loading example.
- **2026-12-26 — 2.69.0:** Synchronized the shared release version with the RSpec handbook. No Minitest guidance or examples changed in this release; the supplementary Core behavior probe in the source-audit package uses Minitest only as a clearly labelled non-RSpec cross-check.
- **2026-12-26 — 2.68.0:** Shared release metadata update for the RSpec Core candidate audit and corrections. No Minitest API guidance or examples changed; Minitest 6.1.0 with `minitest-mock` 5.27.0 and Rails adapter runtime checks remain pending.

- **2026-12-26 — 2.66.0:** Shared release update for the RSpec persistence/factory dependency audit and Rails/RSpec example corrections. No Minitest API or example changed; Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime verification remains blocked by RubyGems DNS.

- **2026-12-26 — 2.65.0:** Shared release update for the RSpec Rails / Active Support dependency audit and corrections to Rails-lane examples. No Minitest API or example changed; Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime verification remains blocked by RubyGems DNS.

- **2026-12-26 — 2.64.0:** Shared release update for the RSpec Core configuration/API review, Rails matcher reclassification, and missing `timeout` require correction. No Minitest API or example changed; Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime verification remains blocked by RubyGems DNS.

- **2026-12-26 — 2.63.0:** Shared release update for the corrected RSpec CamelCase ActiveSupport dependency routing and the 19-spec-block dependency audit. No Minitest APIs or examples changed; Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime verification remains blocked by RubyGems DNS.
- **2026-12-26 — 2.62.0:** Shared release update for the refined RSpec dependency triage and standalone Ruby subject probe. No Minitest APIs or examples changed; Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime verification remains blocked by RubyGems DNS.
- **2026-12-26 — 2.61.0:** Shared release for the RSpec handbook-fence dependency triage and CI-evidence scope audit. No Minitest APIs or examples changed; Minitest 6.1.0/minitest-mock 5.27.0 runtime verification remains blocked by unavailable RubyGems access.
- **2026-12-26 — 2.60.0:** Shared release for the RSpec Rails application-execution evidence update. No Minitest APIs or examples changed; Minitest 6.1.0/minitest-mock 5.27.0 runtime verification remains blocked by unavailable RubyGems access.
- **2026-12-26 — 2.59.0:** Shared release for the RSpec 3.13 CI-evidence scope audit. No Minitest guidance or examples changed; the v2.58.0 Minitest 6.1.0/minitest-mock source audit and runtime limitations remain in force.
- **2026-12-26 — 2.58.0:** Audited exact upstream Minitest 6.1.0 and minitest-mock 5.27.0 source tags. Fixed two advanced examples that constructed `Minitest::Mock` without explicitly requiring `minitest/mock`; the second example also now requires `stringio`. Both corrected snippets passed under Minitest 5.20.0 (2 tests, 4 assertions, 0 failures/errors/skips). This is source/API review plus Minitest 5 validation, not Minitest 6 runtime execution.
- **2026-12-26 — 2.57.0:** Expanded local runtime verification on Minitest 5.20.0 to 10 tests and 28 assertions, covering contract modules, mock argument/order verification, `assert_mock`, normal/exceptional stub restoration, lifecycle, exception/nil/output assertions, and the Spec wrapper. Minitest 6.1 and Rails runtime remain unverified.
- **2026-12-26 — 2.56.0:** Re-ran a focused Minitest 5.20.0 runtime probe for contract-module behavior, Minitest::Mock verification, Object#stub restoration after normal and exceptional exits, setup/teardown, and Minitest::Spec expectation wrapping (6 tests, 9 assertions, 0 failures/errors). A code-fence-only scan found none of the documented Minitest 6 removed APIs in executable Ruby examples. Minitest 6.1.0 remains unexecuted.
- **2026-12-26 — 2.55.0:** Recorded pack CI execution of the curated Minitest handbook example on Ruby 3.2/3.3/3.4 using Minitest 5.25.1/5.20.0/5.25.4. Clarified that Minitest 6.1 fixture evaluation is static and is not Minitest 6 runtime evidence; the current consumer version remains dependent on its own lockfile.

- **2026-12-26 — 2.54.0:** Re-ran focused runtime verification on Ruby 3.3.8 / Minitest 5.20.0: 8 tests, 14 assertions, 0 failures, 0 errors, 0 skips. Separately attempted to install Minitest 6.1.0 and `minitest-mock`; both installs were blocked by DNS failure resolving `rubygems.org`. Minitest 6 runtime remains unverified; all 148 fenced Minitest examples pass `ruby -c`.
- **2026-12-26 — 2.53.0:** Executed representative Minitest examples under the locally installed Minitest 5.20.0 (7 tests, 12 assertions, no failures/errors/skips), covering contract modules, mocks, scoped stubs/restoration, setup/teardown, and spec-style expectations. Minitest 6 and Rails integration remain unexecuted here.
- **2026-12-26 — 2.52.0:** Added an evidence-backed Minitest 5/6 compatibility boundary, including the Minitest 6 removal of legacy APIs and extraction of mocks/stubs into the separate `minitest-mock` gem. Clarified the dependency requirement for mock examples and recorded that local runtime smoke validation used Minitest 5.20.0 only.

- **2026-12-26 — 2.51.0:** Completed the paired semantic consistency audit for the Minitest guide. Verified setup/teardown lifecycle, mock verification and thread-safety boundaries, message ownership, retries, transactional concurrency, isolation, and test-contract reuse; no contradictory Minitest guidance or RSpec syntax leakage required a rule change.

- **2026-12-26 — 2.50.0:** Reconciled the supplied testing-source corpus to the canonical RSpec/Minitest guide sections. Added source-to-document attribution and explicit framework boundaries; no duplicate or unsupported testing rules were added.

- **2026-12-26 — 2.49.0:** Completed a testing-only audit of *Ruby - Code Reasoning & Benchmark* (Turing senior Ruby engineer role description, 2 pages). It requests edge-case-rich correctness suites, clear problem specifications, test automation/benchmarking, and performance evaluation, but provides no test examples, harness, measurement protocol, or RSpec/Minitest APIs. Those broad themes are already addressed by existing handbook sections; no duplicate testing guidance was added.

- **2026-12-26 — 2.48.0:** Audited the supplied *Design Patterns in Ruby* catalogue for RSpec/Minitest relevance. The three-page source lists pattern descriptions and links but contains no testing-framework APIs, test examples, or testing-specific practices; no new handbook guidance was added. Recorded the source boundary to prevent unrelated pattern material from expanding the testing-only scope.

- **2026-12-26 — 2.47.0:** Added Minitest-specific application of POOD Chapter 9: place state/result assertions at the receiving object's public boundary, distinguish outgoing command expectations from ordinary query calls, reuse role-contract modules for adapters and fakes, and separate shared inherited-interface tests from subclass-specific behavior. Updated provenance; no RSpec syntax was added.
- **2026-12-26 — 2.46.0:** Version aligned with the shared testing-docs release after the *RSpec Book* audit. No Minitest practices, examples, or recommendations changed.
- **2026-12-26 — 2.45.0:** Release-version alignment with the RSpec-focused source audit. No Minitest rules or examples changed in this release.

- **2026-12-26 — 2.43.0:** Completed a direct source audit of *Programming Ruby 3.3*, Chapter 13 (PDF pp. 95–102). Added precise source/page traceability and confirmed that the unit-isolation rationale, framework-selection guidance, Minitest autorun, verified mocks, and test selection/seed behavior were already covered; no duplicate testing rules were added.
- **2026-12-26 — 2.44.0:** Completed a direct source audit of *The Well-Grounded Rubyist*, 2nd edition, Chapter 15.5 (PDF pp. 689–693). Added chapter/page traceability and a historical-API warning; setup isolation, autorun, assertions, seed reporting, and failure/error/skip semantics were already covered, so no duplicate practices were added.

- **2026-12-24 — 2.42.0:** Added final completeness and release-governance review: risk-based behavior inventory, test-layer mapping, negative/boundary/recovery paths, async/distributed contracts, security/privacy, coverage/mutation interpretation, CI evidence, and unresolved-gap register.

- **2026-12-24 — 2.41.0:** Added Advanced test-data reliability: minimal datasets, reference-data lifecycle, deterministic factories/fixtures, persistence semantics, time/locale identity, tenant/shard/worker isolation, anonymized production-shaped data, cleanup, and reproducibility.

- **2026-12-24 — 2.40.0:** Added Test architecture and reusable patterns: test-boundary selection, shared examples/contracts, support-helper design, verifying doubles/fakes, lifecycle cleanup, adapter-specific contracts, and anti-overengineering guidance.

- **2026-12-24 — 2.39.0:** Added Documentation correctness and version audit: evidence hierarchy, dependency/adapter version traceability, example verification labels, host assumptions, public APIs, RSpec/Minitest separation, source links, and release checklist.

- **2.38.0:** Added Feature-flag and progressive-delivery testing: targeting context, deterministic cohorts, default/fallback behavior, provider failure, kill switches, cache invalidation, privacy, and rollout transitions. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.37.0:** Added Accessibility regression testing: semantic HTML, accessible names, labels, keyboard/focus behavior, validation announcements, dialogs, dynamic updates, contrast, and audit-tool boundaries. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.36.0:** Added Mutation-based test effectiveness: behavior-sensitive mutations, surviving-mutant triage, equivalent mutants, boundary operators, domain invariants, and mutation-driven test review. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.35.0:** Added CI test-pipeline reliability: runtime matrices, sharding, deterministic seeds, isolated services, artifact evidence, selective execution, retry policy, and trustworthy required checks. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.34.0:** Added Ruby/Rails/framework upgrade compatibility: supported-version matrices, deprecation budgets, framework-default transitions, dependency resolution, API compatibility, and staged upgrade rehearsals. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.33.0:** Added advanced Rails boot, initialization, Zeitwerk autoloading, and reload lifecycle testing: eager-load CI checks, namespace/constant mappings, reloadable versus autoload-once paths, initializer dependency contracts, `to_prepare` idempotence, stale class references, environment-specific boot, custom loader paths, engine/gem host loading, and concurrency-aware loading tests. Checked official Rails autoloading, testing, configuration, and initialization guides; verify helper availability against the target Rails release.

- **2.32.0:** Added advanced CLI, Rake task, and Rails command-entry testing: OptionParser and argument isolation, streams/exit status, Open3 subprocess contracts, environment and filesystem isolation, Rake prerequisites and invocation state, Rails runner/application boot, destructive-task safeguards, file timestamps, installed gem executables, and command-injection/path-security cases. Checked official Ruby, Rake, and Rails references; verify APIs against the consuming application's locked versions.

- **2.31.0:** Completed a documentation quality and consolidation pass: repaired contiguous section numbering and stale Minitest subsection labels; reconciled the README release history and coverage map; added framework-boundary and API-version verification guidance; checked for duplicate substantive paragraphs and identical Ruby examples; and refreshed official Rails/RSpec source references. All fenced Ruby examples passed syntax validation; this is not a runtime test claim.

- **2.30.0:** Added Dummy/host application integration, mount paths and route isolation, namespacing, migrations and task installation, generators, middleware/initializers, assets/locales, optional dependencies, gem packaging, and host compatibility matrices. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.29.0:** Added Stable query budgets, N+1 regressions, SQL instrumentation, eager-loading contracts, allocations and memory, benchmark methodology, pagination scalability, cache effects, and performance CI discipline. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.28.0:** Added Policy decision matrices, collection scopes, object/action/field authorization, tenant isolation, privilege transitions, nested resources, authorization gaps, policy verification hooks, caching, and request-level regression tests. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.27.0:** Added Writer/reader roles, read-after-write consistency, replica lag, shard routing and tenant isolation, connection restoration, read-only enforcement, cross-database transaction limits, and database task coverage. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.26.0:** Added Migration directionality and reversibility, schema drift, lock and statement timeouts, concurrent indexes, expand/contract deploys, backfills, constraints, adapter differences, and production-scale safety checks. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.25.0:** Added Rails encrypted credentials, environment-specific secret resolution, master-key handling, CI/development isolation, secret-provider contracts, rotation overlap, failure modes, and prevention of secret leakage. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.24.0:** Added Active Record Encryption and sensitive-data persistence testing: encrypted attribute contracts, deterministic versus non-deterministic query behavior, key configuration/isolation, previous-scheme compatibility and rotation, tenant/context isolation, serialization/export/job boundaries, plaintext leakage checks, corrupt ciphertext/key-provider failure handling, and migration/backfill rollout testing.

- **2026-12-24 — 2.23.0:** Added advanced Rails I18n/localization testing for supported-locale policy, request-scoped locale restoration, translation completeness, fallback chains, locale-specific pluralization, interpolation/HTML safety, date/time/number/currency formats, model labels and validation messages, localized routes/views, Unicode/RTL boundaries, background-job and mailer propagation, backend adapters, and release artifact checks. Checked current Rails I18n/configuration guides and Rails integration-testing references.


- **2026-12-24 — 2.22.0:** Added advanced Action Mailer/outbound email testing for message contracts, multipart content, parameterized mailers, deterministic URLs/locales/time zones, attachments, enqueue-versus-delivery semantics, scheduling/retries, callbacks, interceptors/observers, provider failures, recipient privacy, previews, and bulk fan-out. Checked current Rails Action Mailer and testing APIs.

- **2026-12-23 — 2.21.0:** Added Action Mailbox and Action Text testing for inbound routing/MIME/security, authorization, idempotency/retries, outbound notifications, retention/privacy, rich-text persistence/rendering, XSS sanitization, embedded attachments/Signed GlobalIDs, browser integration, and performance.

- **2026-12-23 — 2.20.0:** Added advanced Active Storage and external file-service testing for uploads, attachment lifecycle, metadata/content security, direct uploads and signed IDs, test service configuration, variants/previews, analysis/purge jobs, mirror/migration behavior, provider failures, download authorization, and isolated cleanup.

- **2026-12-23 — 2.17.0:** Added advanced GraphQL testing for schema contracts, resolver and nested-field authorization, null propagation, mutation atomicity/input coercion, pagination/cursors, batching/N+1 and loader isolation, query depth/complexity limits, subscriptions, and schema evolution.

- **2026-12-23 — 2.16.0:** Added advanced API and serialization edge-case testing for request/response contracts, absent/null/empty distinctions, decimal precision, date/time boundaries, Unicode and encoding behavior, nested payload limits, pagination/cursor semantics, serializer allowlists, schema evolution, and bounded property/round-trip tests.
- **2026-12-23 — 2.15.0:** Added file/upload/storage/ingestion testing for multipart validation, content detection, path safety, Active Storage and signed access, provider failures, streaming, malware quarantine, archive limits, CSV/JSON/XML imports, atomicity, retries, idempotency, cleanup, and privacy.
- **2026-12-23 — 2.14.0:** Added advanced authentication, identity, and cryptographic boundary testing for JWT claim/signature validation, refresh-token rotation and replay, OAuth/OIDC state and PKCE, API-key lifecycle, password reset, MFA/recovery, signed webhook freshness/deduplication, key rotation, provider failure, and secret redaction.
- **2026-12-23 — 2.13.0:** Added advanced Rails security and authorization testing for policy matrices, privilege transitions, IDOR/tenant isolation, mass assignment, sensitive-data exposure, session/token lifecycle, rate limits, security headers, and authorization-cache invalidation.
- **2026-12-23 — 2.12.0:** Added Rails test-isolation and lifecycle reliability guidance for `Current` state, exception-safe cleanup, real commit/`after_commit` behavior, time/config restoration, jobs/mail, cache namespaces, process globals, and teardown after partial setup.
- **2026-12-23 — 2.11.0:** Added advanced test-data engineering guidance for fixture/factory strategy, deterministic data, tenant isolation, cleanup and transaction visibility, parallel resource namespaces, reference-data idempotency, migration testing, bounded large datasets, and test-pollution diagnosis.
- **2026-12-23 — 2.10.0:** Added distributed-systems and cross-component integration testing for transactional outboxes, inbox deduplication, at-least-once delivery, eventual consistency, retry/backoff, ambiguous remote outcomes, service contracts, distributed locks/leases, cache and multi-database consistency, and failure-injection matrices.
- **2026-12-23 — 2.9.0:** Added deterministic concurrency and race-condition testing, independent database connections, locking/isolation, parallel worker resource isolation, concurrent request/job idempotency, deadlock/retry policy, stress/soak boundaries, and intermittent-failure diagnostics.
- **2026-12-23 — 2.7.0:** Added Minitest-specific observability testing for structured logs/redaction, scoped notifications, metrics/tracing, error reporting, audit records, health checks, and operational dependency failures. Checked current Rails instrumentation, error reporting, notifications, health-check, and OWASP logging references.

- **2026-12-23 — 2.6.0:** Added deterministic time-dependent testing for clock control, expiry boundaries, time zones/DST/calendar arithmetic, scheduled jobs, cache expiry/invalidation, credential expiry, and database timestamp precision. Checked Rails ActiveSupport time-helper, time-zone, and caching references.


- **2026-12-23 — 2.5.0:** Added advanced API and external-boundary contract testing for JSON representations, compatibility, GraphQL schema/transport, external HTTP clients, consumer/provider contracts, webhook authenticity/replay/deduplication, Action Cable contracts, and deterministic network isolation. Checked current Rails, GraphQL-Ruby, VCR, WebMock, and OWASP references.

- **2026-12-23 — 2.4.0:** Added advanced Rails system/browser testing for driver selection, JavaScript scenarios, Capybara synchronization, accessible selectors, multi-user sessions, uploads/downloads, screenshots and diagnostics, accessibility/responsive behavior, database isolation, and flaky-test remediation. Checked current Rails and Capybara references.

- **2026-12-23 — 2.3.0:** Added advanced controller/request/response testing for strong parameters, callback and middleware behavior, content negotiation, HTTP caching/ETags, streaming, exception mapping, API version compatibility, pagination/sorting/filtering, and idempotency. Checked current Rails Guides and API references.


- **2026-12-23 — 2.2.0:** Added advanced Active Record lifecycle testing for callbacks/transaction timing, validation contexts, dirty tracking, nested attributes/autosave, STI/polymorphic/delegated associations, scopes, enums/custom types, serialization, counter caches/touch, and soft deletion/restoration. Checked current Rails Guides and API references.


- **2026-12-23 — 2.0.0:** Added Minitest consumer contract modules, public API/deprecation checks, historical serialization compatibility fixtures, database adapter contracts, optional dependency/plugin isolation, and clean consumer installation/release-candidate verification.

- **2026-12-23 — 1.9.0:** Added public API and clean-process loading tests for distributable Ruby gems, reusable Minitest adapter contracts, gemspec/package-artifact validation, compatibility promises, Rails engine dummy/host app testing, mounted request tests, namespace/migration integration checks, and Ruby/Rails/dependency matrices with Appraisal guidance. Verified RubyGems, Bundler, Rails Engines, and Appraisal references.

- **2026-12-23 — 1.8.0:** Added test-suite architecture guidance for reusable contract tests and support modules, Minitest/Rails parallel execution, process/thread isolation, database cleanup/transactions, performance profiling, CI sharding/reporting, and Ruby/Rails/Minitest upgrade checks. Checked Minitest, Rails parallel testing, parallel_tests, DatabaseCleaner, and GitHub Actions references.

- **2026-12-22 — 1.7.0:** Added advanced Rails feature/integration testing for Action Cable, Active Storage, Action Mailer, Turbo Streams, GraphQL-Ruby, inbound webhooks, cache invalidation, audit records, and cross-feature integration review.

- **2026-12-22 — 1.6.0:** Added advanced browser/API security testing for session lifecycle, token scopes/revocation, OAuth state/redirect/PKCE boundaries, CORS, security headers, and system-test regression workflows.
- **2026-12-22 — 1.5.0:** Added security-focused Minitest integration-testing guidance for authentication/authorization matrices, IDOR and multi-tenant isolation, mass assignment and privilege escalation, sensitive-data exposure, file uploads, CSRF/session/rate-limit/header behavior, and security regression review. Verified Rails and OWASP references.

- **2026-12-22 — 1.4.0:** Added coverage interpretation, Mutant Minitest integration guidance, PropCheck-based property testing, bounded fuzz testing, counterexample/seed reproduction, and a layered testing workflow. Checked current Mutant, PropCheck, and SimpleCov references.
- **2026-12-22 — 1.3.0:** Added a risk-based test-review rubric, review anti-patterns, Minitest seed/name reproduction, isolation diagnostics, flaky-test remediation, failure-report evidence, and test-suite performance guidance. Clarified which Rake diagnostics are generated by `Minitest::TestTask` rather than guaranteed Rails commands.
- **2026-12-22 — 1.2.0:** Integrated this handbook with `agentic-rails-pack` documentation and canonical test-engineering skill references; recorded the pack's locked RSpec toolchain and clarified that Minitest guidance is for Minitest-based consuming applications, not a second framework in the pack.

- **2026-12-22 — 1.1.0:** Added advanced service/collaboration tests, Active Job enqueue/execution/retry patterns, external HTTP boundary examples, database constraints, synchronized concurrency testing, idempotency, and failure recovery.
- **2026-12-22 — 1.0.0:** Initial consolidated Minitest reference assembled from the supplied books and the established testing quality standard. Includes test case structure, assertions, mocks/stubs, Rails testing, data, reliability, TDD, and review guidance.

- **2026-12-29 — 2.78.0:** Shared release metadata synchronized with the RSpec handbook. No Minitest guidance or examples changed in this release.

- **2026-12-28 — 2.77.0:** Shared release metadata synchronized with the RSpec handbook. No Minitest guidance or examples changed in this release.
