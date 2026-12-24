# Minitest

Reference for the `rails-test-engineering` skill. Load when the consuming repository uses Minitest or Rails' default test stack. Follow the application's installed Minitest and Rails versions; do not add a second test framework.

## Minitest version compatibility

Minitest 5 and Minitest 6 have materially different test-double packaging:

- Minitest 5 included `minitest/mock`, which provides `Minitest::Mock` and `Object#stub`.
- Minitest 6 removed `minitest/mock` from the core gem. The functionality is distributed separately as `minitest-mock`. When a suite uses `Minitest::Mock` or `Object#stub`, add `minitest-mock` to the test group and require `minitest/mock`; do not assume `rails/test_help` loads it.
- Minitest 6 removed the legacy `MiniTest` compatibility namespace. Use `Minitest::Test`.
- Minitest 6 removed the old expectations mixed into `Object`; do not copy legacy `must_equal` examples unless the project explicitly uses a compatible spec extension.
- Minitest 6 rejects `assert_equal(nil, actual)`; use `assert_nil(actual)`. It also removed `assert_send`; use `assert_predicate` or `assert_operator` when those express the contract.

Read the version from `Gemfile.lock`. Keep optional test-double dependencies test-only and add them only when the suite uses those APIs.

## Detect and run the existing suite

- Identify `test/`, `test/test_helper.rb`, `test/application_system_test_case.rb`, and `minitest` / `rails/test_help` requires.
- Inspect `Gemfile.lock`, the consuming application's configured test runner, Rake tasks, CI workflows, and custom tasks before choosing commands. Do not assume a command from another Rails version or repository.
- Resolve Rails test commands from `data/test-engineering/tools.yml` and confirm that the selected task exists for the installed Rails version. The tool registry is the single source for command literals; this reference owns test design and API semantics.
- Plain Ruby suites commonly run with `ruby -Itest test/path/to/example_test.rb` or the project's Rake task.
- Use Minitest's `--help` for runner options. Preserve and report the random seed when diagnosing order-dependent failures; reproduce with the same seed using the runner's supported seed option.
- Do not run a test file by guessing its load path. Follow the project's `test_helper`, `lib`, and Bundler conventions.

## Test case structure and lifecycle

The default assertion-style API is a class inheriting from `Minitest::Test`. Public instance methods whose names begin with `test_` are runnable tests. Minitest creates a fresh test instance per test method; do not depend on instance variables being shared between tests.

```ruby
require "test_helper"

class OrderTotalTest < ActiveSupport::TestCase
  test "includes only billable line items" do
    order = Order.new(line_items: [
      LineItem.new(price_cents: 500, billable: true),
      LineItem.new(price_cents: 900, billable: false)
    ])

    assert_equal 500, order.total_cents
  end
end
```

- Use `setup` for per-test arrangement and `teardown` for cleanup that is not already owned by Rails or another test helper. Keep setup small and make behaviorally important state visible in the test.
- In Rails, inherit from the narrowest existing test base (`ActiveSupport::TestCase`, `ActionDispatch::IntegrationTest`, `ActionDispatch::SystemTestCase`, `ActiveJob::TestCase`, or the relevant mailer/channel base) so Rails integrations and helpers are loaded.
- When overriding lifecycle hooks such as `setup` or `teardown`, call `super` exactly once. Prefer `setup do ... end` / `teardown do ... end` only where supported by the installed Minitest version and local conventions.
- Keep teardown exception-safe. Use `ensure` for manually acquired resources; do not duplicate Rails transactional fixture cleanup.
- Minitest randomizes test method order by default. Tests must not rely on execution order, prior test state, shared mutable constants, or leaked stubs.
- A skipped test is not passing coverage. Explain why it is skipped and keep skips narrow and temporary.

## Assertions

Use assertions that state the contract directly. For equality, the expected value is the first argument and the actual value is the second. For captured output, keep the expected string in a named variable or heredoc instead of embedding escaped newline sequences in the example.

| Intent | Assertion |
|---|---|
| truthy / falsy | `assert(value)`, `refute(value)` |
| equality / identity | `assert_equal(expected, actual)`, `assert_same(expected, actual)` |
| nil / empty / inclusion | `assert_nil(value)`, `assert_empty(collection)`, `assert_includes(collection, item)` |
| type / interface | `assert_instance_of(klass, value)`, `assert_kind_of(klass, value)`, `assert_respond_to(value, :call)` |
| predicate / operator | `assert_predicate(value, :valid?)`, `assert_operator(actual, :>, minimum)` |
| matching / collection | `assert_match(pattern, string)`, `assert_includes(collection, item)` |
| exception contract | `error = assert_raises(DomainError) { operation }` |
| output | `assert_output(expected_output) { operation }`, `assert_silent { operation }` |
| explicit failure | `flunk("reason")` |

- Use `refute_equal`, `refute_nil`, `refute_empty`, `refute_includes`, `refute_match`, and other matching refutations when the negative condition is the contract.
- For floating-point values, use `assert_in_delta` or `assert_in_epsilon`, not exact equality.
- Assert the exception class and, when relevant to the contract, its structured attributes or stable message. Avoid brittle full-message matching when the message is incidental.
- Use one example per behavior. Multiple assertions are appropriate when they jointly establish one outcome (for example, response status, body, and persisted state); split unrelated behaviors.
- Avoid tautological expectations: calculate expected values independently from the implementation and use known literals or a separate oracle.
- Do not assert private method calls, incidental collaborator ordering, or exact SQL unless those details are explicitly part of the public contract.

## Rails fixtures and database state

- Reuse the application's existing fixtures, factories, or builders. Rails fixtures are loaded through the Rails test base and configured test helper; do not manually reload or delete fixture data without understanding the suite's transaction strategy.
- Prefer explicit fixture attributes for behaviorally important values. Avoid hidden fixture dependencies and cross-test mutation of shared fixture objects.
- Rails normally wraps tests in transactions. Do not add manual cleanup for records already rolled back by transactional tests.
- Tests that require independently committed transactions or concurrent database connections may need transactional tests disabled for that test class. Scope the change narrowly and provide explicit cleanup; never disable transactional tests globally to make one test pass.
- Keep request, integration, and system tests at the boundary that proves their distinct contract. Do not duplicate every model assertion at every layer.
- Use `assert_response`, `assert_redirected_to`, `assert_select`, parsed response bodies, persisted state, and Rails' job/mail delivery helpers as appropriate to the boundary.

## Stubs and mocks

- Prefer real application objects and collaborators. Use a fake when a small in-memory implementation can model the boundary behavior.
- `Object#stub` is supplied by the mock/stub support (`minitest/mock` from Minitest 5, or the separate `minitest-mock` gem with Minitest 6). Its block scopes the replacement and restores it even when the block raises. Do not leave global stubs active across tests.
- Use `Minitest::Mock` only when an interaction is itself the contract (for example, a required outbound gateway call). Set expected calls and arguments, execute the operation, then call `verify`.
- Do not mock the object under test or every internal collaborator. Prefer asserting the observable result or effect.
- Stubs do not prove that the real external service follows its protocol. Add a focused contract/integration test where the external boundary warrants it.
- Minitest mocks are not thread-safe. Do not share one mock across concurrent threads; use a thread-safe fake or assert the completed observable outcome instead.
- Never use mocks as authorization or security controls. They are test tools, not production enforcement.

```ruby
# Gemfile (Minitest 6): gem "minitest-mock", group: :test
# test helper or spec file:
require "minitest/mock"

gateway = Minitest::Mock.new
gateway.expect(:charge, :approved, [order.total_cents])

result = Checkout.call(order, gateway: gateway)

assert_equal :approved, result.status
gateway.verify
```

## Rails jobs, mailers, requests, and system tests

- For enqueue behavior, use `assert_enqueued_with` / `assert_enqueued_jobs` inside `perform_enqueued_jobs` or the appropriate Active Job test helper block; assert the enqueue contract at the caller boundary.
- Test job execution separately with `perform_enqueued_jobs` or `perform_now` when proving the job's perform behavior. Calling `perform_now` alone does not prove that the caller enqueued the job correctly.
- Use `assert_enqueued_email_with`, `assert_emails`, `assert_no_emails`, and `assert_performed_jobs` as appropriate to the Rails version and mail delivery adapter.
- Request/integration tests should assert HTTP status, response contract, authorization, and meaningful persisted side effects.
- System tests should cover important user-visible flows, not every validation or domain rule. Prefer stable selectors and observable UI state over implementation details.
- Use Rails time helpers for time-dependent behavior and restore time after the example. Avoid sleeps; control time or wait on an explicit condition with a bounded timeout.

## Parallel execution and determinism

- Distinguish plain Minitest's parallel execution from Rails' parallel test runner. Rails configures workers in the test helper; current Rails supports process and thread modes, with different isolation implications.
- Treat process workers and thread workers differently. Threads share process memory; protect or eliminate mutable global/class state and shared resources. Processes isolate memory but can still collide on databases, ports, files, queues, and external services.
- Use worker-aware database setup and unique temporary paths/ports/names. Avoid fixed ports, shared output files, global arrays, and order-dependent constants.
- Keep random ordering enabled unless there is a measured reason to change it. A failure that appears only under one seed is a test isolation defect to diagnose, not a reason to pin the suite permanently to that seed.
- Do not add parallelization until tests are safe and the measured suite benefits from it. See the determinism-and-flakiness and parallelism-performance-ci references for suite-level policies.

## Anti-patterns

- one test method that verifies many unrelated behaviors;
- using `assert_equal(actual, expected)` with reversed arguments;
- exact float equality;
- shared mutable test data or order-dependent setup;
- broad `setup` that hides the scenario and creates unused records;
- manually deleting records already covered by transactional fixtures;
- disabling transactions globally;
- unverified mocks or mocks of the system under test;
- stubs that leak beyond their block;
- `sleep` as synchronization;
- treating a green enqueue test as proof that the job performs correctly;
- treating a skipped test as coverage;
- adding Minitest to a project that intentionally uses RSpec without an explicit migration decision.

## Review checklist

- [ ] Existing Minitest version, Rails test base, helpers, and commands identified.
- [ ] Test names describe one observable behavior.
- [ ] Expected values are independent and `assert_equal` arguments are correctly ordered.
- [ ] Setup and teardown are per-example, minimal, and call `super` when overridden.
- [ ] Fixtures and transactional isolation follow repository conventions.
- [ ] Doubles are limited to external boundaries and verified when using `Minitest::Mock`.
- [ ] Job enqueue and job execution contracts are tested at their respective boundaries.
- [ ] Time, randomness, network, filesystem, and parallel workers are deterministic.
- [ ] Focused tests, affected suite, and CI-equivalent checks are run.

## Sources and version notes

- Minitest upstream project and README: https://github.com/minitest/minitest
- Minitest 6 history (mock extraction and breaking changes): https://github.com/minitest/minitest/blob/master/History.rdoc
- Separate mock/stub package: https://github.com/minitest/minitest-mock
- Rails Testing Applications guide: https://guides.rubyonrails.org/testing.html
- Rails Active Job Basics: https://guides.rubyonrails.org/active_job_basics.html
- Confirm APIs against the version in `Gemfile.lock`. Rails test helpers and Minitest integration evolve independently; do not copy a current guide's APIs into an older application without checking availability.
