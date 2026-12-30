# RSpec Testing Guide for Ruby and Rails

> **Status:** Living consolidated reference
> **Version:** 2.78.0
> **Last reviewed:** 2026-12-29
> **Scope:** RSpec Core, RSpec Expectations, RSpec Mocks, RSpec Rails, reusable Ruby gems/libraries, Rails engines, and common Rails testing integrations.

## 1. Purpose and boundaries

This document is the consolidated working reference for writing, reviewing, and maintaining high-quality RSpec tests in Ruby and Rails applications. It is intended for developers and AI coding agents working in an existing codebase.

Use the project's locked dependency versions and established conventions as the source of truth for exact APIs and configuration. The examples below illustrate current, widely used RSpec 3-style APIs; verify compatibility before adopting them. Do not copy historical RSpec 2 examples from older books into a modern project.

This document does not prescribe general Ruby/Rails application architecture. It covers testing decisions and test code only. Minitest guidance belongs in `MINITEST.md`.


### Integration with agentic-rails-pack

This handbook is the long-form learning and reference companion to the pack's executable testing guidance. For an agent performing work in `agentic-rails-pack`, the operational source of truth remains:

- [`rails-test-engineering/SKILL.md`](../../skills/rails-test-engineering/SKILL.md) for test-boundary selection, repository inspection, isolation, determinism, parallelism, CI, and review workflow.
- [`rails-test-engineering/references/rspec.md`](../../skills/rails-test-engineering/references/rspec.md) for pack-specific RSpec conventions and the RuboCop RSpec policy.
- [`request-system-job-mail-tests.md`](../../skills/rails-test-engineering/references/request-system-job-mail-tests.md) for request, system, Active Job, mailer, and external side-effect testing.
- [`determinism-and-flakiness.md`](../../skills/rails-test-engineering/references/determinism-and-flakiness.md) and [`parallelism-performance-ci.md`](../../skills/rails-test-engineering/references/parallelism-performance-ci.md) for those specialized concerns.
- [`patterns/testing/`](../../patterns/testing/) for focused, agent-loadable patterns.

The pack’s checked-in `Gemfile.lock` resolves the `rspec` meta-gem **3.13.2**, `rspec-core` **3.13.7**, `rspec-expectations` **3.13.6**, `rspec-mocks` **3.13.9**, `rspec-support` **3.13.8**, and `rubocop-rspec` **3.10.2**. These are distinct gem versions; do not describe the meta-gem version as the Core version. Check the consuming repository’s own lockfile before relying on version-sensitive behavior. The pack’s `.rubocop.yml` and `spec/test_engineering_system_spec.rb` enforce selected conventions; this handbook does not replace those executable checks.

## 2. Normative language

- **MUST**: required for a reliable and maintainable test suite unless a documented exception exists.
- **SHOULD**: recommended default; deviations need a reason.
- **MAY**: optional technique useful in specific situations.
- **AVOID**: a known source of brittleness, ambiguity, or unnecessary complexity.

## 3. Core testing principles

### 3.1 Specify observable behavior

A test MUST describe behavior visible through a public interface: return values, persisted state, emitted events, HTTP responses, or documented interactions with collaborators. Prefer tests that remain valid when the implementation is refactored without changing behavior.

```ruby
RSpec.describe PriceCalculator do
  describe "#total" do
    it "includes the applicable tax" do
      calculator = described_class.new(subtotal: 100, tax_rate: 0.1)

      expect(calculator.total).to eq(110)
    end
  end
end
```

Avoid asserting private helper calls or incidental implementation details unless the interaction itself is part of the contract.

### 3.2 One coherent behavior per example

Each example SHOULD establish one scenario and verify its meaningful outcomes. Multiple expectations are acceptable when they jointly describe that one behavior; split unrelated scenarios into separate examples.

### 3.3 Tests must be independent and repeatable

Examples MUST NOT depend on execution order, shared mutable state, a developer's local data, external network availability, or wall-clock timing. Each example should establish its own preconditions and clean up resources it owns.

### 3.4 Make failures diagnostic

Use precise example descriptions and expectations that identify the failed behavior. Prefer explicit expected values over opaque predicates. Keep setup proportionate to the behavior under test.

### 3.5 Test boundaries, not every line

Test public behavior and meaningful edge cases. Do not create tests solely to increase line coverage or to verify framework behavior already guaranteed by Rails/Ruby/RSpec.

## 4. RSpec structure and organization

### 4.1 Example groups and examples

- Use `RSpec.describe` to name the subject under test.
- Use `describe` for a method, endpoint, event, or behavior boundary.
- Use `context` for meaningful preconditions or state variations.
- Use `it` descriptions that read as behavior statements.
- Use `described_class` when it improves clarity and the group has an unambiguous subject.

```ruby
RSpec.describe Account do
  describe "#withdraw" do
    context "when the balance is sufficient" do
      it "reduces the balance by the requested amount" do
        account = described_class.new(balance: 100)

        expect { account.withdraw(30) }
          .to change(account, :balance).from(100).to(70)
      end
    end

    context "when the balance is insufficient" do
      it "rejects the withdrawal" do
        account = described_class.new(balance: 20)

        expect { account.withdraw(30) }
          .to raise_error(Account::InsufficientFunds)
      end
    end
  end
end
```

### 4.2 `let`, `let!`, and `subject`

- Use `let` for lazily evaluated setup that is reused or clarifies the scenario.
- Use `let!` only when eager creation is necessary for the behavior (for example, a callback or query that must run before the example).
- Use `subject` for the primary object or operation when it makes the example easier to read.
- Prefer named `let` declarations over deeply nested or opaque setup.
- Avoid using `let` as a substitute for readable local variables in a single short example.
- Avoid hidden side effects in `let` blocks.

### 4.3 Hooks

- Use `before(:example)` / `before` for per-example setup.
- Use `after(:example)` / `after` for cleanup owned by the example group.
- Keep hooks small and local. Setup that is important to understanding the scenario should remain visible in the example or a clearly named helper.
- Avoid `before(:context)` for mutable records, mocks, stubs, or objects that must be isolated per example. Context-scoped state is shared and can leak between examples.
- Avoid complex hook chains whose execution order is difficult to infer.
- Use `around(:example)` when a resource must be established before the example and reliably released afterward. Keep cleanup in an `ensure` path; use ordinary `before`/`after` hooks when they are clearer.
- Scope hooks with metadata when only a defined class of examples needs the behavior. Avoid global hooks that silently affect unrelated examples.

```ruby
RSpec.configure do |config|
  config.around(:example, :external_resource) do |example|
    resource = TestResource.open
    example.run
  ensure
    resource&.close
  end
end
```

The `TestResource` calls are illustrative; use the actual resource API and cleanup contract. If `close` can fail while the example is already failing, preserve and report both failures rather than allowing the cleanup exception to mask the original; see the cleanup-error guidance in §42.9.

### 4.4 Shared examples and shared contexts

Use shared examples when multiple implementations must satisfy the same externally observable contract. Pass explicit parameters so the contract remains understandable. Use shared contexts for genuinely reusable setup, not merely to hide long or unclear setup.

Do not create shared examples for one-off behavior or force unrelated specs into a generic abstraction. A shared example should improve consistency without obscuring which behavior is being tested.

### 4.5 File and directory conventions

Follow the repository's existing RSpec layout. In a typical Rails project, specs are grouped by behavior boundary under `spec/models`, `spec/requests`, `spec/jobs`, `spec/mailers`, `spec/system`, and related directories. Keep support helpers in `spec/support` and load them explicitly or through the project's established configuration.

Do not introduce a new folder convention or global support-file loader without checking the existing suite and boot behavior.

### 4.6 Metadata-scoped hooks and helpers

RSpec metadata can classify example groups and examples with arbitrary key/value pairs. Use it to scope shared setup, cleanup, helper modules, or special execution behavior to the examples that need it. Keep metadata names meaningful and document project-specific tags such as `:db`, `:external_resource`, or `:slow`. Prefer explicit group metadata over inferring behavior from file paths or descriptions.

```ruby
RSpec.describe LegacyAdapter, :external_resource do
  # Examples inherit the group metadata.
end

RSpec.configure do |config|
  config.before(:example, :external_resource) do
    # Set up only for tagged examples.
  end
end
```

Avoid turning metadata into a hidden policy language. A tag should have one documented meaning, one deliberate owner, and a clear command/configuration path.

### 4.7 Nested groups: organize behavior without hiding setup

Nested example groups inherit parent-group hooks and helper behavior. For the normal example lifecycle, parent `before` hooks run before child-group `before` hooks; `after` hooks unwind in the opposite direction. Use this hierarchy to organize meaningful behavior contexts, not to construct a scenario through a long chain of ancestor hooks. Keep the state and preconditions required by an example close enough to it that a reader can understand a failure without tracing a deep group tree.

Prefer shallow nesting and local setup over deeply nested groups, progressive shared mutation, or clever inheritance used only to reduce line count.

## 5. Expectations and matchers

### 5.1 Prefer semantic matchers

Use the most specific matcher that communicates the contract:

```ruby
expect(user).to be_valid
expect(response).to have_http_status(:created)
expect(order.items).to contain_exactly(item_a, item_b)
expect(payload).to include("status" => "accepted")
```

Prefer `eq` for value equality, `eql` for type-sensitive equality, and `equal` for object identity. Use predicate matchers when the predicate is part of the public behavior.

### 5.2 State changes

Use block expectations for behavior that changes state:

```ruby
expect { service.call }
  .to change { account.reload.balance }.by(-25)

expect { described_class.create!(attributes) }
  .to change(Order, :count).by(1)
```

Reload Active Record objects when the expected value is persisted and the in-memory instance may be stale.

### 5.3 Exceptions

Assert the narrowest meaningful exception class and, when relevant, its message or structured details:

```ruby
expect { parser.call("invalid") }
  .to raise_error(ParseError, /unsupported format/)
```

Avoid broad `raise_error` expectations with no class where they could pass because of an unrelated error. Do not rescue exceptions inside the test merely to make an expectation pass.

### 5.4 Negative expectations

Use negative expectations to express a real contract, not as a substitute for a positive scenario. Make sure the test would fail if the forbidden behavior occurred.

### 5.5 Avoid weak assertions

Avoid expectations that only check truthiness when an exact value or meaningful predicate is available. Avoid asserting only that an object exists when its relevant attributes or effects are what matter.

### 5.6 Numeric tolerance and matcher composition

Use tolerance-aware matchers when the contract permits a numeric range rather than exact floating-point equality. Choose the tolerance from the domain requirement; do not add an arbitrary epsilon merely to make a test pass.

```ruby
expect(calculated_rate).to be_within(0.0001).of(expected_rate)
expect(score).to be_between(0, 100).inclusive
```

Matchers can also be composed or nested to express only the relevant parts of a structured result. Use composition when it improves the contract's readability and failure output; avoid replacing simple, precise expectations with elaborate matcher expressions.

```ruby
expect(payload).to include(
  "status" => "accepted",
  "amount" => a_value_within(0.01).of(12.50)
)
```

### 5.7 Custom matchers

Create a custom matcher only for a recurring domain concept or a repeated expectation whose intent and diagnostics are materially clearer than the built-in matchers. Prefer composing existing matchers or a small helper when that is sufficient. A custom matcher SHOULD provide a meaningful description and failure message; test the matcher itself when its logic is non-trivial or shared. Keep it local to the specs that need it unless it is an established project-wide vocabulary.

```ruby
RSpec::Matchers.define :be_accepted_by do |policy|
  match do |actual|
    policy.accepts?(actual)
  end

  failure_message do |actual|
    "expected #{actual.inspect} to be accepted by #{policy}"
  end
end
```

Do not hide a large business rule inside a matcher or use custom matchers merely to shorten examples.

## 6. Test doubles and collaboration testing

### 6.1 Choose the real object when practical

Prefer a real collaborator for small, deterministic, in-process behavior. Use a test double when the collaborator is expensive, nondeterministic, external, or when a specific boundary contract needs isolation.

### 6.2 Verifying doubles

Prefer verifying doubles such as `instance_double`, `class_double`, and `object_double` where supported. They validate that stubbed or expected methods exist and help catch interface drift.

```ruby
RSpec.describe ReceiptSender do
  it "sends the rendered receipt" do
    mailer = instance_double(ReceiptMailer)
    sender = described_class.new(mailer: mailer)

    expect(mailer).to receive(:deliver).with("receipt-123").and_return(true)

    sender.call("receipt-123")
  end
end
```

Keep the double aligned with the real collaborator's public interface. Do not use a verifying double as a way to freeze an unstable internal interface.

### 6.3 Stubs, mocks, and spies

- A **stub** controls a collaborator's response.
- A **mock expectation** verifies an interaction that is part of the behavior contract.
- A **spy** records interactions and is asserted after the exercise.

Prefer state/result assertions when they adequately prove behavior. Use message expectations when the interaction itself matters (for example, a required external notification or command dispatch).

### 6.4 Mocking rules

- Keep the number of doubles small.
- Stub at system boundaries, not every internal call.
- Avoid mocking the object under test.
- Avoid `allow_any_instance_of` and `expect_any_instance_of`; they couple tests to broad runtime behavior and can hide object ownership problems.
- Avoid asserting exact call counts unless count is contractually significant.
- Do not stub a method that the example is intended to test.
- Do not use mocks in `before(:context)`.

### 6.5 Contract testing

When several objects implement the same role, test each against the same public contract. Define the role by the messages consumers send, not by a concrete class name. Verify required methods, input/output semantics, and failure behavior. Use a shared example for a real role contract, and keep adapter-specific behavior in the adapter's own specs.

Apply the contract to test fakes and doubles as well as production collaborators. A verifying double can check that a method exists and that its arguments are compatible with the loaded interface; it does not prove that a fake or adapter implements the role's semantics correctly. Where a fake or test-only subclass is reused, run the same role contract against it so it cannot silently drift.

Test behavior at the boundary that owns it:

- Test an object's incoming public messages for the state or result that the object promises.
- For an outgoing command whose side effect is part of the sender's contract, assert that it is sent with the required arguments; assert count or order only when those are part of the contract.
- Do not add a message expectation for an ordinary outgoing query merely to prove that it was called. Test the query's result behavior at the receiver and test the sender's observable decision based on the returned result. Test an external adapter's request shape separately when that request is itself the adapter's public contract.
- Avoid duplicate state assertions at both sender and receiver when the receiver owns the returned-value contract and the sender's behavior can be proved through its own observable outcome.

For inheritance, share tests for the common public interface and superclass-defined subclass obligations. Test a concrete subclass separately only for the behavior it specializes. Do not make subclass tests depend on inherited implementation details. When an abstract superclass needs a testable concrete instance, a small test-only subclass may provide the abstract methods; keep that test subclass subject to the same subclass-role contract.

### 6.6 Double usage modes and construction types

A test double has separate **usage-mode** (how the example uses it) and **construction-type** (how it is created and verified) dimensions.

| Usage mode | Behavior | Appropriate use |
|---|---|---|
| Stub | Returns a predetermined response | Isolating a query/result dependency |
| Mock | Verifies that an expected message is received | A command or side effect that is part of the contract |
| Spy | Records messages for assertions after the action | When Arrange–Act–Assert order is clearer than setting expectations before the action |
| Null object | Accepts otherwise-unconfigured messages and returns itself | Rarely, when permissive behavior is intentional and harmless |

| Construction type | Meaning |
|---|---|
| Pure double | Framework-created object whose behavior is configured by the spec |
| Partial double | Existing object/class whose method is temporarily stubbed or expected |
| Verifying double | Framework-created double checked against a real object's public API when that constant/object is available |
| Constant replacement | A separate `stub_const` operation; it replaces a constant and is not itself a kind of double |

Prefer verifying doubles when the real collaborator can be loaded and verified. Use ordinary doubles when an interface is intentionally not loadable or the test is defining a new seam, but keep their expected messages explicit. A verifying double checks method availability and compatible arguments, not semantic correctness. Null objects can hide unexpected messages, so use them only when permissive no-op behavior is genuinely intended. Partial doubles mutate real objects during the example; avoid them for global or shared objects and keep their scope short. Prefer dependency injection over replacing constants or patching third-party classes.

### 6.7 Configure responses and interaction constraints

Use the response API that expresses the dependency boundary being simulated. RSpec Mocks supports predetermined return values, raised exceptions, yielded values, thrown symbols, and a block for custom responses. Use `with(...)` to constrain arguments when the arguments are part of the collaborator contract.

```ruby
require "timeout"

# Define the fallback first; the later argument-specific stub takes precedence.
allow(gateway).to receive(:fetch).and_raise(Timeout::Error)
allow(gateway).to receive(:fetch).with("item-42").and_return(item)
allow(iterator).to receive(:each).and_yield(first).and_yield(second)

expect(publisher).to receive(:publish).with(event).once
```

When a method needs a fallback plus argument-specific responses, declare the default stub first and the constrained `with(...)` stub afterward. RSpec checks the most recently added matching stub first, so this order lets the specific response override the fallback. Use call-count constraints (`once`, `twice`, `exactly`, `at_least`, or `at_most`) and `.ordered` only when count or order is a real contract. Do not assert incidental internal choreography. For a partial double, an expectation or stub replaces the method's normal response unless it is configured to call the original implementation. Use `and_call_original` only when retaining that real behavior is intentional; use `and_wrap_original` only when wrapping a real implementation is the clearest boundary. Both are partial-double features.

### 6.8 Verifying-double constant names

A verifying double can check a method's existence and supported arguments only when RSpec can resolve the real class/module. Use the fully qualified constant name for namespaced collaborators, and ensure that the collaborator is loaded in the verification run. A string that names the wrong or unavailable constant can leave the double without the intended interface verification.

Where the application can load the relevant classes, consider enabling `verify_doubled_constant_names` in a dedicated CI configuration or strict verification run. This catches misspelled/unresolved constant names; it does not replace the actual verification of methods and arguments. Keep the check aligned with the project's autoloading and dynamic-constant conventions.

```ruby
RSpec.configure do |config|
  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
    # Enable only when the full application suite has loaded production constants.
    mocks.verify_doubled_constant_names = true
  end
end
```

Do not enable strict constant-name checks blindly when the suite intentionally creates verifying doubles for classes that do not exist yet or are deliberately not loaded. Instead, make the strict mode an explicit, reproducible CI check.

## 7. Rails and RSpec Rails

### 7.1 Model specs

Model specs SHOULD focus on application-specific behavior: custom validations, domain methods, scopes, callbacks with meaningful effects, state transitions, and persistence invariants.

Avoid testing Rails macros mechanically (for example, asserting that a standard association declaration exists) unless the project has custom behavior that needs verification. Prefer behavior-level assertions for validations and associations.

### 7.2 Request specs

Prefer request specs for HTTP behavior. Exercise the route and application stack and assert status, response body/headers, authentication/authorization, and persisted side effects where relevant.

```ruby
RSpec.describe "POST /api/orders", type: :request do
  it "creates an order and returns its identifier" do
    post "/api/orders", params: { order: { sku: "ABC-1" } }, as: :json

    expect(response).to have_http_status(:created)
    expect(response.parsed_body).to include("id")
    expect(Order.exists?(sku: "ABC-1")).to be(true)
  end
end
```

Use the project's supported Rails/RSpec response parsing API. Do not assume `parsed_body` exists in every historical version.

### 7.3 Controller specs

For new Rails applications, request specs are generally the preferred way to test controller-facing HTTP behavior. Retain controller specs where the existing project uses them or where a specific isolated controller contract justifies them. Do not mechanically migrate an entire suite without evaluating compatibility and coverage.

### 7.4 Jobs and mailers

Test job enqueueing and execution behavior separately when both are meaningful. Assert queue/arguments for enqueue contracts and observable side effects for execution. For mailers, verify message attributes and delivery behavior at the appropriate boundary; avoid depending on incidental template implementation details.

### 7.5 System specs

Use system specs for critical user journeys that require browser behavior, JavaScript, or integration across multiple layers. Keep the number of end-to-end tests focused; cover detailed edge cases lower in the test pyramid. Prefer stable user-facing selectors and accessible labels over brittle CSS structure or generated IDs.

### 7.6 Database and transaction behavior

Use the test suite's configured transactional strategy. Test database constraints where they are part of the integrity contract, including cases that application validations cannot protect against (such as concurrent writes). Avoid relying on records created by another example.

## 8. Test data: FactoryBot and fixtures

Use the repository's chosen test-data mechanism consistently.

For FactoryBot:

- Prefer minimal valid factories.
- Use traits for meaningful variations.
- Override only attributes relevant to the scenario.
- Avoid factories that create large object graphs by default.
- Avoid callbacks and implicit side effects that make test setup difficult to understand.
- Use `build` when persistence is unnecessary and `create` when database behavior is under test.

For fixtures:

- Keep fixture data small, named, and stable.
- Avoid hidden coupling through fixture IDs or load order.
- Make relationships explicit.
- Follow the project's transaction and fixture lifecycle.

Do not mix factories and fixtures casually. Document the reason when both are retained.

## 9. Determinism and reliability

- Freeze or travel time using the project's supported time helpers when time affects behavior.
- Stub randomness or inject a deterministic source when random outcomes matter.
- Stub external HTTP/API boundaries; use dedicated integration/contract tests for real external services.
- Ensure temporary files, environment changes, global state, and background jobs are cleaned up.
- Run the suite with randomized order when supported and investigate order-dependent failures.
- Do not retry flaky tests as a substitute for fixing the race or isolation defect.
- Keep tests safe for parallel execution; avoid shared external resources and hard-coded global identifiers.

## 10. TDD workflow

Use Red-Green-Refactor:

1. **Red:** Write the smallest example that describes the next behavior and confirm it fails for the intended reason.
2. **Green:** Implement the minimum production change to satisfy the example and run the focused spec.
3. **Refactor:** Improve production and test code while preserving behavior; rerun focused and relevant broader specs.

Do not write a large speculative test suite before understanding the behavior. Add regression coverage for confirmed defects. A test that passes before the change is not proof that it detects the defect.

## 11. Common anti-patterns

| Anti-pattern | Why it is harmful | Preferred approach |
|---|---|---|
| Testing private methods directly | Couples test to implementation | Test public behavior |
| Excessive stubbing | Tests a mock configuration rather than behavior | Use real collaborators where practical |
| `before(:context)` with mutable state | Leaks state across examples | Per-example setup |
| Broad exception expectation | Can pass for the wrong error | Assert exact exception class |
| One example with unrelated scenarios | Failure diagnosis is poor | Separate examples by behavior |
| Large factories by default | Slow, hidden setup | Minimal factories and traits |
| Sleep-based synchronization | Slow and flaky | Wait for observable condition |
| CSS/DOM implementation selectors | Brittle system specs | User-facing accessible selectors |
| Any-instance mocking | Broad and hard to reason about | Inject and double explicit collaborator |
| Coverage-only tests | Inflates metrics without confidence | Test meaningful behavior and boundaries |

## 12. Review checklist

Before approving an RSpec change, verify:

- [ ] Example names describe behavior and context.
- [ ] Tests exercise public behavior at the correct boundary.
- [ ] Setup is minimal and visible.
- [ ] Each example is independent and deterministic.
- [ ] Expectations are precise and meaningful.
- [ ] Doubles are justified and verifying doubles are preferred.
- [ ] No accidental stubbing of the behavior under test.
- [ ] Rails tests assert HTTP/persistence/user-visible outcomes as appropriate.
- [ ] Factories/fixtures do not create unnecessary data.
- [ ] Time, randomness, external services, and global state are controlled.
- [ ] Focused tests and relevant suite checks were actually run.

## 13. Common commands

Use `bundle exec` to run the versions resolved by the application bundle.

```bash
bundle exec rspec
bundle exec rspec spec/models/user_spec.rb
bundle exec rspec spec/requests
bundle exec rspec --format documentation
bundle exec rspec --seed 12345
```

Check `bundle exec rspec --help` and repository scripts for supported flags. Do not assume all RSpec versions expose identical options.

### 13.1 Select examples with metadata and tags

RSpec metadata is a hash attached to example groups and examples. Use project-specific tags to select meaningful subsets such as slow, external-service, database, or compatibility specs.

```ruby
RSpec.describe ExternalGateway, :external_service do
  it "handles a successful response" do
    # ...
  end
end
```

```bash
bundle exec rspec spec/gateways/external_gateway_spec.rb:42
bundle exec rspec --example "handles a successful response"
bundle exec rspec --tag external_service
bundle exec rspec --tag ~slow
```

For temporary focus, configure `config.filter_run_when_matching :focus` and tag the specific group/example with `:focus` (or use `fdescribe`, `fcontext`, or `fit` temporarily). Unlike an unconditional filter, `filter_run_when_matching` is ignored when no matching examples exist. Never leave a focused example committed: it can silently exclude the rest of the suite. Add a CI check or review rule that rejects focused specs.

### 13.2 Rerun failures and mark unfinished examples honestly

`--only-failures` and `--next-failure` use the example-status persistence file. Configure it in a generated, ignored location and run the suite normally once so RSpec can record example statuses. `--only-failures` reruns all previously failing examples; `--next-failure` runs the next recorded failure and stops at that failure.

```ruby
RSpec.configure do |config|
  # Keep this generated status file under an ignored tmp/ path.
  config.example_status_persistence_file_path = "tmp/rspec-example-status.txt"
end
```

```bash
bundle exec rspec
bundle exec rspec --only-failures
bundle exec rspec --next-failure
```

Use `pending("reason")` when an example is intentionally unfinished but should still execute and report whether its expectation fails. If a pending example unexpectedly passes, RSpec reports it as fixed and fails the run so the pending marker can be removed. Use `skip("reason")` only when the example must not execute; keep the reason explicit and avoid indefinite skipped coverage. Empty examples are also reported as pending, but a reasoned pending example is more informative.

### 13.3 Choose built-in formatters before writing one

Use RSpec's built-in `progress` formatter for compact suite feedback, `documentation` when readable example names help diagnose or review behavior, and `json` or `html` when a report artifact is useful. Multiple formatters can be used in one run, with output directed to a file when supported by the installed RSpec version.

```bash
bundle exec rspec --format documentation
bundle exec rspec --format documentation --format json --out tmp/rspec.json
```

Write a custom formatter only when the built-in formatters cannot meet a real reporting or tooling integration requirement. Custom formatters are runner extensions, not a way to change test behavior. Use the public RSpec 3 formatter registration and notification API, keep the formatter independently tested, and do not copy the RSpec 1 formatter callback protocol from older material.

## 14. Suggested baseline configuration

Adapt to the existing project rather than replacing configuration wholesale:

```ruby
RSpec.configure do |config|
  # Optional: temporary metadata-driven focus for local development.
  # CI/review should reject committed :focus / fit / fdescribe markers.
  config.filter_run_when_matching :focus

  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
  end

  config.mock_with :rspec do |mocks|
    mocks.syntax = :expect
    mocks.verify_partial_doubles = true
  end
end
```

Use `verify_partial_doubles` to catch stubs/expectations on methods that do not exist. Confirm compatibility with the project's RSpec version and any dynamic APIs.

## 15. Advanced service and collaboration testing

### 15.1 Test a service through its observable contract

A service spec SHOULD verify the business outcome and the externally meaningful collaboration contract. Do not turn every internal method call into an expectation.

```ruby
RSpec.describe CapturePayment do
  let(:gateway) { instance_double(PaymentGateway) }
  let(:payment) { build(:payment, reference: "pay-123") }

  it "captures the payment through the gateway and returns the gateway result" do
    allow(gateway).to receive(:capture)
      .with(reference: "pay-123")
      .and_return("gateway-capture-456")

    result = described_class.new(gateway: gateway).call(payment)

    expect(result).to eq("gateway-capture-456")
    expect(gateway).to have_received(:capture).with(reference: "pay-123")
  end
end
```

This is an illustrative interface: adapt constructor arguments, method signatures, and return values to the actual application. The verifying double MUST match a real collaborator method. Prefer a real deterministic collaborator when that makes the test clearer and inexpensive.

### 15.2 Test meaningful collaboration, not implementation choreography

Use a message expectation when the interaction is itself required behavior, such as publishing a required event or invoking a payment boundary. Prefer checking persisted state, returned values, emitted events, or HTTP/job contracts when those establish the behavior more directly.

AVOID asserting private helper call order, incidental logging calls, or the exact number of internal queries unless performance or count is an explicit contract. A test that asserts a mock received a call but never verifies the user-visible result can be incomplete.

### 15.3 Contract examples for interchangeable collaborators

When multiple adapters implement the same role (for example, a local gateway and a remote gateway), create shared examples around the role's public contract:

- accepted input and output shape;
- success semantics;
- expected domain errors;
- timeout or unavailable behavior;
- idempotency or duplicate-request semantics, where required.

Keep adapter-specific behavior in adapter specs. Do not force unrelated implementations into a shared example merely to reduce line count.

## 16. Background jobs, retries, and mail delivery

### 16.1 Separate enqueueing from execution

Test the caller's enqueue contract separately from the job's behavior. RSpec Rails provides Active Job matchers when Active Job and the test queue adapter are configured:

```ruby
RSpec.describe ReconcileInvoiceJob, type: :job do
  it "enqueues the invoice identifier" do
    expect {
      described_class.perform_later(42)
    }.to have_enqueued_job(described_class).with(42)
  end
end
```

The identifier is illustrative. Prefer serializable job arguments, typically record IDs or supported GlobalID values, and assert the queue/schedule only when those are part of the contract.

For behavior that must pass through Active Job's enqueue/serialization path, perform the queued job using the Rails/RSpec Rails test helpers configured by the project:

```ruby
RSpec.describe ReconcileInvoiceJob, type: :job do
  include ActiveJob::TestHelper

  it "reconciles the invoice when the enqueued job is performed" do
    invoice = create(:invoice, status: "pending")

    perform_enqueued_jobs do
      described_class.perform_later(invoice.id)
    end

    expect(invoice.reload.status).to eq("reconciled")
  end
end
```

Do not use a direct `perform_now` call as the only evidence for enqueue serialization, queue selection, retry handling, or job arguments. Direct execution is useful for focused `perform` behavior, but intentionally bypasses parts of the queue lifecycle.

### 16.2 Cover job behavior at two levels

A job spec SHOULD cover its own execution contract: valid arguments, expected side effects, duplicate delivery behavior, and permanent failure behavior. A caller/request/service spec SHOULD cover whether the correct job is enqueued. Avoid testing the entire job implementation repeatedly through every caller.

### 16.3 Test retry and discard policies deterministically

For jobs declaring `retry_on` or `discard_on`, cover the meaningful policy:

- retryable exception is rescheduled or retried according to the configured attempts;
- permanent exception is not retried when the policy says to discard/fail;
- terminal failure follows the documented error/reporting path;
- retries do not duplicate completed side effects.

Use the test adapter and supported Active Job test helpers to inspect enqueued/performed jobs and arguments. Do not sleep for retry delays. Where backoff timing is important, inject or isolate the scheduling policy, or assert scheduled metadata using the exact helper supported by the locked Rails version. Be aware that retry handlers, adapter behavior, jitter, and execution counts vary by Rails version.

Rails' current Active Job API defines `retry_on` with configurable wait, attempts, queue, priority, and jitter; attempts include the original execution. Confirm the exact API in the project's Rails version before writing a policy spec.

### 16.4 Mailer and notification boundaries

Test rendered mail attributes/content in mailer specs and delivery/enqueue behavior at the caller boundary. Assert recipient, subject, relevant body content, attachments, and delivery/enqueue count as required by the product contract. Avoid coupling tests to irrelevant whitespace or template implementation details.

## 17. External integrations and HTTP boundaries

### 17.1 Unit-test the adapter boundary

For an HTTP client adapter, cover success and representative failure classes: timeout/connection failure, rate limiting, transient server error, permanent client error, invalid response body, and unexpected status. Assert the adapter's normalized result or domain error—not the HTTP library's internal call sequence.

When the project uses WebMock, a focused example can look like this:

```ruby
require "webmock/rspec"

RSpec.describe TaxServiceClient do
  it "returns the normalized tax result" do
    stub_request(:post, "https://tax.example.test/v1/quotes")
      .with(headers: { "Content-Type" => "application/json" })
      .to_return(
        status: 200,
        body: '{"amount": 12.5, "currency": "USD"}',
        headers: { "Content-Type" => "application/json" }
      )

    result = described_class.new.quote(order_reference: "ord-123")

    expect(result.amount).to eq(12.5)
    expect(result.currency).to eq("USD")
  end
end
```

The host, payload, and return type are placeholders. Match the actual request contract and avoid asserting volatile headers such as generated trace IDs unless they are relevant.

### 17.2 Prevent accidental network access

The fast test suite MUST NOT silently depend on third-party availability. When using WebMock or an equivalent library, disable unregistered outbound requests while allowing only the local endpoints genuinely required by the suite (for example, a system-test browser driver). Keep real-provider checks in a deliberately isolated integration/contract suite with controlled credentials, rate limits, and cleanup.

### 17.3 Distinguish stubs from contract tests

A WebMock stub proves how the application behaves against the response the test configured; it does not prove that a real provider still honors the same schema. For critical integrations, add a separately managed contract test, provider sandbox test, or recorded-schema validation process. Do not make ordinary unit specs call production services.

## 18. Database transactions, constraints, and concurrency

### 18.1 Test database invariants at the database boundary

Application validations provide helpful errors but do not replace database constraints under concurrent writes. When uniqueness or referential integrity is a correctness requirement, verify the relevant database index/constraint as well as any user-facing validation behavior.

For a unique index, a database-level test can use a write path that does not stop at a model uniqueness validation. Example (requires a unique index on `external_reference` and a Rails/database version supporting this API):

```ruby
RSpec.describe WebhookEvent do
  it "enforces unique external references in the database" do
    existing = create(:webhook_event, external_reference: "evt-123")
    duplicate_attributes = existing.attributes.except("id")

    expect {
      described_class.insert_all!([duplicate_attributes])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
```

Database adapters can expose different low-level exception details. Keep the assertion at the narrowest portable layer supported by the project's adapter, and verify the unique index exists in the test schema.

### 18.2 Design race tests around synchronization, not delays

A concurrency spec MUST create actual contention at the boundary being tested and use synchronization primitives (such as `Queue`, barriers, or latches) to coordinate workers. Do not use `sleep` to try to make a race happen. Capture and surface exceptions from worker threads, and ensure each worker checks out its own database connection when required.

Before writing a database concurrency test, verify:

- the test database adapter supports the behavior being asserted;
- the connection pool can serve all worker threads;
- each worker has a separate connection where required;
- the test is not blocked by an outer test transaction;
- data is cleaned up even when the test fails.

### 18.3 Disable transactional examples only for tests that require it

RSpec Rails normally wraps each example in a database transaction. A parallel-transaction/race test may need transactional examples disabled for that group or test process, plus explicit cleanup. Do not disable transactional tests globally to fix one test. Follow the strategy supported by the installed RSpec Rails and Rails versions; the RSpec Rails setting has historically been named `use_transactional_fixtures`.

Use database-specific concurrency tests sparingly and keep them in a clearly identified suite. Most business rules can be tested deterministically without launching multiple database transactions.

## 19. Idempotency, retries, and failure recovery

### 19.1 Test duplicate delivery explicitly

When a request, webhook, event, or job may be delivered more than once, test the documented idempotency contract. Invoke the same operation twice using the same stable idempotency key/event identifier and assert that the durable business effect occurs once.

```ruby
RSpec.describe ProcessWebhook do
  it "does not create a second payment for a duplicate event" do
    event = create(:webhook_event, external_id: "evt-123")

    2.times { described_class.new.call(event) }

    expect(Payment.where(provider_event_id: "evt-123").count).to eq(1)
  end
end
```

The example assumes the application records provider event IDs and enforces the intended idempotency rule. Adapt it to the real persistence and side-effect boundary. A mock expectation alone is insufficient when the requirement is durable exactly-once business effect; design for at-least-once delivery and verify deduplication.

### 19.2 Cover failure recovery without sleeping

Verify the state and side effects after each relevant failure class. For retryable failures, prove that work is eligible for a retry and that a later success completes the operation. For terminal failures, prove the system records/reports the failure and does not leave partially committed state. Assert scheduled job metadata when timing is part of the contract; do not wait in real time.

### 19.3 Keep transaction and external side effects separate

A database transaction cannot generally roll back an already-sent HTTP request, email, or message. Test the intended boundary explicitly. For systems using an outbox or after-commit dispatch, test both the durable event/record creation and the dispatch/enqueue behavior. Avoid assuming an `after_commit` callback fires while an outer test transaction is still open; configure the integration test to exercise a real commit when that behavior is the subject.

### 19.4 Failure matrix

For critical workflow specs, consider a small table of behavior scenarios:

| Scenario | Expected assertion |
|---|---|
| First attempt succeeds | One durable business effect |
| Transient provider failure | Retry/reschedule according to policy |
| Permanent provider rejection | No retry; visible failure outcome |
| Duplicate event/job | No duplicate durable effect |
| Process fails before commit | No partial database state |
| Commit succeeds but dispatch is delayed | Outbox/event remains available for dispatch |
| Repeated recovery attempt | Eventually consistent state without duplicate side effects |

Do not implement every row mechanically. Select cases justified by the workflow's actual failure modes and business risk.

## 20. Reviewing test quality

A review MUST assess whether the tests would detect a meaningful regression, not merely whether the examples pass. Review the behavior contract first, then inspect the test's setup, assertions, isolation, and execution evidence.

### 20.1 Risk-based review rubric

| Dimension | Accept | Revise | Block |
|---|---|---|---|
| Behavior | Asserts a user-visible or documented contract | Outcome is implied but not explicit | Tests only private implementation or unrelated framework behavior |
| Scenario | Names one coherent scenario and its preconditions | Several related outcomes are hard to distinguish | Scenarios are coupled or depend on order |
| Expectations | Precise values, state changes, or meaningful interactions | Some assertions are weak or redundant | Test can pass without proving the required behavior |
| Test doubles | Verifying doubles isolate meaningful boundaries | Double is more complex than the real collaborator | Unverified or over-broad doubles hide interface drift or required behavior |
| Isolation | Owns its data and restores changed state | Cleanup or shared state is unclear | Leaks data, global state, network calls, or nondeterministic timing |
| Failure diagnostics | Failure identifies the broken contract | Setup obscures the failure | Broad rescue, broad exception matcher, or swallowed worker error can hide defects |
| Regression evidence | Test fails for the targeted defect and passes after the fix | Only post-fix green run is shown | No credible connection between test and claimed regression |

A **Block** finding means the test must be corrected before approval when it affects correctness, security, data integrity, isolation, or the validity of the regression claim. A **Revise** finding should be resolved or explicitly justified. Do not invent a numeric score that lets a critical isolation defect be offset by several stylistic strengths.

### 20.2 Review procedure

1. Read the example description and identify the exact contract it claims to protect.
2. Inspect the arrange phase: identify created records, callbacks, stubs, environment changes, and external resources.
3. Inspect the act phase: confirm the example invokes the public operation under test.
4. Inspect the assert phase: verify that each expectation would fail if the contract were broken.
5. Check negative paths and boundary values where the behavior is risk-sensitive.
6. Check whether doubles match real collaborator interfaces and whether interactions are contractual.
7. Run the focused example, then the relevant containing suite; use randomized execution when appropriate.
8. For a regression test, establish that it fails against the buggy behavior before accepting the fix.

### 20.3 Review anti-patterns that require special scrutiny

- **Assertion after the fact:** an expectation checks a value that the test itself assigned, rather than an effect of the operation.
- **Mock-only proof:** the test proves that a mock received a message but never proves the required outcome.
- **Setup-only coverage:** a factory or fixture is created without asserting the behavior that makes it relevant.
- **Over-specified interaction:** exact internal call count/order is asserted although the public contract does not require it.
- **Broad exception success:** any exception is accepted, including unrelated failures from setup or dependencies.
- **False async confidence:** a job's `perform` method is tested, but enqueue arguments, serialization, retry behavior, or queue lifecycle is assumed covered.
- **Cleanup by hope:** a test mutates process-wide configuration, constants, environment, filesystem, or external state without guaranteed restoration.

## 21. Failure diagnosis and flaky-spec remediation

A flaky spec is a test whose result changes without a relevant code change or whose outcome depends on execution order, timing, shared resources, environment, or nondeterministic inputs. A rerun that passes is evidence of flakiness, not evidence that the defect is fixed.

### 21.1 Classify the failure before changing the test

| Failure class | Typical evidence | First diagnostic action |
|---|---|---|
| Product regression | Repeatable failure with a stable expectation | Inspect the production behavior and recent change |
| Incorrect test contract | Expected value or setup no longer matches the supported contract | Verify the intended behavior with the feature/API owner |
| Order dependency | Fails only after another example or with a specific seed | Replay the seed and bisect the order-dependent set |
| Time dependency | Boundary failures near midnight, DST, expiry, or timeout | Freeze/advance application time with supported helpers |
| Randomness dependency | Random IDs, sampling, generated data, or shuffle changes outcome | Inject a deterministic random source or record the seed |
| Shared-resource race | Failure under parallel execution or concurrent workers | Identify the shared DB row, file, port, cache key, or external resource |
| Environment mismatch | Local/CI difference in Ruby, DB, locale, timezone, browser, or services | Compare runtime and service configuration before changing assertions |
| External dependency | Failure follows provider/network behavior | Stub the boundary in the fast suite; isolate provider checks |

Do not weaken the expectation until the intended contract has been verified. Do not change production code merely to satisfy a test whose setup is invalid.

### 21.2 Reproduce order-dependent failures

Use the seed printed by RSpec's randomized run. Replay it before changing code:

```bash
bundle exec rspec --seed 12345
```

If the failure is order-dependent, ask RSpec to reduce the reproducing set:

```bash
bundle exec rspec --seed 12345 --bisect
```

Run a single example or file first to distinguish an intrinsic failure from a suite interaction. RSpec's `--bisect` is a diagnostic tool; the result should lead to removal of shared state, unsafe hooks, leaked stubs, or other order coupling—not a permanent seed pin that hides the defect.

### 21.3 Diagnose time, randomness, and async behavior

- Use Rails time helpers or an injected clock for time-dependent business rules; restore time after each example.
- Inject a seeded random generator when random selection is part of the operation's contract. Avoid asserting incidental random values unless deterministic seeding is the purpose of the test.
- Synchronize threads with queues/barriers/latches and join them; do not wait for arbitrary durations with `sleep`.
- For asynchronous behavior, assert enqueueing separately from execution and use the configured test adapter/helpers. Do not rely on real queues, scheduler delays, or provider callbacks in the fast suite.
- For browser/system specs, wait for the relevant DOM or application state through the browser framework's synchronization instead of fixed sleeps.

### 21.4 Reruns, retries, and quarantine

A CI rerun MAY be used to gather diagnostic evidence, but a pass on rerun MUST NOT erase the original failure. Do not add automatic test retries as the first remedy. Do not mark a flaky spec pending, skip it, or quarantine it indefinitely without an owner, issue, reason, and expiry/review condition. Critical correctness paths must not be silently excluded from required CI.

### 21.5 Failure report template

When escalating an intermittent spec failure, capture:

- exact command and seed;
- failing example ID/file/line and full exception/backtrace;
- whether the failure reproduces alone, in its file, in the full suite, or only in parallel;
- Ruby, Rails, RSpec, database adapter, browser/driver, OS, and relevant service versions;
- worker count and transaction mode;
- relevant external dependency or test-adapter configuration;
- attempted reproductions and whether each passed or failed.

## 22. Test-suite performance without weakening confidence

Measure before optimizing. Use the RSpec profile output to identify slow examples, then determine whether time is spent in Rails boot, database setup, factories/callbacks, network boundaries, browser startup, or the behavior under test.

```bash
bundle exec rspec --profile 10
```

Prefer, in order: remove redundant setup; use in-memory objects when persistence is not under test; trim factory graphs; avoid repeated application boot or external calls; keep browser/system specs focused; and parallelize only after tests are isolation-safe. Do not replace meaningful integration coverage with brittle mocks solely to improve runtime.

Track both total suite duration and the slowest examples. A faster suite is not an improvement if it becomes less representative or hides concurrency/transaction behavior. Review performance trends when the suite grows, and keep performance thresholds tied to observed CI capacity rather than arbitrary universal limits.

## 23. Coverage, mutation testing, property-based testing, and fuzzing

These techniques answer different questions. Use them together where they add confidence; do not treat one metric as a substitute for the others.

### 23.1 Understand the signals

| Technique | Question answered | What it does not prove |
|---|---|---|
| Line coverage | Did execution reach this line? | That the result was asserted or the behavior was correct |
| Branch coverage | Did execution exercise the relevant decision paths? | That every path had a meaningful assertion |
| Mutation testing | Did the tests detect selected, deliberate changes to production code? | That every possible defect or mutation was considered |
| Property-based testing | Does a stated invariant hold across generated inputs? | That the invariant itself fully captures the business requirement |
| Fuzz testing | Does the system remain safe and robust under malformed, unexpected, or adversarial inputs? | Complete correctness or security in every environment |

A high line-coverage percentage can coexist with weak tests. A line can execute while its output is ignored, or while the assertion is too broad to detect a defect. Use coverage to find unexecuted areas, then inspect assertions and behavior. Use branch coverage when conditional behavior matters. SimpleCov supports line coverage by default and can enable branch coverage; check the installed SimpleCov version before copying configuration.

```ruby
# spec/spec_helper.rb or the existing centralized coverage bootstrap
require 'simplecov'

SimpleCov.start do
  enable_coverage :branch
end
```

Place coverage initialization before application code is loaded. In Rails, preserve the project's existing SimpleCov bootstrap and test-suite merge configuration. Do not start SimpleCov independently in a way that discards coverage from another test process.

### 23.2 Mutation testing: evaluate whether tests detect defects

Mutation testing makes small, deliberate changes to production code (for example, `>=` to `>`, changing a boolean condition, removing a return, or altering an arithmetic operator) and checks whether the selected tests fail. A mutation that survives is a prompt to investigate: either the tests missed meaningful behavior, or the mutation is behaviorally equivalent/irrelevant for the supported contract.

For RSpec, Mutant currently documents the `mutant-rspec` integration and a CLI flow similar to:

```bash
# Add mutant-rspec as a development dependency, then:
bundle exec mutant run --use rspec --require ./lib/my_app 'MyApp::PriceCalculator#total'
```

The exact flags and integration setup can change. Use the Mutant documentation that matches the locked gem versions, start with a small subject or changed-code scope, and use the project's required usage/licensing setting. Run the normal focused RSpec examples first; mutation runs are not a replacement for the ordinary suite.

Review every surviving mutation. Ask whether it represents a missing boundary case, a missing negative case, an incorrect expectation, a weak test double, or code that is not part of the intended contract. Do not blindly write a test for an equivalent or irrelevant mutation. Do not set a universal mutation-score gate without measuring runtime, mutation quality, and the criticality of the code.

### 23.3 Property-based testing: assert invariants over generated values

Property-based testing generates many inputs from declared generators and checks a general rule. A good property states a real invariant rather than repeating the implementation. Shrinking is especially useful: a failing complex input is reduced to a smaller counterexample that is easier to understand and preserve as a regression example.

`prop_check` is one Ruby option. Its `forall` API accepts generators and runs the block against generated values; it supports shrinking and documents integration with RSpec and Minitest. Add it only when it provides value for the target application, and pin it through the application's bundle.

```ruby
# spec/lib/slugger_property_spec.rb
require 'prop_check'

RSpec.describe Slugger do
  it 'normalizes an already-normalized value idempotently' do
    generators = PropCheck::Generators

    PropCheck.forall(generators.printable_string) do |input|
      normalized = described_class.call(input)

      expect(described_class.call(normalized)).to eq(normalized)
    end
  end
end
```

Choose properties that reflect the domain. Useful examples include:

- Normalize/parse/serialize operations preserve documented meaning.
- Encoding followed by decoding round-trips supported values.
- Sorting or ranking results satisfy ordering and uniqueness invariants.
- A validation result is stable for equivalent normalized inputs.
- Applying an idempotent operation twice has the same observable result as applying it once.
- Pagination pages do not overlap and, when traversed, account for the expected result set.

Do not invent invariants such as “this method never raises” when invalid input is contractually supposed to raise. Define valid and invalid input domains explicitly. Keep generated examples independent: create and clean up database state around each generated case using the property library's per-case lifecycle hooks or a verified test helper. Avoid one transaction or fixture mutation leaking between generated cases.

When a property fails, preserve the minimized counterexample in the failure output and add a focused deterministic regression example if the defect is confirmed. Record the seed/configuration necessary to reproduce it, using the property library's documented controls for the pinned version; do not assume RSpec's `--seed` automatically controls a separate generator's random state.

### 23.4 Fuzz testing: stress parsers and untrusted-input boundaries

Fuzzing emphasizes malformed, unusual, or adversarial input rather than only values generated from a valid domain model. It is especially useful for parsers, importers, decoders, file upload handling, serialization, request parameter handling, and boundary validation.

Use a bounded and reproducible strategy:

1. Define the boundary and safety properties (no unhandled exception, no hang, no unbounded allocation, no data corruption, and a documented error response where applicable).
2. Generate inputs with explicit size and time limits. Include empty values, very long values, invalid encodings, unexpected types, nested structures, duplicate keys, boundary numeric values, and malformed payloads as relevant to the format.
3. Start with a fixed seed or fixed corpus in CI. Record any random seed and minimized failing input.
4. Add every confirmed failure to a regression corpus or focused example.
5. Run heavier fuzz/stress campaigns separately from the fast unit suite, with explicit resource limits and a documented cadence.

Do not use random fuzzing as an excuse for nondeterministic normal CI. A CI failure must be reproducible from the captured seed/input. Never place production secrets or real customer data in a fuzz corpus or test artifact.

### 23.5 Combining the techniques in a practical workflow

1. Write example-based RSpec cases for named business examples and boundary conditions.
2. Check line and relevant branch coverage to find unexecuted behavior.
3. Add property-based cases where a stable invariant applies across a broad input domain.
4. Run mutation testing on critical, changed, or historically defect-prone code to find weak assertions.
5. Add bounded fuzz tests around parsers and untrusted-input boundaries.
6. Turn every confirmed discovery into a deterministic regression test.

A mutation score or coverage percentage MUST NOT be the only approval criterion. Review the quality of the properties, the meaning of surviving mutations, the risk of uncovered branches, and the reproducibility of failures.

## 24. Security-focused testing

Security tests MUST verify security properties through the same public entry points an attacker or ordinary client can reach. Prefer request, integration, and system tests for authentication, authorization, tenant boundaries, uploads, CSRF, rate limits, and response leakage. Unit tests remain useful for policy objects and narrowly scoped validators, but they do not replace boundary tests.

Security behavior is application-specific. Before writing examples, identify the principal, resource, action, tenant/ownership relationship, intended response contract, and any side effect that must not occur. Do not assume every application returns the same status code: use the documented contract (commonly 401/403, or 404 when concealing resource existence is intentional).

### 24.1 Authentication and authorization matrix

For every sensitive endpoint/action, cover the relevant combinations:

| Principal state | Resource relationship | Expected test focus |
|---|---|---|
| Anonymous | Any protected resource | Authentication is required; no protected data or mutation is returned. |
| Authenticated | Own resource, allowed role | The permitted action succeeds. |
| Authenticated | Own resource, insufficient role | Access is denied; no state change occurs. |
| Authenticated | Another user's resource | Object-level authorization is enforced. |
| Authenticated | Another tenant's resource | Tenant isolation is enforced independently of guessed IDs. |
| Elevated role | In-scope resource | Only explicitly granted privileges succeed. |
| Revoked/disabled principal | Previously accessible resource | Access is denied after revocation or disablement. |

MUST test the full route/action surface for sensitive operations: show, index, create, update, destroy, nested routes, exports/downloads, background-job entry points, and alternate API versions where present. A passing `show` example does not prove that `update`, `destroy`, or an export endpoint is protected.

Use the application's real authentication helper or session/token flow. `sign_in` below is provided by Devise's test integration; replace it when the application uses another authentication system.

```ruby
# spec/requests/documents_authorization_spec.rb
RSpec.describe "Document authorization", type: :request do
  let(:tenant_a) { create(:tenant) }
  let(:tenant_b) { create(:tenant) }
  let(:user_a) { create(:user, tenant: tenant_a) }
  let(:document_b) { create(:document, tenant: tenant_b) }

  it "does not expose another tenant's document" do
    sign_in(user_a) # Devise helper; use the application's equivalent if different.

    get document_path(document_b)

    expect(response).to have_http_status(:not_found) # Use the application's documented policy.
    expect(response.body).not_to include(document_b.title)
  end

  it "does not mutate another tenant's document" do
    sign_in(user_a)
    original_title = document_b.title

    patch document_path(document_b), params: { document: { title: "Changed by another tenant" } }

    expect(document_b.reload.title).to eq(original_title)
  end
end
```

Do not rely on unguessable UUIDs as authorization. Tests SHOULD use ordinary valid IDs belonging to another user/tenant to prove the authorization check, and SHOULD also cover malformed or unknown identifiers separately. If the policy intentionally returns 404 for foreign resources, assert that contract without assuming it is universally required.

### 24.2 IDOR and multi-tenant isolation

Build a two-principal/two-tenant fixture: principal A and tenant A, principal B and tenant B, and resources owned by each. Exercise both read and write paths with A attempting to access B's resources. Include nested IDs where both parent and child identifiers are supplied; verify that the child is looked up through the authorized parent scope rather than independently by a client-controlled ID.

Where the architecture has multiple isolation layers, test the relevant boundaries independently: database query scoping, cache keys, object storage keys/download authorization, job arguments, search indexing, and exports. For caches and storage, assert that the tenant identifier participates in lookup/namespace decisions where that is the application's design. Do not create brittle tests for internal SQL strings when a public observable outcome can prove isolation.

A useful minimum regression set is:

- Tenant A's collection/list does not include tenant B records.
- Tenant A cannot read, update, delete, attach, detach, or export tenant B records.
- A nested child ID from tenant B cannot be operated on through a tenant A parent route.
- A queued job cannot be made to act on another tenant by tampering with a submitted identifier.
- Cache hits for one tenant cannot return another tenant's object.

OWASP recommends validating the caller's authorization for each tenant-owned resource and treating opaque IDs as defense in depth, not as an authorization mechanism. See the Multi-Tenant Security and Authorization references in §25.

### 24.3 Mass assignment and privilege escalation

Send sensitive attributes in the same request that updates otherwise permitted fields. Verify that the protected attributes remain unchanged or that the request is rejected according to the application's contract. Potentially sensitive fields include `role`, `admin`, `approved_at`, `account_id`, `tenant_id`, `owner_id`, billing state, and permission flags.

```ruby
# spec/requests/profile_update_security_spec.rb
RSpec.describe "Profile update security", type: :request do
  let(:user) { create(:user, admin: false, role: "member") }

  it "does not allow a user to grant themselves privileges" do
    sign_in(user)

    patch profile_path, params: {
      user: { display_name: "Updated", admin: true, role: "admin" }
    }

    user.reload
    expect(user.display_name).to eq("Updated")
    expect(user.admin?).to be(false)
    expect(user.role).to eq("member")
  end
end
```

The endpoint, factory attributes, and authentication helper are application-specific. Adapt the example rather than copying it literally. For Rails, the controller parameter allowlist is a security boundary; current Rails exposes `permit` and, in newer Rails versions, `expect`. Verify the API against the target Rails lockfile. Tests SHOULD assert the resulting persisted security state rather than merely asserting that a particular private parameter method was called. Include nested attributes, JSON APIs, and alternate update routes where relevant. Avoid tests that only inspect a controller's private `*_params` method when they can exercise the actual request.

### 24.4 Sensitive data in responses, errors, and logs

Define the application's sensitive-data contract first. Examples include password digests, reset/confirmation tokens, API credentials, access tokens, private profile fields, internal tenant identifiers, and payment-related data. Test the serialization/response boundary and any custom error response that could expose these values.

```ruby
# spec/requests/current_user_security_spec.rb
RSpec.describe "GET /api/me", type: :request do
  it "does not serialize authentication secrets" do
    user = create(:user)
    sign_in(user)

    get "/api/me"

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("password_digest")
    expect(response.body).not_to include("reset_password_token")
    expect(response.body).not_to include("remember_token")
  end
end
```

Use the application's actual secret fields and serializer contract; the names above are illustrative. Avoid brittle assertions against every response key when the API intentionally evolves. Also verify that exception pages, validation errors, audit messages, and application logs do not contain credentials, session identifiers, or sensitive personal data. Prefer testing the configured logging/redaction boundary with a unique sentinel value and an isolated log capture; do not emit real secrets into the test output. OWASP's Logging guidance lists authentication passwords, access tokens, session identifiers, and sensitive personal data as values that should generally be removed, masked, hashed, or encrypted rather than logged directly.

### 24.5 File-upload security

Upload tests MUST distinguish the claimed filename/extension, client-supplied content type, actual file content/signature, size, authorization, storage visibility, and post-processing behavior. A client-provided MIME type is not proof of the file's true type. Extension checks alone are not sufficient for high-risk formats.

Cover the application's declared policy, for example:

- Allowed type succeeds for an authorized user.
- Disallowed extension or content/signature mismatch is rejected.
- Oversized files are rejected at the documented boundary.
- Unauthorized users cannot upload or replace files.
- An unapproved/private upload is not publicly retrievable.
- A failed validation does not leave an attached record or orphaned storage object where cleanup is part of the contract.
- Filename normalization prevents unsafe path-like or unexpectedly long names from controlling the storage path.

```ruby
# spec/requests/document_upload_security_spec.rb
RSpec.describe "Document upload security", type: :request do
  let(:user) { create(:user) }

  it "rejects content that does not match the accepted file policy" do
    sign_in(user)
    upload = fixture_file_upload(
      "files/plain_text_disguised_as_image.jpg",
      "image/jpeg"
    )

    expect do
      post documents_path, params: { document: { file: upload } }
    end.not_to change(Document, :count)

    expect(response).to have_http_status(:unprocessable_entity)
  end
end
```

This example assumes the application checks actual content and returns 422; adapt both to the actual policy. Keep a harmless fixture whose bytes do not match the claimed format—never add live malware or executable exploit samples to the repository. Rails Active Storage does not by itself define every application's business allowlist, malware scanning, authorization, or safe-publication policy; test the configured application-level controls. See OWASP File Upload guidance in §25.

### 24.6 CSRF, session, rate-limit, and security-header behavior

Test state-changing cookie-authenticated browser requests with CSRF protection enabled. Rails test environments commonly configure forgery protection differently from production, so a request test that omits a token while protection is disabled proves nothing. Use an isolated integration/system-test configuration with the real protection middleware/controller behavior enabled, and verify that invalid/missing tokens are rejected while valid browser submissions work. Do not globally toggle security settings in a way that leaks between examples.

Where the application relies on session rotation at authentication, test that pre-authentication session state cannot be reused as authenticated state. Prefer an integration/system-level assertion around the session lifecycle rather than assuming a particular encrypted-cookie representation.

For rate limiting, test the policy at the boundary: requests below the limit are handled normally, requests beyond the limit receive the documented response, the limit resets after the configured window, and one user/tenant's bucket does not accidentally affect another. Freeze/travel time and use an isolated deterministic cache store; do not `sleep` in tests or share production-like cache state.

Assert configured security headers (for example, HSTS, content-type sniffing protection, frame policy, and Content Security Policy) only when the application explicitly owns those headers. Avoid duplicating browser behavior or assuming a header is enabled by Rails automatically. Keep expectations synchronized with the deployed reverse proxy/CDN and environment configuration.

### 24.7 Security regression checklist and review gate

For each changed security-sensitive feature, ask:

- Have anonymous, authorized, unauthorized, revoked, and cross-tenant cases been covered?
- Have read and write operations both been tested, including nested resources and alternate entry points?
- Are privilege-bearing attributes unchanged when supplied by an untrusted client?
- Are secrets absent from response bodies, rendered errors, and logs?
- Are uploads validated beyond client-supplied MIME metadata and protected by authorization and retrieval policy?
- Is CSRF behavior tested with protection actually enabled?
- Are rate-limit tests deterministic and isolated?
- Do failure cases assert the absence of side effects (no mutation, enqueue, attachment, export, or data disclosure)?

A security test suite is evidence about the covered paths, not proof that the entire application is secure. Pair these tests with code review, dependency/security scanning, configuration review, and appropriate penetration testing. Never weaken a production security control just to make a test pass.

## 25. Advanced browser and API security testing
This section extends the security checks in §24 from individual request examples to complete browser/API security boundaries. Prefer request specs for HTTP contracts and system specs only when browser behavior, cookies, redirects, JavaScript, or cross-page workflows are material. Keep tests deterministic and assert security outcomes, not incidental framework internals.

### 25.1 Authentication flows and session lifecycle

Cover successful and failed authentication, logout, session renewal after privilege changes, expired sessions, account disablement, and access to protected endpoints without credentials. Verify that logout invalidates the server-side session/token where the application's mechanism supports revocation; deleting a browser cookie alone is not proof of server-side invalidation.

```ruby
RSpec.describe 'session lifecycle', type: :request do
  it 'rejects a protected request after logout' do
    user = create(:user)
    sign_in user

    delete logout_path

    get account_path
    expect(response).to have_http_status(:unauthorized).or have_http_status(:redirect)
  end
end
```

Adapt the expected status to the application's documented contract; do not accept a broad set of statuses merely to make a test pass. Add a system spec when the browser cookie, redirect, or client-side navigation itself is part of the requirement. Avoid asserting raw session implementation details unless the application explicitly owns that contract.

### 25.2 API credentials, scopes, and token lifecycle

For bearer tokens, API keys, signed credentials, or OAuth access tokens, build a permission matrix covering missing, malformed, expired, revoked, wrong-audience, wrong-issuer, and insufficient-scope credentials. Verify each endpoint's required scope independently. A valid token must not imply authorization for every resource or tenant.

```ruby
RSpec.describe 'API reports', type: :request do
  it 'denies a token without the required scope' do
    token = token_for(user, scopes: %w[profile:read])

    get '/api/reports', headers: { 'Authorization' => "Bearer #{token}" }

    expect(response).to have_http_status(:forbidden)
  end
end
```

Use the application's real token verifier and authorization policy in request-level tests. Stub the external identity provider only at the network boundary. Never put real credentials in fixtures, source code, logs, snapshots, or test output. Ensure token refresh/revocation tests prove that old credentials stop working when the contract requires it.

### 25.3 OAuth authorization boundaries

Test `state` validation, redirect URI allowlisting, PKCE verification when used, authorization-code single use, code expiry, client identity, requested scopes, and denial/cancellation flows. Assert that an authorization code issued for one client or redirect URI cannot be redeemed by another. Do not weaken the test to accept arbitrary redirect destinations.

Keep cryptographic primitives and provider protocol implementation under their appropriate unit/contract tests; request/system tests should prove the application's integration and security decisions. Use provider sandbox contracts where practical, and deterministic fake responses for ordinary regression tests.

### 25.4 CORS behavior

Test preflight and actual requests separately. Assert the exact allowlisted origin behavior, allowed methods/headers, and credential policy. Untrusted origins must not receive permissive `Access-Control-Allow-Origin` values. When credentials are allowed, verify the response does not use a wildcard origin. Test `Vary: Origin` when responses vary by origin and caching correctness depends on it.

Do not treat CORS as authentication or authorization: a non-browser client can call an endpoint regardless of browser CORS enforcement. Authorization tests must independently deny unauthorized requests.

### 25.5 Security headers and browser protections

At the HTTP boundary, verify required headers and their meaningful directives: Content-Security-Policy, frame protections (for example `frame-ancestors`), X-Content-Type-Options, Referrer-Policy, and transport-security headers where HTTPS deployment is expected. Assert the configured policy rather than hard-coding a generic policy that conflicts with the application. For CSP, test nonce/hash behavior and ensure unsafe inline allowances are not introduced accidentally.

```ruby
RSpec.describe 'security response headers', type: :request do
  it 'sets the configured content type and referrer protections' do
    get root_path

    expect(response.headers['X-Content-Type-Options']).to eq('nosniff')
    expect(response.headers['Referrer-Policy']).to be_present
  end
end
```

Some headers are environment/proxy responsibilities. Document which layer owns each header and test it at the layer that can reliably observe it; do not create a false application-level guarantee for infrastructure behavior.

### 25.6 Browser workflow security regression

Use system specs for high-value workflows such as login/logout, password reset, MFA challenges, account switching, tenant switching, and privilege changes. Assert that protected content is not rendered after a failed or expired authentication flow, that redirects do not leak sensitive query parameters, and that a user cannot reuse stale browser state after logout or role revocation.

Prefer stable accessible selectors and user-visible outcomes. Avoid tests that inspect browser storage internals unless that storage behavior is itself a security requirement. Do not use real email/SMS delivery or production identity providers in routine system specs; use controlled test adapters and separately test the delivery boundary.

### 25.7 Security test matrix and review gate

For every sensitive endpoint, record the expected outcomes for: anonymous, authenticated but unauthorized, authorized same-tenant, authorized cross-tenant, expired/revoked credential, and malformed input. Add roles/scopes only where they exist in the application. Include both positive and negative cases; a suite containing only denial tests can miss broken legitimate access.

A security regression test MUST fail against the vulnerable behavior and pass after the fix. Keep the exploit scenario minimal, avoid embedding live secrets or destructive payloads, and assert the externally observable denial or safe handling. Review tests for false positives caused by redirects, cached browser state, broad status matchers, or stubs that bypass the authorization code under test.

## 26. Advanced Rails feature and integration testing

Use these patterns only when the application actually uses the corresponding Rails feature or integration. Choose the narrowest boundary that proves the contract: unit-test a formatter or policy, request-test the HTTP contract, and use a system test only when browser behavior or a real client interaction is part of the requirement. Do not test framework internals that Rails already guarantees.

### 26.1 Action Cable: connection, subscription, and broadcast contracts

Test connection identity and rejection, channel authorization, stream scoping, and the payloads emitted by application actions. A channel subscription must not grant access merely because a client knows a stream name or record ID. Test cross-user and cross-tenant subscription denial where applicable.

Use channel specs for connection/subscription behavior and the RSpec Rails broadcast matcher for emitted messages. The matcher supports stream/object targets, payload matching, and channel matching in supported RSpec Rails versions:

```ruby
RSpec.describe RoomBroadcaster do
  it "broadcasts the newly created message to its room" do
    room = create(:room)
    message = create(:message, room: room)

    expect {
      described_class.call(room:, message:)
    }.to have_broadcasted_to(room)
      .from_channel(RoomChannel)
      .with(type: "message_created", message_id: message.id)
  end
end
```

This example assumes the application broadcaster uses `RoomChannel.broadcast_to(room, ...)`. Match the actual stream contract. Do not assert a broadcast merely because a method with a particular name was called. If the defect concerns actual browser receipt or reconnection, add a focused system-level test; a broadcast assertion alone does not prove the browser rendered the message.

### 26.2 Active Storage: upload, attachment, access, and cleanup

Test the application contract around attachments:

- A valid upload is attached to the intended record and is retrievable by an authorized user.
- Invalid file type, misleading content type, excessive size, or disallowed content is rejected by application validation or scanning policy.
- Another user or tenant cannot attach to, download, preview, or purge a file they do not own.
- Replacing and removing an attachment leaves the expected record state and does not expose stale signed URLs.
- Direct-upload flows reject unauthorized blob references and do not let one user attach another user's pending blob.

Use deterministic local/test storage and small fixture files. Do not contact a real cloud bucket in ordinary specs. The Active Storage test guide documents fixture uploads and explicitly calls out cleanup differences for integration and system tests; parallel disk-storage tests need process-isolated directories.

```ruby
RSpec.describe "profile avatar upload", type: :request do
  it "attaches a valid image to the signed-in user's profile" do
    user = create(:user)
    sign_in user
    upload = fixture_file_upload("files/avatar.png", "image/png")

    post profile_avatar_path, params: { avatar: upload }

    expect(response).to have_http_status(:redirect)
    expect(user.reload.avatar).to be_attached
  end
end
```

Adapt the route, authentication helper, fixture path, and redirect contract to the application. MIME headers alone do not prove file contents are safe: when the application relies on content inspection or malware scanning, test that policy at the application boundary. Use isolated storage cleanup and never clear a shared storage root while parallel examples are running.

Rails' [Active Storage testing guide](https://guides.rubyonrails.org/v8.1/active_storage_overview.html#testing) warns that files written by integration and system tests are not necessarily removed when database transactions roll back. Configure one suite-level RSpec `after(:suite)` cleanup for a test-owned Disk-service root (using `FileUtils.rm_rf` only on that exact temporary root). Give each parallel worker a distinct storage root. Do not delete a shared root from an individual example or assume record rollback removes uploaded bytes. This shared cleanup policy applies to upload, attachment, variant, and inbound-email examples in §§26, 50, and 51.

### 26.3 Action Mailer: message content versus delivery behavior

Keep mailer rendering specs separate from the request/job behavior that triggers delivery. A mailer spec should verify meaningful headers, recipients, subject, body, attachments, locale, and generated links. A request or job spec should verify that the correct mail is enqueued or delivered exactly as the product contract requires.

```ruby
RSpec.describe AccountMailer, type: :mailer do
  it "renders the account invitation" do
    user = create(:user)
    mail = described_class.invitation(user)

    expect(mail.to).to eq([user.email])
    expect(mail.subject).to eq("Your account invitation")
    expect(mail.body.encoded).to include(user.name)
  end
end
```

For asynchronous delivery, assert the enqueue contract at the initiating boundary using the RSpec Rails `have_enqueued_mail` matcher when supported by the locked version:

```ruby
expect {
  post invitations_path, params: { email: "guest@example.test" }
}.to have_enqueued_mail(AccountMailer, :invitation)
```

Do not assert that a real external mail server received the message in an ordinary test. Do not place credentials, reset tokens, private payloads, or unnecessary personal data in logs or failure output. Test token expiry and one-time use in the owning authentication/security specs, not only by checking that a link appears in the email body.

### 26.4 Turbo and Hotwire: stream response versus browser outcome

For a Turbo Stream request, verify the response media type and the meaningful stream action/target. Then use a system test for the user-visible DOM result when the browser interaction is important. Avoid brittle assertions over the entire generated HTML fragment; assert the stream action, stable target, and essential content.

```ruby
RSpec.describe "creating a message", type: :request do
  it "returns a Turbo Stream append for the conversation" do
    room = create(:room)
    sign_in create(:user)

    post room_messages_path(room),
      params: { message: { body: "Hello" } },
      headers: { "Accept" => Mime[:turbo_stream].to_s }

    expect(response).to have_http_status(:success)
    expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
    expect(response.body).to include('action="append"')
    expect(response.body).to include('target="messages"')
  end
end
```

A system spec should additionally prove that the message becomes visible to the intended user and does not appear in another room or tenant. For asynchronous broadcasts, assert both the job/broadcast contract and, where needed, the browser result. Do not infer successful delivery to a connected browser from the mere existence of a Turbo Stream template.

### 26.5 GraphQL: schema behavior and HTTP transport

Use `Schema.execute` integration tests to exercise GraphQL parsing, validation, authorization, argument coercion, field resolution, dataloading, and response shaping. Add request specs for Rails-specific transport behavior: authentication headers, JSON parsing, status codes, request limits, and context construction. Keep business rules in their owning application/service tests as well.

```ruby
require "rails_helper"
require "graphql"

RSpec.describe ApiSchema do
  it "does not expose another user's draft" do
    author = create(:user)
    other_user = create(:user)
    draft = create(:post, :draft, author:)
    global_id = described_class.id_from_object(draft, Types::Post, {})

    result = described_class.execute(
      "query($id: ID!) { node(id: $id) { ... on Post { title } } }",
      variables: { "id" => global_id },
      context: { current_user: other_user }
    )

    expect(result.dig("data", "node")).to be_nil
  end
end
```

Cover query and mutation authorization, field visibility, nullability/error behavior, variables, pagination boundaries, and tenant isolation. Test query depth/complexity or persisted-query restrictions when configured. Avoid tests that only assert a query string parses; assert the correct data is exposed to the correct actor. Use GraphQL-Ruby's supported testing helpers only when the installed gem version provides them.

### 26.6 Webhooks: raw-body signatures, replay, and duplicate delivery

Webhook tests must preserve the provider's actual signing contract. Verify signatures against the exact raw request bytes and the provider's documented algorithm and header format. Do not parse and re-serialize JSON before verifying a signature. Prefer the provider's maintained verification SDK and published test vectors when available. Avoid generating expected signatures by calling the same private application helper used by production verification; that can reproduce the same bug in both code and test.

Test at least:

- Missing, malformed, invalid, downgraded, and revoked signatures are rejected.
- A one-byte body change invalidates a body-bound signature.
- Signed timestamps outside the accepted tolerance are rejected when the provider protocol supports timestamps.
- An exact duplicate event is acknowledged according to the provider contract but causes no duplicate side effect.
- Reuse of an event ID with a different payload is rejected or flagged rather than silently treated as an ordinary duplicate.
- Concurrent deliveries of the same event result in one durable state transition.
- The integration credential is bound to the correct tenant and is no longer accepted after disablement or revocation.
- Responses, logs, and exceptions do not disclose secrets or full sensitive payloads.

```ruby
RSpec.describe "payment provider webhook", type: :request do
  let(:payload) { file_fixture("webhooks/payment_succeeded.json").read }
  let(:signature) { "provider-published-test-signature" }

  it "processes a valid delivery once" do
    headers = {
      "CONTENT_TYPE" => "application/json",
      "X-Provider-Signature" => signature
    }

    expect {
      2.times { post "/webhooks/payments", params: payload, headers: }
    }.to change(Payment, :count).by(1)
  end
end
```

The signature above is a placeholder for a signature generated from a provider test vector or verified test fixture; it is not a universal webhook signature format. Adapt the duplicate response and durable side-effect assertion to the provider's documented retry semantics. Also test malformed JSON, oversized bodies, unsupported methods, and signature-secret rotation where those controls exist.

### 26.7 Caching: hit, expiry, and invalidation contracts

Test cache behavior through an application-visible result or an explicit cache service contract. The highest-value regressions are stale data after writes, leakage across users/tenants, incorrect locale or permission reuse, incorrect expiry, and cache stampedes when the application has a specific concurrency policy.

- Use a dedicated test cache store or unique keys; do not clear a shared cache used by parallel examples.
- Freeze or travel time for expiry behavior using the project's Rails time helpers; do not sleep.
- Verify cache invalidation after the relevant state change, not a private key-building method unless that key is a documented public contract.
- Include user, tenant, locale, permission, and record-version dimensions in the cache contract when they affect the returned content.
- Keep fragment-cache assertions at request/system level when template rendering is what matters.

```ruby
RSpec.describe "cached product summary", type: :request do
  it "does not serve the previous summary after the product changes" do
    product = create(:product, summary: "Old summary")
    get product_path(product)
    expect(response.body).to include("Old summary")

    product.update!(summary: "Updated summary")
    get product_path(product)

    expect(response.body).to include("Updated summary")
    expect(response.body).not_to include("Old summary")
  end
end
```

This example assumes the product page is contractually expected to reflect the update immediately. If stale-while-revalidate behavior is intentional, assert its documented freshness window instead. Rails cache stores and deployment configuration differ; tests must not assume production uses `MemoryStore`, Redis, Memcached, or Solid Cache unless that is the explicit test target.

### 26.8 Audit logs and domain event records

Test audit logging when it is a product, security, compliance, or operational contract. Assert the actor, tenant, action, target, outcome, and correlation/request identifier that the application promises to record. Assert that sensitive credentials and unnecessary raw request bodies are excluded. Test denied and failed operations when they must be audited, not just successful updates.

```ruby
RSpec.describe "updating a project role", type: :request do
  it "records the actor and target without recording credentials" do
    actor = create(:user)
    target = create(:user)
    project = create(:project, owner: actor) # Use the app's authorized project membership setup.
    sign_in actor

    expect {
      patch project_member_path(project, target),
        params: { role: "editor" }
    }.to change(AuditEvent, :count).by(1)

    event = AuditEvent.order(:id).last
    expect(event.actor).to eq(actor)
    expect(event.subject).to eq(target)
    expect(event.action).to eq("project_member.role_changed")
    expect(event.metadata.to_json).not_to include("password", "token", "Authorization")
  end
end
```

Replace names and audit schema with the real application contract. The sample creates a project owned by the actor so `project_member_path` receives a defined, authorized project. Do not assert internal callback order or framework instrumentation unless the order is externally significant. Decide explicitly whether audit failure should roll back the protected operation or be handled through a durable outbox; test the chosen atomicity/recovery guarantee, including failure cases.

### 26.9 Cross-feature integration review gate

For each feature above, answer these questions before accepting the tests:

1. Is the tested boundary the one that owns the behavior (channel, storage, mailer, HTTP endpoint, GraphQL schema, cache, or audit contract)?
2. Are real application authorization and tenant policies exercised rather than stubbed away?
3. Are external services replaced with deterministic adapters or provider test tooling?
4. Are side effects asserted (broadcasts, attachments, enqueued mail, persisted events) without depending on implementation choreography?
5. Are duplicate, failure, retry, revocation, and cleanup paths covered where the feature supports them?
6. Can the test run repeatedly and in parallel without sharing cache keys, files, blobs, deliveries, or event IDs?
7. Are secrets and personal data excluded from fixtures, logs, assertion diffs, and test output?

## 27. Test-suite architecture, scale, and CI engineering

This section covers the organization and operation of a growing RSpec suite. It complements the pack's operational skill and CI reference; it does not replace repository-specific commands, workflow policy, or test-selection rules. Confirm exact behavior against the RSpec, Rails, database, and CI versions in the target application's lockfiles and configuration.

### 27.1 Organize by behavior and test boundary

Keep a predictable mapping between application boundaries and specs. Common conventions are `spec/models`, `spec/requests`, `spec/system`, `spec/jobs`, `spec/mailers`, `spec/services` or `spec/lib`, and `spec/queries`. A repository may choose a different structure; preserve its convention when it remains navigable.

- Keep one spec file focused on one primary class, endpoint, workflow, or cohesive public contract.
- Put cross-cutting examples and support code in named, discoverable directories such as `spec/support`.
- Keep production code required by every spec separate from optional helper files.
- Make support-file loading explicit and auditable. RSpec does not automatically load every file under `spec/support` unless the project configures it to do so.
- Avoid directory names that promise a test type but contain unrelated behavior.

A useful test structure should let a contributor find the examples for a behavior without understanding a custom test framework first.

### 27.2 Reusable examples and shared contracts

Use `shared_examples` when multiple implementations must satisfy the same externally visible contract. Pass meaningful collaborators or setup through `let`/metadata rather than hiding state in global constants.

```ruby
RSpec.shared_examples "a paginated collection" do
  it "returns the requested page" do
    result = described_class.new(records, page: 2, per_page: 2).call

    expect(result).to eq(records.slice(2, 2))
  end

  it "returns an empty collection beyond the last page" do
    result = described_class.new(records, page: 99, per_page: 2).call

    expect(result).to be_empty
  end
end

RSpec.describe RecentOrders do
  let(:records) { create_list(:order, 5) }

  it_behaves_like "a paginated collection"
end

RSpec.describe RecentInvoices do
  let(:records) { create_list(:invoice, 5) }

  it_behaves_like "a paginated collection"
end
```

Use this technique only when the examples express a real shared contract. Do not force unrelated implementations into one abstraction merely because they expose methods with similar names. Keep shared-example names globally distinctive and avoid relying on accidental `let` name collisions.

Prefer `shared_context` when the reusable unit is context, setup, helper methods, or hooks rather than a set of behavioral examples. Use explicit inclusion and metadata. Keep shared setup small enough that a failing example still reveals its preconditions.

### 27.3 Support modules and test helper boundaries

Use support modules for narrowly scoped, reusable test behavior: authentication helpers, JSON response parsing, stable test builders, or domain-specific matchers. Prefer explicit `include` at the group that needs the helper over global inclusion into every example group.

```ruby
require "json"

module JsonResponseHelpers
  def parsed_json
    JSON.parse(response.body)
  end
end

RSpec.configure do |config|
  config.include JsonResponseHelpers, type: :request
end
```

The helper explicitly requires the JSON standard library; the example also assumes the application uses JSON request specs. Scope helper inclusion using metadata or direct inclusion. Do not create helpers that silently perform network calls, create large object graphs, mutate global configuration, or conceal important assertions.

Use `config.include` for helper methods called from inside examples. Use `config.extend` only when a module supplies a small DSL method that is called while defining an example group (for example, a narrowly scoped group macro). Scope either mechanism with metadata when possible. Prefer shared examples for repeated behavioral contracts and ordinary helper methods for setup; do not generate large opaque example suites through custom macros.

Keep `spec_helper.rb` focused on RSpec configuration. Keep `rails_helper.rb` focused on loading the Rails environment and Rails-specific test configuration. A Rails-dependent spec MUST require `rails_helper` itself or rely on a clearly documented suite-wide bootstrap that loads it; loading only `spec_helper` does not by itself establish RSpec Rails metadata, routes, fixtures, or Rails helpers. Avoid loading Rails for pure Ruby specs when the project supports a lighter path.

### 27.4 Keep the suite independent under process parallelism

RSpec Core provides randomized ordering and seed reproduction, but does not make arbitrary examples safe for parallel execution by itself. Use independent processes or a documented parallel test runner when distributing specs across workers. Do not assume that turning on parallel execution makes shared database records, files, Redis keys, ports, or external accounts safe.

Before parallelizing, remove or isolate:

- fixed database records and globally named unique values;
- shared filesystem paths, temporary filenames, and downloaded artifacts;
- shared cache, Redis, queue, search-index, and object-storage keys;
- fixed TCP ports, shared browser profiles, and global web-server state;
- mutable process-wide environment variables and global stubs;
- external service accounts or provider resources shared by workers.

Prefer unique namespaced resources that include a run/worker identifier. Use a separate database per process when the runner supports it. Ensure test cleanup runs after failures and process termination where practical. Never point parallel workers at the same writable external account or non-isolated database.

Useful RSpec diagnostics include:

```sh
bundle exec rspec --seed 12345
bundle exec rspec --bisect
bundle exec rspec --profile 20
```

`--seed` reproduces randomized order; `--bisect` minimizes an order-dependent failure; `--profile` reports the slowest examples. Preserve the exact seed and command in failure reports. A bisect result is only trustworthy when the failure is reproducible under the same environment and setup.

### 27.5 Database cleanup and transactional test strategy

Start with Rails/RSpec Rails transactional fixtures or the project's standard transactional setup. A test transaction is usually faster and more reliable than truncating tables after every example.

Use a non-transactional strategy only when the behavior under test requires independently committed data or multiple database connections that cannot see the example's open transaction. Examples include certain concurrency tests, code that checks committed visibility from a second connection, or system-level process boundaries. Scope the exception to the smallest group and provide explicit cleanup.

When using DatabaseCleaner or another cleaning library:

1. Verify the adapter and strategy supported by its installed version.
2. Keep transaction as the default where compatible.
3. Use truncation/deletion only for the narrow tests that require it.
4. Ensure cleanup is safe after exceptions and does not race with other workers.
5. Configure multi-database applications deliberately; a strategy for one connection does not automatically clean every database, schema, shard, or external store.
6. Never solve visibility problems by globally disabling transactional tests.

For a concurrency test, first establish whether the test transaction is blocking the behavior. Disable transactional fixtures only for the relevant example/group, execute commits through real connections, and delete the exact created records in an `ensure` block or a well-defined cleanup hook. Also verify that test cleanup cannot delete records owned by another worker.

### 27.6 Profile before optimizing

Measure before changing test structure. Capture total runtime, boot time, example count, slowest examples/groups, database time, browser/system-test time, and external test-service time separately where possible.

```sh
bundle exec rspec --profile 25
bundle exec rspec spec/requests
bundle exec rspec spec/system
```

Use a focused path run to identify whether cost comes from a boundary (for example, system specs) or a small number of examples. Investigate expensive factories, repeated Rails boot, unnecessary full-stack setup, N+1 test queries, repeated HTTP stubbing setup, and avoidable browser startup.

Do not improve runtime by removing assertions, weakening authorization coverage, replacing meaningful integration tests with mocks, skipping slow examples, or reducing important edge-case coverage. Prefer faster setup, fewer redundant examples, appropriate test boundaries, stable fixtures, and parallelizable isolation.

### 27.7 CI selection, sharding, and reporting

Use layers rather than a single narrow test command:

- **Local feedback:** run the changed spec, then the relevant folder or feature suite.
- **Pull request gate:** run all required fast/unit/request suites and the project's required system/security checks.
- **Scheduled or release gate:** run the full suite, compatibility matrix, randomized-order checks, and optional expensive quality checks such as mutation testing.

CI matrix jobs should represent explicit dimensions such as supported Ruby/Rails versions or independent test shards. Each shard must have deterministic ownership of its spec files and isolated services/databases. Aggregate results and fail the overall workflow if any required shard fails or does not report. Avoid overlapping shards that run the same files without a stated reason, and avoid gaps where some files are never assigned.

Changed-file test selection can accelerate feedback but MUST NOT replace a full required CI suite. Dependency changes, shared support changes, factories, schema changes, test configuration changes, and cross-cutting concerns often affect specs outside the changed-file path. When impact is uncertain, run the broader suite.

Record shard identity, seed, Ruby/Rails versions, database engine/version, browser driver, and the exact command in CI artifacts. Keep failure output and JUnit/JSON reports available after the job fails. Reruns should diagnose flakes, not automatically convert intermittent failures into a passing signal without tracking them.

### 27.8 Framework and dependency upgrade testing

Treat RSpec, RSpec Rails, Rails, Ruby, database adapters, browser drivers, and test plugins as a compatibility set.

For upgrades:

1. Read the target release notes and supported-version policy.
2. Update related packages in a deliberate dependency change rather than assuming all plugin majors are interchangeable.
3. Regenerate and review the lockfile; do not use floating versions in CI.
4. Run the focused tests for changed APIs, then the complete suite.
5. Run lint/static checks and system tests affected by Rails or browser-driver changes.
6. Check deprecation warnings, removed APIs, changed matcher behavior, and altered transactional/parallel defaults.
7. Preserve a known-good baseline and report failures separately from pre-existing flaky tests.

Do not upgrade RSpec Rails independently of the Rails compatibility requirements. The RSpec Rails project publishes Rails-version compatibility guidance; select the release line that supports the application's Rails version, not simply the newest major release.

### 27.9 Suite architecture review gate

A test suite is ready to scale when:

- test files and folders reflect discoverable behavioral boundaries;
- shared examples encode genuine contracts rather than reusable setup alone;
- support code is explicit and scoped;
- randomized order works and failing seeds are reproducible;
- parallel workers have isolated databases and external resources;
- transactional exceptions are narrow and cleaned up explicitly;
- slow tests are measured before being optimized;
- CI shards cover the suite without gaps and preserve failure evidence;
- changed-file selection never replaces required full-suite validation;
- framework upgrades are checked against compatibility policy and the lockfile.

## 28. Testing distributable Ruby gems and reusable libraries

A gem's test suite is part of its public compatibility promise. Test the library as a consumer loads and calls it, not only through internal source paths. Keep ordinary unit tests fast, then add a smaller set of package-install and consumer-integration checks.

### 28.1 Test through the public entry point

Specs SHOULD load the library using the same `require` path documented for consumers. Avoid `require_relative` into `lib/` because it can hide missing entry-point requires, packaging omissions, and load-order defects.

```ruby
# spec/my_gem/parser_spec.rb
require "my_gem"

RSpec.describe MyGem::Parser do
  describe ".parse" do
    it "returns the documented value for valid input" do
      expect(described_class.parse("alpha,beta")).to eq(%w[alpha beta])
    end

    it "raises the documented error for malformed input" do
      expect { described_class.parse("alpha,,beta") }
        .to raise_error(MyGem::ParseError, /empty field/)
    end
  end
end
```

The example assumes these public classes and behaviors are part of the gem's actual API. Replace them with the names and contracts documented by the library; do not add public constants or exception types merely to make a test example fit.

A public contract suite SHOULD cover, where applicable:

- documented entry-point `require` paths and supported public constants;
- method inputs, return values, error classes, and error details that are contractual;
- default configuration and documented configuration overrides;
- serialization, encoding, and boundary values;
- resource ownership and cleanup (for example, file handles or temporary directories);
- compatibility of supported adapters or interchangeable implementations;
- thread-safety or reentrancy only when the library explicitly promises it.

Do not freeze private classes, helper methods, internal file layout, or incidental call order into the public contract. Those may have focused unit tests, but consumer-facing contract tests should remain implementation-independent.

### 28.2 Verify entry-point and load-order behavior

Test the documented entry point in a clean Ruby process when load order or optional dependencies matter. A test that passes only because another spec already required a dependency is not reliable evidence that the gem's entry point is complete.

```ruby
require "open3"
require "rbconfig"

RSpec.describe "the public require path" do
  it "loads the documented entry point in a fresh process" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      "-e",
      'require "my_gem"; abort unless defined?(MyGem::VERSION)'
    )

    expect(status).to be_success, stderr
    expect(stdout).to be_empty
  end
end
```

The spec file requires `open3` and `rbconfig` explicitly. The gem must already be installed into a test-owned isolated `GEM_HOME`/`GEM_PATH` (or the subprocess must receive an explicit test gem path); otherwise the child may test a developer's global installation or fail because the package is not installed. Keep subprocess tests narrow; use them for process-global state, load order, environment isolation, or exit behavior that cannot be proven reliably in-process.

### 28.3 Test supported extension points as contracts

If consumers provide an adapter, serializer, storage backend, callback, or strategy object, define the minimum required behavior and test each supported implementation against the same contract. Use shared examples when the contract remains readable and the implementations really are interchangeable.

```ruby
RSpec.shared_examples "a MyGem storage adapter" do |adapter_factory|
  it "writes and reads a value by key" do
    adapter = adapter_factory.call
    adapter.write("customer:42", "active")

    expect(adapter.read("customer:42")).to eq("active")
  ensure
    adapter&.close if adapter&.respond_to?(:close)
  end
end

RSpec.describe MyGem::MemoryAdapter do
  it_behaves_like "a MyGem storage adapter", -> { described_class.new }
end
```

Make cleanup ownership explicit. A shared contract MUST NOT assume that all adapters support undocumented reset, close, transaction, or test-only methods. Use explicit capability-specific examples for optional features.

The optional `close` call in this example is cleanup, not part of the required storage contract. If an adapter's `close` can raise, an exception from cleanup can replace an earlier write/read or expectation failure. Prefer a non-raising close contract for test adapters, or use the suite's exception-preserving cleanup helper when both failures must remain visible (see §42.9).

### 28.4 Validate gem metadata and the built artifact

A successful source-tree test run does not prove the `.gem` artifact contains the files consumers need. Validate packaging separately. Review the gemspec's `files`, `require_paths`, `executables`, `required_ruby_version`, runtime dependencies, and any platform constraints against the published support policy.

Typical release-candidate checks include:

```sh
bundle exec rspec
 gem build my_gem.gemspec
 gem unpack my_gem-0.1.0.gem --target tmp/unpacked
```

The filename above is illustrative; use the actual name and version emitted by `gem build`. Inspect the unpacked artifact for the entry point, implementation files, version constant, templates/data files, executables, and license/readme files that the gemspec intends to ship. Do not assume development dependencies are runtime dependencies or that files present in the checkout are included in the package.

For a stronger smoke test, install the built artifact into an isolated temporary gem home and require it from outside the repository. The following is a POSIX-shell pattern; replace the artifact filename and require path. Preserve the normal gem paths needed for Ruby's default gems and already-installed runtime dependencies, while keeping the checkout's `lib/` directory off the load path:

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

The smoke test SHOULD fail if the artifact omitted a required file or declared an incorrect runtime dependency. It should not rely on publishing a gem or contacting RubyGems.org. Build and install the artifact locally in CI; publishing is a separate release operation.

### 28.5 Test compatibility and semantic versioning promises

Test old documented behavior when a change could break consumers: method signatures, keyword arguments, return types, exceptions, configuration keys, deprecations, and supported Ruby/dependency versions. A compatibility test should represent a documented guarantee, not every private behavior a past consumer might have used accidentally.

When introducing a deprecation, test both the still-supported behavior and the documented warning path. When removing it in a major release, update the contract suite and migration guidance deliberately. Do not make tests assert unstable warning formatting unless exact text is part of the public contract.

## 29. Testing Rails engines and mountable components

A Rails engine is both a Ruby package and a Rails integration boundary. Test its Ruby API as a gem, then test Rails behavior inside a small host application. Rails' engine guide describes a dummy application mounted to exercise the engine; generated projects and RSpec setups may place that application under different directories (for example, `test/dummy` or a repository-specific RSpec dummy path). Follow the existing generator and boot conventions instead of renaming paths to match this document.

### 29.1 Keep isolated and host-integrated tests distinct

Use the following layers:

1. **Engine unit tests:** plain Ruby behavior, isolated models/services, configuration objects, and helpers that do not need a booted host app.
2. **Engine Rails tests:** routes, controllers, models, migrations, mailers, jobs, and middleware booted in the engine's dummy application.
3. **Mounted-host integration tests:** behavior after mounting the engine into a host application with a real mount prefix and relevant host configuration.
4. **Consumer compatibility tests:** a minimal external fixture app that installs or references the engine the way a consuming application does.

Do not use a full production host application for every engine unit test. Conversely, do not infer successful mounting from a controller spec or a test that manually instantiates an engine class.

### 29.2 Test namespace and route isolation

For engines that call `isolate_namespace`, test the documented namespace behavior at the public boundary. Where relevant, cover route helper names, model/class names, table naming, translations, assets, and URL generation. Also test that host routes and engine routes do not collide when the engine promises isolation.

Avoid assertions against Rails internals or generated method names that are not part of the engine's supported interface. Assert generated route behavior through requests and documented route helpers.

### 29.3 Exercise the mounted engine through a request spec

The dummy/host test application must actually mount the engine in its routes. A request spec should use the configured mount prefix and assert the externally visible response.

```ruby
# spec/requests/mounted_catalog_spec.rb
require "rails_helper"

RSpec.describe "the mounted Catalog engine", type: :request do
  it "serves the products endpoint under the configured mount point" do
    get "/catalog/products"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/html")
  end
end
```

This is an illustrative route: define the route and mount prefix in the dummy app before using the example. If the engine exposes JSON or another media type, assert that documented contract instead. Prefer a stable response marker or payload assertion when status and media type alone would allow an empty or incorrect page to pass.

### 29.4 Test engine migrations and persistence in the dummy database

Run the engine's migrations in the test application's database and exercise behavior through the engine's public model/API boundary. Verify the important schema contract: required constraints, indexes, foreign keys, namespacing, and data behavior. Where consumers must install or copy engine migrations, test the documented installation workflow or a minimal host fixture rather than calling undocumented internal migration methods.

Do not assert the exact contents of Rails-generated migration task output. Assert that a fresh test database can be prepared and that the engine's documented behavior works against the resulting schema.

### 29.5 Test host application integration points

When an engine integrates with host-provided models, authentication, authorization, middleware, routes, configuration, or callbacks, test the contract explicitly. Cover at least:

- the documented host configuration and required initializers;
- missing or invalid host configuration with a clear failure;
- host model integration using the documented interface, not assumptions about a specific application's private schema;
- authorization behavior with the host's authentication boundary;
- mount-prefix-aware URL generation and redirects;
- initializer/load-order behavior and safe repeated boot where relevant;
- the engine's compatibility with the supported Rails versions.

Use a deliberately small host fixture to expose accidental assumptions. A fixture that duplicates the production application's entire codebase is too expensive to maintain and may conceal the integration contract.

### 29.6 Rails engine test review gate

Before accepting engine testing changes, verify that the suite covers the engine's public gem entry point, dummy-app boot, real mounting, isolated namespace behavior where promised, migration-backed persistence, and at least one consumer-style host integration path for significant host APIs. Keep engine-local and host-specific setup visible and deterministic.

## 30. Gem, Ruby, and Rails compatibility matrices

For reusable libraries, compatibility is a tested support policy. State the minimum and maximum supported Ruby/Rails/dependency versions clearly, then select a CI matrix that exercises the meaningful boundaries. Do not test every theoretical combination if the matrix contains incompatible or unsupported combinations.

### 30.1 Test dependency boundaries deliberately

At minimum, select combinations that cover:

- the minimum supported Ruby version and the current supported Ruby version;
- the minimum supported Rails version and the newest supported Rails version for engines;
- the minimum supported version of critical runtime dependencies and a current supported release;
- each database adapter or platform only when the library explicitly supports it;
- the actual development/test dependency set used to run the suite.

Use an explicit compatibility table in the README or release policy. A green run on the newest dependencies does not prove the lower bound works; a green lower-bound run does not prove compatibility with the current release.

### 30.2 Use Appraisal or equivalent dependency-set tooling where it helps

Appraisal generates repeatable Gemfiles for named dependency combinations and lets the project run its normal test command under each set. Keep generated appraisal Gemfiles and the project's chosen lockfile policy consistent with its CI reproducibility requirements.

Illustrative `Appraisals` structure (replace the placeholder versions with the project's declared support boundaries):

```ruby
# These are valid example constraints. Replace them with the exact Rails
# versions/requirements in the library's published compatibility matrix.
appraise "rails-minimum-supported" do
  gem "rails", "~> 7.2"
end

appraise "rails-current-supported" do
  gem "rails", "~> 8.1"
end
```

These placeholders are explanatory, not installable versions. Define appraisals only for combinations in the project's published support policy. Example commands:

```sh
bundle exec appraisal install
bundle exec appraisal list
bundle exec appraisal rails-minimum-supported rspec
bundle exec appraisal rails-current-supported rspec
```

For Minitest-based gems, invoke the project's Minitest/Rake task in each appraisal instead of `rspec`. Do not introduce Appraisal solely for a small application with one dependency set; a CI matrix or a few lockfiles may be clearer.

### 30.3 Keep compatibility claims tied to evidence

A support claim SHOULD map to a reproducible CI job or a documented reason why a combination is not tested. Exclude combinations that are genuinely incompatible, and explain the exclusion. Test minimum versions with their minimum supported transitive dependencies where feasible; unconstrained resolution can silently test newer transitive versions instead of the claimed lower bound.

When bumping the support floor, update `required_ruby_version`, gemspec dependency constraints, CI matrices, documentation, and deprecation/removal tests together. Do not claim a version is supported merely because the gem installs on it.

### 30.4 Compatibility and release-candidate review gate

Before a gem or engine release candidate is accepted:

- the normal RSpec suite passes for the supported dependency sets;
- the package builds from the release candidate's source tree;
- the built `.gem` artifact can be installed locally in an isolated environment;
- a clean consumer process can require the packaged gem without repository load-path leakage;
- runtime dependencies and Ruby-version requirements match actual code usage;
- engine integration tests boot and mount the dummy/host app for supported Rails lines;
- skipped or excluded matrix combinations are documented;
- the release notes describe intentional public API changes and deprecations.

A passing local source suite alone is not release evidence for a distributable gem.

## 31. Consumer contracts, API compatibility, and release verification

### 31.1 Test the consumer-visible contract

A library's tests MUST verify the behavior consumers can observe, not its private implementation. For each supported public entry point, cover accepted inputs, documented outputs, errors, defaults, side effects, and compatibility promises. Keep consumer-contract examples reusable across adapters or implementations, but do not force unrelated implementations through an abstraction that obscures their differences.

```ruby
RSpec.shared_examples "a parseable document adapter" do
  it "returns the documented value for valid input" do
    expect(adapter.parse('{"enabled":true}')).to eq("enabled" => true)
  end

  it "raises the documented error for invalid input" do
    expect { adapter.parse("{") }
      .to raise_error(DocumentAdapter::ParseError)
  end
end

RSpec.describe JsonDocumentAdapter do
  subject(:adapter) { described_class.new }

  it_behaves_like "a parseable document adapter"
end
```

Use shared examples for genuinely identical contracts. Keep implementation-specific behavior in local examples. A shared example MUST NOT make assumptions about undocumented internals.

This concrete adapter example assumes `JsonDocumentAdapter` participates in the `DocumentAdapter` contract and raises the shared `DocumentAdapter::ParseError` for invalid input. If implementations expose distinct documented exception classes, pass the expected error class as a shared-example parameter instead of forcing a false common exception contract.

### 31.2 Backward compatibility and semantic versioning

Test compatibility promises explicitly:

- Existing public method names, positional/keyword argument behavior, return shapes, and documented exceptions.
- Defaults and configuration behavior that consumers rely on.
- Serialized payloads and persisted formats that must remain readable.
- Deprecation behavior, including warnings and the still-supported transition path.
- Removed or changed behavior only when the release policy permits a breaking change.

Prefer a small set of consumer-oriented regression examples over snapshotting every internal detail. When a public contract intentionally changes, update the contract tests and release notes together.

### 31.3 Serialization and schema evolution

For JSON, YAML, message payloads, or persisted representations, test round trips and compatibility across supported versions. Keep representative historical payload fixtures. Assert required keys, types, nullability, enum handling, and unknown-field policy; avoid brittle full-string comparisons when key order or formatting is not contractual.

```ruby
require "json"

RSpec.describe EventSerializer do
  it "reads a payload written by the previous supported version" do
    payload = JSON.parse(file_fixture("event-v1.json").read)

    event = described_class.load(payload)

    expect(event.type).to eq("invoice.paid")
    expect(event.invoice_id).to eq("inv_123")
  end
end
```

Do not silently regenerate historical fixtures after a behavior change. Review fixture changes as compatibility changes.

### 31.4 Database adapter and persistence contracts

Where a library supports multiple database adapters, run the same public persistence contract against each supported adapter/version. Cover transactions, uniqueness and foreign-key constraints, null semantics, locking, JSON/array behavior, and migration behavior only where these are part of the supported contract. Keep adapter-specific differences explicit rather than weakening assertions until all adapters pass.

Use real database services in a dedicated integration job when SQLite or mocks cannot represent production semantics. Keep fast unit tests separate from infrastructure-backed contract tests.

### 31.5 Plugins, extensions, and optional dependencies

Test extension points through their documented registration and invocation APIs. Include cases for:

- No optional dependency installed.
- Optional dependency installed and supported.
- Unsupported or incompatible dependency version.
- Plugin not registered, registered once, and duplicate registration if relevant.
- Invalid plugin implementation or missing required capability.

Run missing-dependency checks in a clean subprocess or isolated bundle so the developer's installed gems cannot accidentally satisfy the dependency. Assert a helpful, documented error rather than a low-level `LoadError` where the library promises a clearer message.

### 31.6 Release-candidate verification

Before publishing a library or engine, verify the built artifact rather than only the source checkout:

1. Build the gem/package.
2. Inspect its file list and metadata.
3. Install it into a clean temporary consumer project or isolated bundle.
4. Require documented entry points in a fresh Ruby process.
5. Run a minimal consumer contract against the installed artifact.
6. Exercise the supported Ruby/dependency matrix and any infrastructure-backed adapter jobs.
7. Confirm generated files, fixtures, and test helpers are included only when intended.

A passing source-tree suite does not prove that the packaged artifact contains the right files or loads correctly.

### 31.7 Compatibility test review checklist

- [ ] Tests use only documented public interfaces.
- [ ] Historical payload fixtures are reviewed, not casually rewritten.
- [ ] Supported dependency absence and presence are both tested.
- [ ] Adapter-specific semantics are covered where promised.
- [ ] Consumer tests run against the built/installed artifact at least once per release candidate.
- [ ] Breaking changes are intentional and reflected in release notes.

## 32. Advanced Active Record behavior and lifecycle testing

This section covers application-specific Active Record behavior that is easy to miss when tests assert only that a record saves. Prefer assertions about persisted state, externally observable effects, and documented lifecycle contracts. Avoid testing Rails macro declarations mechanically unless the declaration itself is part of a library's public contract.

### 32.1 Callback behavior and callback boundaries

Test the behavior caused by a callback through the public operation that triggers it (`save`, `update`, `destroy`, or the relevant transaction boundary). Cover conditional callbacks, aborted callbacks, callback ordering only when ordering is an explicit requirement, and callbacks that run after commit or rollback.

```ruby
RSpec.describe Order, type: :model do
  describe 'after commit behavior' do
    it 'enqueues fulfillment only after the order is committed' do
      # Run this example in a commit-capable test lane with transactional tests
      # disabled for this group; delete the created row explicitly afterward.
      order = nil
      begin
        expect {
          order = described_class.create!(status: :paid)
        }.to have_enqueued_job(FulfillOrderJob)
      ensure
        order&.delete
      end
    end
  end
end
```

Guidance:
- Distinguish `after_save` (inside the transaction lifecycle) from `after_commit` (after successful commit); test the externally observable consequence at the correct boundary.
- Rails wraps tests in a database transaction by default and rolls that transaction back. An `after_commit` callback registered inside it does not prove a real outer commit. Run this example in a dedicated commit-capable lane with the relevant transactional-test wrapper disabled, and explicitly clean up created data.
- Add rollback cases: a rolled-back write must not publish an irreversible external effect.
- For callback aborts, assert both the operation result and persisted state; do not infer persistence from an in-memory object's attributes.
- Do not assert the entire callback chain or private callback method calls. Assert the contract the callback protects.
- Prefer moving complex workflows into explicit services when callback interactions become difficult to reason about; test the service contract separately and retain a focused integration example for the callback trigger.

### 32.2 Validation contexts and conditional validation

Cover valid and invalid cases for each supported context, including default validation behavior. Assert useful error attributes/messages where those are part of the user-facing contract, and verify that invalid records are not persisted.

```ruby
RSpec.describe User, type: :model do
  it 'requires identity verification when publishing' do
    user = build(:user, verified_at: nil)

    expect(user).not_to be_valid(:publish)
    expect(user.errors.attribute_names).to include(:verified_at)
  end
end
```

Do not test every built-in validator in isolation. Test application-specific conditions, context selection, custom validators, and important bypass paths. Remember that direct persistence APIs may bypass validations; test database constraints separately where integrity must hold regardless of Rails entry point.

### 32.3 Dirty tracking and persisted state

Test before-save and after-save semantics separately when the application relies on them. Use public dirty-tracking APIs appropriate to the callback phase (for example, `will_save_change_to_attribute?` before persistence and `saved_change_to_attribute?` after persistence); verify against the locked Rails version.

```ruby
RSpec.describe Article, type: :model do
  it 'records the persisted title transition' do
    article = create(:article, title: 'Draft')
    article.update!(title: 'Published')

    expect(article.saved_change_to_title).to eq(['Draft', 'Published'])
  end
end
```

Reload records when the test's claim concerns database state. Avoid assertions against internal dirty-tracking instance variables or implementation details.

### 32.4 Nested attributes, autosave, and association lifecycle

Test parent and child outcomes together: creation, update, invalid child rejection, child marked for destruction, rejected nested attributes, and transaction rollback. Include authorization/ownership cases where nested IDs are accepted from request parameters.

```ruby
RSpec.describe Invoice, type: :model do
  it 'does not persist the parent when a nested line is invalid' do
    invoice = build(:invoice, line_items_attributes: [{ description: '', quantity: 1 }])

    expect { invoice.save }.not_to change(Invoice, :count)
    expect(invoice).not_to be_persisted
  end
end
```

Do not assume `autosave: false` is equivalent to omitting `autosave`; Rails documents distinct behavior. Test the intended persistence contract rather than the option's spelling.

### 32.5 STI, polymorphic associations, and delegated types

Test subtype creation, inherited scopes/behavior, type-column compatibility, association resolution, and invalid or unknown type handling where user-controlled data can reach the type discriminator. For polymorphic associations, verify both the referenced record and type identity. For delegated types, cover each supported concrete type and shared interface behavior.

Avoid coupling tests to Rails' internal class-loading sequence. Add compatibility tests before renaming STI or polymorphic classes because stored type values may require data migration.

### 32.6 Scopes, default scopes, and relation composition

Test scope results against deliberately varied records, including boundary values and records excluded by tenant/authorization rules. Verify relation composability where callers rely on chaining, ordering, pagination, or eager loading. Test default-scope escape hatches (`unscoped`) carefully where soft deletion or tenant isolation is involved.

Avoid brittle SQL-string assertions unless SQL shape is itself the contract (for example, a carefully controlled database-specific optimization). Prefer result sets and query-count/performance assertions at the relevant boundary.

### 32.7 Enums and custom Active Model/Active Record types

For enums, cover accepted values, predicate methods, transitions, invalid assignments, query behavior, and persisted representation where backward compatibility depends on it. Prefer explicit stable enum mappings when integer positions are persisted; test the mapping contract if existing data depends on it.

For custom types, test `cast`, `deserialize`, `serialize`, equality/change detection, nil handling, malformed input, and round trips through the database. Keep fast unit tests for the type object and a smaller persistence integration test proving Active Record uses it correctly.

### 32.8 Serialization and custom coders

Test round-trip behavior, legacy payload compatibility, nil/empty values, malformed payload handling, and deterministic serialization when bytes or key ordering are externally significant. Include data written by previous application versions when persisted serialized values outlive a deploy. Never assume a serializer's current output can read every historical format without a compatibility test.

### 32.9 Counter caches, touch, and association callbacks

Assert counter-cache values after create, destroy, reassignment, and supported bulk maintenance paths. Include stale-counter repair behavior if the application exposes it. For `touch`, freeze time and assert the intended timestamp propagation; remember that touch does not run validations and has a narrower callback lifecycle than save.

Association collection callbacks (`before_add`, `after_add`, `before_remove`, `after_remove`) should be tested through collection operations. Include abort and duplicate-add cases only when relevant to the application's contract.

### 32.10 Soft deletion and restoration

Treat soft deletion as an application-level lifecycle, not as equivalent to database deletion. Test visibility in default and explicit scopes, authorization of restore, uniqueness rules among active/deleted rows, dependent records, timestamps/audit history, and repeated delete/restore idempotency. Assert both the logical visibility and physical persisted state.

### RSpec review checklist

- Does the example exercise the public persistence operation that triggers the behavior?
- Does it assert persisted state when persistence is the claim?
- Are commit/rollback and callback timing represented accurately?
- Are nested parent/child outcomes asserted together?
- Are custom type and serialization round trips tested at both unit and persistence boundaries?
- Are soft-delete and tenant scopes checked for accidental data leakage?

### References

- [Active Record Callbacks — Rails Guides](https://guides.rubyonrails.org/active_record_callbacks.html)
- [Active Record Validations — Rails Guides](https://guides.rubyonrails.org/active_record_validations.html)
- [Active Record Associations — Rails Guides](https://guides.rubyonrails.org/association_basics.html)
- [Active Record AutosaveAssociation API](https://api.rubyonrails.org/classes/ActiveRecord/AutosaveAssociation.html)
- [Active Record Attribute Methods API](https://api.rubyonrails.org/classes/ActiveRecord/AttributeMethods.html)
- [Active Model Type API](https://api.rubyonrails.org/classes/ActiveModel/Type.html)
- [Active Record Enum API](https://api.rubyonrails.org/classes/ActiveRecord/Enum.html)

## 33. Advanced Rails controller, request, and response testing

Controller behavior is an HTTP contract, not merely a collection of private methods. Prefer request specs for routing, middleware, authentication, parameter parsing, rendering, headers, and response behavior that crosses Rails components. Use controller specs only when the repository deliberately uses them for a narrow controller-level boundary. Keep unit tests for extracted policy/serializer objects, and retain request-level proof that Rails wires them correctly.

### 33.1 Strong Parameters and nested parameter security

Test accepted and rejected input through real requests. Include unknown attributes, protected fields (`role`, `admin`, ownership/tenant IDs), malformed nested structures, missing required roots, arrays/hashes, and nested record IDs belonging to another parent or tenant. Assert both the HTTP result and unchanged persisted state; a 4xx response alone does not prove that no partial mutation occurred.

```ruby
RSpec.describe 'Projects API', type: :request do
  it 'does not allow a client to assign privileged attributes' do
    owner = create(:user)
    project = create(:project, owner: owner, archived: false)
    sign_in(owner)

    patch project_path(project), params: {
      project: { name: 'Renamed', archived: true, owner_id: create(:user).id }
    }

    expect(response).to have_http_status(:ok)
    expect(project.reload).to have_attributes(
      name: 'Renamed', archived: false, owner_id: owner.id
    )
  end
end
```

Also test the intended behavior for missing/invalid required parameters and the app's configured handling of `ActionController::ParameterMissing` or unpermitted parameters. Do not couple tests to private `*_params` helper calls. Test the public request contract and verify the Rails-version-specific `require`/`permit`/`expect` behavior against the lockfile.

### 33.2 Controller callbacks, filters, and authorization ordering

Exercise `before_action`, `around_action`, and `after_action` behavior through requests. Cover authenticated and unauthenticated paths, authorization failures, callback `:only`/`:except` boundaries, skipped callbacks, and short-circuit responses. Verify that unauthorized requests do not mutate data or enqueue side effects. If ordering is security-sensitive, assert the observable consequence (for example, authorization happens before resource mutation), not the private callback chain.

```ruby
RSpec.describe 'Admin reports', type: :request do
  it 'rejects a non-admin without generating a report' do
    sign_in create(:user, role: :member)

    expect { post admin_reports_path }.not_to change(Report, :count)
    expect(response).to have_http_status(:forbidden)
  end
end
```

### 33.3 Request lifecycle, routing, and middleware

Test route recognition, method constraints, parameter decoding, host/protocol constraints, and middleware behavior at the narrowest boundary that includes the component. A middleware unit test can exercise `call(env)` directly; add a small integration/request test to prove it is installed and ordered correctly in the Rails stack. Cover request IDs, trusted proxy/IP behavior, host authorization, exception handling, and custom headers only where the application configures or relies on them.

Avoid asserting the entire middleware stack: framework defaults vary by Rails version and application mode. Assert the custom middleware's observable contract and its required relative ordering. For mounted engines, include mount-prefix and route-helper behavior where it affects external URLs.

### 33.4 Content negotiation, MIME types, and format fallbacks

Send realistic `Accept` and `Content-Type` headers. Test supported JSON/HTML or other advertised representations, unsupported media types, malformed payloads, format-specific serializers/templates, and the documented fallback or `406 Not Acceptable` behavior. Distinguish the request format from the response content type; assert `Content-Type` and parse the body as the consumer would.

```ruby
RSpec.describe 'Events API', type: :request do
  it 'returns JSON when JSON is requested' do
    get events_path, headers: { 'Accept' => 'application/json' }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('application/json')
    expect(response.parsed_body).to include('data')
  end
end
```

For custom MIME types, test registration/encoder behavior at the integration boundary and verify that unsupported formats fail predictably. Do not assert incidental whitespace or key order unless byte-level output is the contract.

### 33.5 HTTP caching, ETags, and conditional requests

Test cache validators as protocol behavior: `ETag`, `Last-Modified`, `Cache-Control`, `Vary`, and conditional `If-None-Match`/`If-Modified-Since` requests where applicable. Assert a fresh representation returns the expected body and a matching validator returns `304 Not Modified` with no representation body. Change the underlying resource and prove the validator changes or the response becomes fresh. Include authorization/tenant-specific cache isolation and private/no-store behavior for sensitive data.

Avoid brittle exact ETag values unless the application explicitly owns a stable validator format. Test semantic freshness and invalidation, including associated data that affects the representation. Freeze time for timestamp-based validators and avoid sleeps.

### 33.6 Streaming, file delivery, and large responses

For `send_data`, `send_file`, and streamed responses, assert status, content type, disposition, filename, cache/security headers, and the delivered content contract. Test authorization before bytes are sent, missing-file behavior, cleanup/close behavior, and bounded-memory behavior for large exports where that is a requirement. Use temporary files and deterministic small fixtures; do not load a production-sized payload into the test process just to assert that streaming is configured.

A normal request spec may buffer or consume the body, so it cannot prove true incremental delivery or production-server behavior. Test the stream object/lifecycle at a focused unit/integration boundary and use a deployment-level smoke test for server/proxy buffering when required. Never assert that a response is streamed merely because the controller called a streaming API.

### 33.7 Exception handling and HTTP error mapping

Cover domain failures and framework exceptions at the HTTP boundary: not found, unauthorized/forbidden, invalid input, conflict, rate limiting, and unexpected failures according to the API's documented mapping. Assert stable status, error schema/code, and absence of stack traces, secrets, SQL, or internal exception messages in production responses. Test logging/notification separately with redaction assertions. Include production-like exception configuration; test mode may re-raise exceptions instead of rendering the configured error response.

Do not broadly rescue `StandardError` in tests or assert a specific private rescue method. Verify the contract for each deliberately mapped exception and ensure unknown failures remain observable to error monitoring.

### 33.8 API versioning and backward compatibility

For URL-, header-, or media-type-versioned APIs, test version selection, unsupported versions, default-version policy, and route isolation. Keep representative consumer contract fixtures for each supported version. Verify old clients retain field names, types, nullability, status codes, pagination semantics, and error formats while new versions evolve. Test deprecated fields/endpoints through the announced deprecation window and ensure one version's serializer does not leak into another.

Prefer schema/contract assertions over snapshots of entire large responses. A snapshot can supplement a contract test but should not replace explicit assertions for required fields and compatibility guarantees.

### 33.9 Pagination, sorting, and filtering contracts

Use datasets that expose boundaries: empty results, one item, page edges, final partial page, invalid/out-of-range page values, duplicate sort keys, null values, and stable tie-breakers. Assert both returned records and metadata (`total`, `count`, `next`, `prev`, cursor, or links) as documented. Test filtering composition, allowed sort columns/directions, default ordering, and tenant/authorization scope preservation. Reject or safely normalize untrusted sort expressions; never interpolate raw client input into SQL.

For cursor pagination, test forward/backward traversal, stable ordering under equal keys, deleted/updated records where relevant, and cursor tampering. Avoid asserting implementation-specific SQL unless query shape is an explicit performance contract.

### 33.10 Idempotency and duplicate submissions

For endpoints that promise idempotency, test repeated requests with the same key and same payload, same key with a different payload, missing/expired keys, concurrent duplicate requests, and retry after an interrupted/failed attempt. Assert the business side effect occurs once, the replay response follows the documented contract, and keys are scoped to the correct actor/tenant/operation. Include database uniqueness/locking behavior where it enforces the guarantee; a sequential controller test alone does not prove concurrency safety.

### RSpec review checklist

- Are security-sensitive parameters tested through requests, including persisted-state assertions?
- Are callbacks and middleware tested by observable effects rather than framework internals?
- Are request format, response media type, and error behavior distinct and explicit?
- Are cache validators and conditional requests tested for freshness and isolation?
- Do streaming tests avoid claiming real network streaming from a buffered test response?
- Are API versions, pagination metadata, sorting allowlists, and idempotency guarantees covered?

### References

- [Action Controller Overview — Strong Parameters and callbacks](https://guides.rubyonrails.org/action_controller_overview.html)
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html)
- [ActionDispatch::IntegrationTest API](https://api.rubyonrails.org/classes/ActionDispatch/IntegrationTest.html)
- [ActionDispatch::Response API](https://api.rubyonrails.org/classes/ActionDispatch/Response.html)
- [ActionController::Parameters API](https://api.rubyonrails.org/classes/ActionController/Parameters.html)
- [Using Rails for API-only Applications — middleware and controller modules](https://guides.rubyonrails.org/api_app.html)
- [Caching with Rails](https://guides.rubyonrails.org/caching_with_rails.html)
- [Action Controller Data Streaming API](https://api.rubyonrails.org/classes/ActionController/DataStreaming.html)

## 34. Advanced Rails system and browser testing

System specs are an expensive, high-fidelity layer. Use them for a small set of critical user journeys and JavaScript-dependent behavior; keep most business rules in model, request, service, and component-level tests. Rails system tests use Capybara and a configured browser driver. Confirm the RSpec Rails, Capybara, driver, browser, and Rails versions in the application lockfile before relying on a particular integration API.

### 34.1 Choose the right browser-test boundary

Use a system spec when correctness depends on the complete browser experience: JavaScript execution, browser navigation, DOM updates, client-side validation, accessibility interactions, or a workflow crossing multiple user-visible components. Prefer request/integration specs when the contract is HTTP status, headers, JSON, authorization, persistence, or server-side behavior. Do not duplicate every request spec as a browser scenario.

```ruby
# spec/system/checkout_spec.rb
# The sign_in helper, user/product factories, routes, and UI controls are host-app contracts.
require "rails_helper"

RSpec.describe "Checkout", type: :system do
  it "lets a signed-in customer place an order" do
    customer = create(:user)
    product = create(:product, name: "Notebook", price: 12.50)

    sign_in customer
    visit product_path(product)
    click_button "Add to cart"
    click_link "Checkout"

    expect(page).to have_current_path(checkout_path)
    expect(page).to have_text("Notebook")
    click_button "Place order"

    expect(page).to have_text("Order confirmed")
    expect(customer.orders.count).to eq(1)
  end
end
```

The example assumes the application's authentication helper and UI labels. Keep assertions on user-visible outcomes; use database assertions only when persistence is part of the journey's contract.

### 34.2 Driver selection and JavaScript coverage

Keep a fast non-JavaScript driver for ordinary system scenarios and opt into a real browser only where JavaScript is required. Configure the driver centrally; do not switch drivers ad hoc across unrelated examples. A `js: true` tag is a common RSpec Rails convention when the suite's Capybara configuration maps it to the JavaScript driver.

```ruby
# spec/rails_helper.rb or a focused support file
require "capybara/rspec"

Capybara.default_max_wait_time = 5
Capybara.default_driver = :rack_test
Capybara.javascript_driver = :selenium_chrome_headless

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by(:rack_test)
  end

  config.before(:each, type: :system, js: true) do
    driven_by(:selenium_chrome_headless)
  end
end
```

Verify `driven_by` support and driver names against the installed RSpec Rails/Capybara versions. Keep browser installation and driver startup in CI setup, not in individual examples. Record browser and driver versions in failure artifacts.

### 34.3 Synchronization: wait for conditions, not time

Capybara's finders and matchers synchronize with the page and retry until success or timeout. Prefer them over fixed sleeps. A sleep makes the test slower when the page is fast and still flaky when it is slow.

```ruby
click_button "Load results"
expect(page).to have_css("[data-testid='results'] li", count: 3)
expect(page).to have_text("Results loaded")
```

Avoid `sleep`, direct driver-level DOM polling, and immediate assertions against asynchronous updates. If a wait fails, improve the observable condition or investigate the application race; do not simply increase the global timeout. Use the smallest reasonable timeout for a known slow boundary.

### 34.4 Stable selectors and accessible interactions

Prefer user-facing labels, roles, and accessible names. Use stable `data-testid` hooks only when no meaningful user-facing selector exists. Avoid brittle CSS classes, generated IDs, deeply nested selectors, and positional selectors that encode incidental layout.

```ruby
fill_in "Email address", with: "buyer@example.test"
click_button "Continue"
expect(page).to have_css('[role="alert"]', text: "Email address is invalid")
```

If the application lacks accessible labels or roles, treat that as a product/accessibility defect rather than hiding it behind a brittle selector. Keep selector helpers small and specific.

### 34.5 Browser sessions, authentication, and multi-user workflows

Test session boundaries explicitly when the behavior depends on separate browser identities. Use named Capybara sessions to represent independent browser identities; do not assume a second user can be represented by changing a database record while reusing the same browser cookie jar. `Capybara.using_session` switches between sessions sequentially inside the example; it does not run the users concurrently. Test actual concurrency in a separately coordinated example with isolated workers and resources.

When a browser-driven application server must observe a change made by another session, configure the database-cleaning strategy so the committed state is visible to that server. A normal example transaction or shared connection can make an apparent cross-session refresh test misleading; keep the setup aligned with the driver and Rails/RSpec Rails versions in the host application.

```ruby
# The :admin trait, sign_in helper, routes, and commit-visible DB setup are host-app contracts.
require "rails_helper"

RSpec.describe "Multi-user order approval", type: :system do
  let!(:buyer) { create(:user) }
  let!(:admin) { create(:user, :admin) }
  let!(:order) { create(:order, user: buyer, status: :pending) }

  it "shows the committed approval in the buyer's separate browser session" do
    Capybara.using_session("buyer") do
      sign_in buyer
      visit order_path(order)
      expect(page).to have_text("Pending")
    end

    Capybara.using_session("admin") do
      sign_in admin
      visit admin_order_path(order)
      click_button "Approve"
      expect(page).to have_text("Approved")
    end

    Capybara.using_session("buyer") do
      visit order_path(order)
      expect(page).to have_text("Approved")
    end
  end
end
```

Use this pattern for collaboration, approval, messaging, and permission workflows. Assert what each session can see and do, including forbidden actions and stale-page behavior where relevant.

### 34.6 File uploads and downloads

Use fixture files and the public upload control. Assert the resulting user-visible state and persisted attachment metadata when those are part of the contract. Avoid depending on a machine-specific absolute path.

System-spec uploads can leave bytes in the storage service even when the example's database transaction rolls back. Use a test-owned local Disk service with an isolated root, then remove that exact root in one suite-level cleanup hook. Give each parallel worker a separate root. Do not recursively delete a shared/default storage root, and do not rely on attachment-row rollback to remove uploaded files. This follows the shared Active Storage cleanup policy in §50.2 and §51 for the browser upload example here.

```ruby
# The sign_in helper, edit route, avatar attachment, and fixture are host-app contracts.
require "rails_helper"

RSpec.describe "Profile photo upload", type: :system do
  let(:user) { create(:user) }
  let(:avatar_fixture) { Rails.root.join("spec/fixtures/files/avatar.png") }

  before do
    sign_in user
    visit edit_profile_path(user)
  end

  it "stores the uploaded avatar" do
    expect(File.file?(avatar_fixture)).to be(true)

    attach_file "Profile photo", avatar_fixture
    click_button "Save profile"

    expect(page).to have_text("Profile updated")
    expect(user.reload.avatar).to be_attached
  end
end
```

For downloads, assert the response/attachment contract at the appropriate request boundary where possible. Browser-level download assertions are driver-specific; isolate them behind a helper and verify the downloaded filename/content without relying on a shared global download directory. Clean up temporary files even when an example fails.

### 34.7 Screenshots, browser logs, and failure diagnostics

Capture screenshots and relevant browser/driver logs on failure. Preserve the failing URL, browser version, driver version, Capybara driver, seed/example ID, and CI worker identity. Screenshots are diagnostic artifacts, not proof that the assertion passed. Avoid storing secrets or personal data in screenshots and logs; use synthetic test accounts and scrub artifacts before external publication.

RSpec Rails system specs integrate Rails' system-testing screenshot helper in their teardown lifecycle. Prefer that built-in failure capture rather than adding another `after` hook that can save a duplicate screenshot. Configure the output directory once in the Rails test bootstrap:

```ruby
# spec/rails_helper.rb or a focused system-test support file
require "fileutils"

Capybara.save_path = Rails.root.join("tmp", "screenshots").to_s
FileUtils.mkdir_p(Capybara.save_path)
```

Verify the screenshot-helper integration against the installed RSpec Rails and Rails versions. If a custom hook is genuinely required because the built-in capture is disabled, give it a single owner and ensure capture failures do not obscure the original example failure. Keep screenshots and browser logs free of secrets and personal data.

### 34.8 Accessibility and responsive behavior

Cover critical keyboard and semantic interactions: focus order, tab navigation, accessible names, labels, error announcements, and dialogs. Use dedicated accessibility tooling for automated rule checks, but retain behavior assertions for keyboard and assistive-technology-critical flows. Test a small representative set of viewport sizes rather than every pixel dimension. Assert layout behavior through meaningful visibility, ordering, and interaction outcomes, not exact pixel coordinates unless visual regression is explicitly the product contract.

### 34.9 Browser test data, transactions, and isolation

Browser drivers may run the app server in another thread or process. Confirm that the chosen database-cleaning strategy makes committed test data visible to the server process and cleans it reliably. Do not assume transactional fixtures work identically across all drivers/configurations. Avoid shared mutable records, fixed ports, shared download paths, and global browser state in parallel workers. Reproduce failures with the reported seed and worker configuration before changing cleanup strategy.

### 34.10 Flaky-test diagnosis and remediation

Classify the failure before changing code: application defect, race/timing issue, selector brittleness, test-data collision, browser/driver mismatch, infrastructure instability, or cleanup leak. Re-run the exact example, then the containing file, with the same seed and browser configuration. Inspect screenshot, browser console, server log, network/driver output, and test data. Fix the cause; do not add retries as the default remedy. If a bounded retry is unavoidable for a known infrastructure issue, report retry counts and retain the first failure evidence.

### 34.11 RSpec system-test review checklist

- Is this genuinely a critical end-to-end user journey or JavaScript-dependent behavior?
- Could a faster request/component test cover most of the contract?
- Does the scenario interact through accessible user-facing controls?
- Does it rely on Capybara synchronization instead of fixed sleeps?
- Are driver selection and browser dependencies centrally configured and version-pinned?
- Are sessions, database cleanup, and parallel workers isolated?
- Are uploads/downloads and temporary files cleaned up?
- Are failure screenshots/logs useful and free of secrets?
- Is a flaky failure diagnosed rather than hidden with retries or larger global timeouts?

## 35. Advanced API and external-boundary contract testing

This section deepens the API and integration topics introduced earlier. Keep application behavior, protocol/interface behavior, and transport behavior distinct. A test should make clear which contract it protects and which boundary is replaced by a test double.

### 35.1. Test the API at three layers

1. **Application layer:** domain rules, authorization policy, persistence, and orchestration. Test these without requiring an HTTP request when the behavior is not HTTP-specific.
2. **Interface layer:** GraphQL fields/resolvers, REST resource representations, mutation validation, error envelopes, and compatibility promises.
3. **Transport layer:** routing, HTTP method, status, headers, authentication extraction, content type, request parsing, and response encoding. Use Rails integration/request specs for the actual mounted endpoint.

Do not use a controller/request test as a substitute for domain tests, or a resolver unit test as proof that the HTTP endpoint is correctly mounted and secured.

### 35.2. JSON request and response contracts

Exercise the real Rails endpoint with JSON encoding and assert the externally observable contract. Prefer parsed JSON and explicit key/value assertions over brittle full-body string comparisons.

```ruby
require "rails_helper"
require "json"

RSpec.describe 'API articles', type: :request do
  describe 'POST /api/articles' do
    it 'accepts JSON and returns the documented representation' do
      post '/api/articles',
           params: { article: { title: 'A precise contract' } }.to_json,
           headers: {
             'CONTENT_TYPE' => 'application/json',
             'ACCEPT' => 'application/json'
           }

      expect(response).to have_http_status(:created)
      expect(response.media_type).to eq('application/json')
      body = JSON.parse(response.body)
      expect(body).to include('id', 'title')
      expect(body.fetch('title')).to eq('A precise contract')
    end
  end
end
```

Also cover malformed JSON, missing required fields, unknown attributes, invalid enum values, unsupported media types, empty bodies, and boundary-sized values. Assert stable error codes and documented error structure; avoid coupling to incidental exception text or key order.

### 35.3. Schema and representation compatibility

Treat response fields, nullability, enum values, timestamp formats, pagination metadata, and error shapes as public API. Add contract fixtures only when they clarify a supported compatibility promise. Normalize nondeterministic values (IDs, timestamps, generated URLs) narrowly; do not normalize away meaningful differences.

Test additive and breaking changes deliberately:

- Existing clients can still read required fields and documented defaults.
- New optional fields do not make older request payloads invalid.
- Deprecated fields remain until the published removal boundary.
- Enum expansion and unknown enum handling follow the documented client contract.
- Date/time values include the expected timezone/precision and are parsed as values, not compared as fragile strings where possible.

A snapshot may help review a large representation, but pair it with focused assertions for security-sensitive fields, authorization filtering, nullability, and error behavior. A snapshot alone is not a sufficient contract test.

### 35.4. GraphQL schema, execution, and transport tests

Separate schema-level execution from the HTTP transport. Execute representative queries/mutations against the schema to test field resolution, variables, authorization context, nullability, error paths, and mutation side effects. Then retain a smaller request-spec layer proving that the Rails endpoint parses the request, constructs authenticated context, and returns the expected HTTP response.

```ruby
RSpec.describe ApiSchema do
  it 'does not expose another user’s private record' do
    result = described_class.execute(
      '{ account { privateNotes } }',
      context: { current_user: create(:user) }
    )

    expect(result.dig('data', 'account', 'privateNotes')).to be_nil
  end
end
```

Cover unauthenticated and unauthorized callers, missing/invalid variables, validation errors, resolver exceptions, partial data plus errors, pagination limits, N+1-sensitive query paths, and mutation idempotency where promised. Assert the intended GraphQL error contract rather than implementation-specific exception messages. Apply depth/complexity limits and query-cost controls at the schema/endpoint boundary when the application configures them.

### 35.5. External HTTP integrations: isolate the network boundary

Unit-test request construction and response interpretation with a stubbed HTTP adapter. Use a request-stubbing library such as WebMock for deterministic matching of method, URI, query, headers, and body. Use VCR only when a recorded interaction provides value; cassettes must be reviewed, sanitized, stable, and free of credentials or personal data.

```ruby
require "webmock/rspec"
require "json"

RSpec.describe PartnerClient do
  it 'sends the expected request and maps a successful response' do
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

    result = described_class.new.publish(event: 'created')

    expect(result.id).to eq('evt_123')
    expect(a_request(:post, 'https://partner.example.test/v1/events')).to have_been_made.once
  end
end
```

Test timeout, connection failure, TLS/invalid response handling where relevant, 4xx/5xx mapping, rate limiting, retryable versus terminal errors, `Retry-After`, malformed JSON, unexpected content types, and oversized responses. Assert retry count and backoff through injected clocks/sleepers or retry policies rather than real delays. Never let a test silently reach a live third-party service.

### 35.6. Consumer-driven contracts and provider verification

Use consumer-driven contract tooling only when independently deployed consumers and providers need an explicit compatibility agreement. A useful contract identifies the consumer, provider, interaction, request matchers, required response fields, and provider states. Verify provider states against controlled fixtures/factories and run provider verification in CI before release.

Do not mistake a shared schema file or a mocked client test for provider verification. Keep contracts narrow, versioned, and owned; avoid over-constraining irrelevant headers, ordering, generated identifiers, or fields the consumer does not use. When a contract breaks, report the exact interaction and field/path that changed.

### 35.7. Webhook ingress: authenticity, replay, and lifecycle

Test webhook endpoints as hostile public inputs. Cover raw-body signature verification (including exact byte preservation), key rotation if supported, timestamp tolerance, replay prevention, duplicate delivery, event ordering, tenant/account binding, unsupported event types, malformed payloads, and safe acknowledgement behavior.

```ruby
RSpec.describe 'Partner webhook', type: :request do
  it 'rejects a request with an invalid signature before processing it' do
    expect {
      post '/webhooks/partner',
           params: '{"id":"evt_1"}',
           headers: { 'CONTENT_TYPE' => 'application/json', 'X-Partner-Signature' => 'invalid' }
    }.not_to change(WebhookEvent, :count)

    expect(response).to have_http_status(:unauthorized)
  end
end
```

For valid deliveries, assert durable receipt/deduplication and the intended asynchronous handoff. Do not assert that a webhook's downstream side effects complete synchronously unless that is the documented endpoint contract. Verify duplicate deliveries do not duplicate payments, emails, or state transitions.

### 35.8. WebSocket and Action Cable contracts

Test connection authentication/identification, rejected connections, channel subscription authorization, stream naming, received commands, and broadcast payload shape. Keep channel unit tests focused on channel behavior and add integration coverage for the producer-to-broadcast path where the application relies on it. Assert payload fields and authorization boundaries; do not rely on timing sleeps or the incidental order of unrelated broadcasts.

### 35.9. Contract test data, secrets, and deterministic execution

- Use synthetic credentials and scrub secrets from recorded interactions, failure output, and snapshots.
- Match only meaningful request attributes; avoid permissive stubs that accept every host/path.
- Disable outbound network access in the test environment unless a test explicitly opts into a controlled local service.
- Freeze or inject time for signature windows, expiry, and retry schedules.
- Make correlation/request IDs deterministic where they are part of the assertion; otherwise assert presence/format rather than a hard-coded random value.
- Ensure tests fail when an unexpected request occurs, not only when an expected request is missing.
- Keep protocol fixtures representative and versioned; add regression fixtures for real defects after removing sensitive data.

### 35.10. RSpec review checklist

- [ ] The test names the protected contract and its layer.
- [ ] The actual Rails endpoint is exercised for transport-specific behavior.
- [ ] JSON and GraphQL assertions cover both successful and failure paths.
- [ ] External HTTP calls are isolated, strictly matched, and never reach production.
- [ ] Retry, timeout, and rate-limit tests use deterministic time/sleep controls.
- [ ] Webhook tests cover authenticity, replay, duplicates, and tenant isolation.
- [ ] WebSocket tests cover connection and subscription authorization.
- [ ] Contract fixtures/cassettes contain no secrets or personal data.
- [ ] Compatibility tests protect documented promises without freezing incidental implementation details.

### References

- [Rails Testing Guide — JSON requests and integration tests](https://guides.rubyonrails.org/testing.html)
- [ActionDispatch::IntegrationTest API](https://api.rubyonrails.org/classes/ActionDispatch/IntegrationTest.html)
- [GraphQL-Ruby — Integration Tests](https://graphql-ruby.org/guides/testing/integration_tests.html)
- [VCR](https://github.com/vcr/vcr)
- [WebMock](https://github.com/bblimke/webmock)
- [OWASP Webhook Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Webhook_Security_Cheat_Sheet.html)
- [Rails Action Cable Testing](https://guides.rubyonrails.org/testing.html#testing-action-cable)

## 36. Time, time zones, scheduling, and cache-expiration testing

Time-dependent behavior is a hidden input. Make it deterministic by controlling the clock, asserting boundaries explicitly, and testing the application-time-zone contract rather than the machine's local clock. Prefer Rails' `ActiveSupport::Testing::TimeHelpers` (`travel_to`, `travel`, `freeze_time`, and `travel_back`) when available in the installed Rails version. The module also defines `after_teardown` for Rails test-case lifecycle integration; do not assume a plain RSpec example invokes that callback. Prefer block forms in RSpec, or register an explicit RSpec cleanup hook when non-block usage is unavoidable.

### 36.1 Freeze time at meaningful boundaries

```ruby
RSpec.describe Trial do
  include ActiveSupport::Testing::TimeHelpers

  it "expires at the configured instant" do
    start = Time.zone.parse("2026-01-01 09:00:00")
    travel_to(start) do
      trial = described_class.create!(started_at: Time.current, duration: 7.days)

      travel 7.days do
        expect(trial.reload).to be_expired
      end
    end
  end
end
```

Prefer `Time.current` and `Date.current` for Rails application-time-zone semantics. Use `Time.now`/`Date.today` only when the system-clock contract itself is what the code must honor. Avoid `sleep`; advance the clock instead. Be explicit about inclusive/exclusive expiry (`<` versus `<=`) and test one instant before, exactly at, and one instant after the boundary.

### 36.2 Time zones, daylight-saving transitions, and calendar arithmetic

Test instants and local calendar values separately. Cover UTC persistence/serialization, conversion to the configured zone, date boundaries near midnight, daylight-saving gaps/overlaps where relevant, month-end arithmetic, leap days, and business-day rules. Construct values with `Time.zone.local` or `Time.zone.parse`; do not rely on the CI host's `TZ` setting. Assert both the instant and the rendered local representation when both are contractual.

### 36.3 Scheduled jobs, reminders, and recurring work

Test the scheduling decision (run time, queue, arguments, and idempotency key) independently from job execution. For recurring work, cover missed intervals, duplicate scheduler triggers, daylight-saving changes, month-end behavior, and catch-up policy. Assert that a job is not enqueued before its due boundary and is enqueued at the documented boundary. Execute the job separately to verify its effect; do not make a scheduling spec depend on a real scheduler process.

### 36.4 Cache expiry and time-based invalidation

Use a deterministic clock and the application's real cache interface. Cover cache hit before expiry, miss/refresh after expiry, explicit invalidation after writes, key versioning, tenant/user scoping, and stale-data policy. Assert externally visible values and cache interaction only where cache behavior is itself a requirement. Avoid asserting framework-internal cache entry structures.

### 36.5 Token, session, and credential expiry

Cover validity immediately before expiry, expiry at the exact boundary, expiry after boundary, revoked-before-expiry credentials, refresh behavior, and one-time-use tokens. Verify authorization through requests or the public verifier interface; do not merely assert a private timestamp comparison. Keep clock control local to the example and ensure cleanup restores the real clock.

### 36.6 Precision, database adapters, and serialization

Database adapters may round or truncate fractional seconds differently. Use explicit precision when it is part of the contract, and test the supported adapter(s). Rails time helpers default microseconds to zero unless `with_usec: true`; retain that default for ordinary tests unless fractional precision is required. Compare normalized instants or documented serialized formats rather than environment-dependent string output.

### 36.7 RSpec review checklist

- [ ] Time is frozen/travelled to a named, deterministic instant.
- [ ] Boundary cases cover before/at/after expiry or due time.
- [ ] Application-zone and UTC behavior are distinguished.
- [ ] DST, leap-day, month-end, and calendar rules are covered when relevant.
- [ ] No `sleep` or wall-clock race is used to advance time.
- [ ] Cache expiry/invalidation and scheduled-job decisions are tested at public boundaries.
- [ ] Time stubs are scoped and restored; examples do not leak clock state.
- [ ] Precision assumptions match the supported database adapters.

**References:** [ActiveSupport::Testing::TimeHelpers](https://api.rubyonrails.org/classes/ActiveSupport/Testing/TimeHelpers.html), [Rails Time Zone API](https://api.rubyonrails.org/classes/ActiveSupport/TimeZone.html), [Rails Caching Guide](https://guides.rubyonrails.org/caching_with_rails.html).

## 37. Observability and operational-behavior testing

Observability tests verify that important behavior is diagnosable without coupling the suite to a vendor dashboard or brittle log formatting. Test the contract your application owns: event names, structured fields, severity, correlation, redaction, metric semantics, trace propagation, error-reporting policy, audit durability, and health-check meaning.

### 37.1 Structured logging contracts

- Prefer structured attributes over assertions against an entire rendered log line.
- Assert stable fields such as event name, severity, request/job correlation ID, and safe domain identifiers.
- Verify secrets, credentials, authorization headers, session tokens, payment data, and sensitive personal data are absent or redacted.
- Test exception class and safe error code separately from unstable backtrace/message formatting.
- Use an isolated logger or in-memory IO; restore global logger configuration in `ensure`/RSpec cleanup.
- Do not assert incidental framework log noise or exact timestamps unless formatting is the behavior under test.

```ruby
require "stringio"

RSpec.describe PaymentLogger do
  it 'emits a safe structured failure event' do
    io = StringIO.new
    logger = ActiveSupport::Logger.new(io)
    described_class.new(logger: logger).failed(payment_id: 'pay_123', token: 'secret')

    output = io.string
    expect(output).to include('payment.failed', 'pay_123')
    expect(output).not_to include('secret')
  end
end
```

Adapt the parser/assertions to the application's actual JSON logger. Do not assume Rails' default logger emits JSON.

### 37.2 Active Support Notifications and custom instrumentation

- Subscribe to exact event names or narrow patterns; unsubscribe after each example.
- Assert event name, payload contract, and that instrumentation runs on success and failure paths as designed.
- Prefer `ActiveSupport::Notifications.subscribed` for scoped subscriptions where supported by the locked Rails version.
- Avoid asserting wall-clock duration exactly. For duration metrics, use monotonic timing and assert broad bounds only when necessary.
- Ensure subscriber exceptions do not accidentally mask the application behavior unless that failure policy is intentional.

```ruby
RSpec.describe 'invoice instrumentation' do
  it 'publishes the invoice identifier' do
    events = []
    subscriber = ->(*args) { events << ActiveSupport::Notifications::Event.new(*args) }

    ActiveSupport::Notifications.subscribed(subscriber, 'invoice.issue') do
      InvoiceIssuer.new.call(invoice_id: 42)
    end

    expect(events.map(&:name)).to eq(['invoice.issue'])
    expect(events.first.payload).to include(invoice_id: 42)
  end
end
```

### 37.3 Metrics and tracing contracts

- Test metric type and meaning: counter increments, gauge updates, histogram observations, and labels/tags.
- Assert bounded cardinality: never use raw user IDs, emails, request paths with arbitrary IDs, or exception messages as metric labels.
- Verify success/failure paths and ensure retries do not double-count unless each attempt is intentionally counted.
- Test trace/correlation propagation across controller → service → job and outbound HTTP boundaries using injected test propagators or adapters.
- Avoid asserting generated trace IDs; assert presence, continuity, and parent/child relationship.
- Keep vendor SDKs behind adapters and test the adapter contract independently from vendor integration.

### 37.4 Error reporting and exception policy

- Test whether an error is reported, its handled/unhandled status, severity, source, and safe context.
- Distinguish reporting from swallowing or re-raising: verify the caller-visible result/exception independently.
- Verify expected client errors are not reported as unexpected server failures where the application's policy excludes them.
- Ensure duplicate reporting is avoided when an exception crosses multiple layers.
- Test subscriber registration and cleanup without leaking global subscribers between examples.

```ruby
RSpec.describe ErrorSubscriber do
  it 'forwards safe context and severity' do
    error = RuntimeError.new('provider unavailable')
    reporter = instance_double(ErrorBackend, report: true)
    subscriber = described_class.new(reporter: reporter)

    subscriber.report(error, handled: false, severity: :error,
                      context: { request_id: 'req-1' }, source: 'billing')

    expect(reporter).to have_received(:report).with(
      error,
      handled: false,
      severity: :error,
      context: hash_including(request_id: 'req-1'),
      source: 'billing'
    )
  end
end
```

### 37.5 Audit events versus diagnostic logs

- Treat audit records as durable domain/security records, not merely log output.
- Test actor, action, target, tenant, outcome, timestamp, and immutable correlation metadata.
- Verify authorization failures and sensitive state changes produce the required audit event.
- Verify ordinary reads or rejected requests do not create misleading success events.
- Assert transaction semantics: if the domain change rolls back, the audit record must follow the explicitly chosen atomicity/outbox policy.
- Test retention/export interfaces at their boundary; do not make unit tests depend on production retention schedules.

### 37.6 Health checks and readiness

- Distinguish liveness (process/application booted) from readiness (dependencies required to serve traffic are usable).
- Test HTTP status, response body minimality, and that sensitive dependency details are not exposed publicly.
- Exercise database/cache/queue dependency failures only for checks that claim to include those dependencies.
- Verify timeout budgets: health endpoints must not hang on an unavailable dependency.
- Test that optional dependencies do not incorrectly mark the service unready.

### 37.7 Operational failure scenarios

Cover logger write failures, metrics backend outages, tracing exporter failures, error-reporting subscriber failures, queue outages, and degraded dependencies. Decide explicitly which failures are fail-open versus fail-closed. Assert that observability failures do not corrupt business transactions or leak sensitive values, and that fallback behavior is bounded and visible.

### 37.8 RSpec observability review checklist

- [ ] Assertions target owned contracts, not vendor UI or incidental log text.
- [ ] Structured fields, severity, correlation, and redaction are verified.
- [ ] Notification subscriptions are scoped and removed.
- [ ] Metrics have bounded labels and correct counting semantics.
- [ ] Trace context propagates without depending on random IDs.
- [ ] Error reporting semantics (handle/record/report) match caller behavior.
- [ ] Audit events have correct actor/tenant/target and transaction semantics.
- [ ] Liveness/readiness behavior and dependency timeouts are explicit.
- [ ] Backend outages have documented fail-open/fail-closed behavior.

### References

- [Active Support Instrumentation Guide](https://guides.rubyonrails.org/active_support_instrumentation.html)
- [ActiveSupport::Notifications API](https://api.rubyonrails.org/classes/ActiveSupport/Notifications.html)
- [Rails Error Reporting Guide](https://guides.rubyonrails.org/error_reporting.html)
- [ActiveSupport::LogSubscriber API](https://api.rubyonrails.org/classes/ActiveSupport/LogSubscriber.html)
- [Action Controller Advanced Topics — Health Check Endpoint](https://guides.rubyonrails.org/action_controller_advanced_topics.html#built-in-health-check-endpoint)
- [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)

## 38. Test-suite diagnostics, maintainability, and quality signals

This section evaluates whether a test suite provides trustworthy feedback at a sustainable maintenance cost. A green suite is not automatically a good suite: tests can pass while asserting little, encoding private implementation details, hiding failures, or taking too long to run.

### 38.1 Test smells and diagnostic symptoms

Review for duplicated setup, long examples, multiple unrelated behaviors per example, assertion-free examples, broad rescue clauses, order dependencies, random sleeps, global state mutation, hidden network access, and tests whose names do not describe observable behavior. Treat a smell as a prompt to investigate, not an automatic mandate to refactor.

```ruby
RSpec.describe Invoice do
  it "calculates the total and sends a receipt and updates the account" do
    # Several independently failing behaviors belong in focused examples.
    invoice = create(:invoice, subtotal_cents: 1_000, tax_cents: 100)
    invoice.finalize!
    expect(invoice.total_cents).to eq(1_100)
  end
end
```

Prefer examples with one coherent behavioral reason to fail. Split independent outcomes while retaining shared context only when it clarifies the scenario.

### 38.2 Assertion quality and meaningful failure messages

Assert externally meaningful outcomes, not merely that execution completed. Prefer exact values, state transitions, persisted effects, emitted messages, and explicit error contracts. Avoid tautologies, assertions against the same calculation used by production code, and broad predicates that allow incorrect states.

```ruby
RSpec.describe Price do
  it "rounds half-up to two decimal places" do
    expect(described_class.new("12.345").to_s).to eq("12.35")
  end
end
```

Use custom matchers only when they make repeated domain assertions clearer and produce useful failure output. Avoid matcher abstractions that conceal the actual contract.

### 38.3 Mocking discipline and interaction coupling

Use real collaborators when they are fast and deterministic. Double volatile or expensive boundaries, not every object in the call graph. Verify important collaboration contracts, but do not assert incidental call order, private helper calls, or implementation choreography unless ordering is itself the requirement (for example, authorization before a destructive operation).

```ruby
RSpec.describe PaymentProcessor do
  it "returns the gateway result" do
    gateway = instance_double(PaymentGateway, charge: :accepted)
    result = described_class.new(gateway: gateway).call(order: build(:order))
    expect(result).to eq(:accepted)
  end
end
```

### 38.4 Coverage interpretation and gap analysis

Line and branch coverage are diagnostic signals, not proof of correctness. A line can execute without its result being checked; a branch can execute without the boundary values being tested. Review uncovered code for meaningful risk, and review highly covered code for weak assertions. Prioritize authorization, money movement, state transitions, error paths, concurrency boundaries, and data-integrity rules over chasing a universal percentage.

### 38.5 Mutation testing and mutation-score interpretation

Mutation testing asks whether tests detect small behavioral changes. A surviving mutant can indicate missing assertions, an untested branch, equivalent behavior, or a mutation-tool limitation. Classify survivors; do not blindly optimize a score. Run mutation testing on bounded, high-value units and keep baseline/configuration stable.

```ruby
# Example property of a domain method: a meaningful changed result must be detected.
expect(calculator.total(items)).to eq(expected_total)
```

When reviewing a mutation report, record the mutated expression, whether the mutant is equivalent, the test expected to kill it, and the smallest missing behavioral example.

### 38.6 Shared setup, helper abstractions, and hidden coupling

Keep setup close to the examples that need it. Extract shared contexts only for stable, named scenarios. Avoid global `before` hooks that create unrelated records, shared mutable objects, and helper methods that hide significant behavior. Prefer explicit arguments and small builders over magical setup.

### 38.7 Failure diagnostics and reproducibility

A useful failure report identifies the behavior, expected and actual values, relevant identifiers, and the minimal reproduction command. Preserve random seeds and captured diagnostics for order-dependent failures. Do not make tests pass by adding arbitrary sleeps, broad retries, or blanket exception handling. Fix the synchronization or isolation defect.

### 38.8 Suite runtime, selection, and performance budgets

Track runtime by layer and identify slow examples with profiling rather than guessing. Keep unit tests fast; reserve browser, database-heavy, and external-contract checks for the appropriate suite. Use focused selection during development, but require the relevant full suite in CI. Avoid brittle wall-clock thresholds on shared runners; use stable budgets and trend analysis.

### 38.9 Quarantine policy and flaky-test governance

A quarantined test must have an owner, issue, reason, expiry/review date, and a defined signal that remains visible. Quarantine must not silently remove critical coverage or become permanent. Reproduce with the recorded seed/environment, identify shared state or timing assumptions, and restore the test after the cause is fixed.

### 38.10 RSpec quality review checklist

- Does each example describe an observable behavior and fail for a meaningful regression?
- Are expectations precise and independent of production implementation details?
- Are doubles verifying and limited to genuine boundaries?
- Are shared contexts and hooks explicit, minimal, and order-independent?
- Are coverage gaps and surviving mutants classified by risk?
- Can a failure be reproduced from its seed and focused command?
- Are slow and flaky examples visible, owned, and actively managed?

## 39. Advanced concurrency, parallel execution, and race-condition testing

Concurrency tests must establish a specific interleaving and assert an externally meaningful invariant. A test that merely starts several threads and hopes a race occurs is probabilistic, slow, and difficult to diagnose. Prefer deterministic coordination, bounded waits, explicit cleanup, and the same runtime/database/cache adapter used in production.

### 39.1 Define the concurrency contract first

For each concurrent operation, identify:

- The shared resource: Ruby object, database row, unique key, file, cache entry, queue, or external API operation.
- The invariant: no lost update, at-most-once effect, no oversell, monotonic state transition, tenant isolation, or consistent result.
- The serialization boundary: mutex, database constraint, row lock, optimistic lock, advisory lock, or idempotency key.
- The expected conflict behavior: block, retry, reject, return the existing result, or raise a documented error.
- The observable evidence: final persisted state, returned responses, emitted jobs/events, and side-effect count.

Do not assert a particular thread scheduling order unless that order is deliberately controlled. Avoid testing private synchronization implementation when the public contract can prove correctness.

### 39.2 Coordinate threads deterministically

Use `Queue`, `Mutex`, and condition variables as coordination primitives. Avoid arbitrary `sleep` calls as synchronization: elapsed time does not prove that a worker reached a particular state. Every wait should have a timeout so a broken test fails rather than hanging the suite.

```ruby
require "timeout"

RSpec.describe 'concurrent operation' do
  it 'allows both workers to reach the critical section before release' do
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
      reached = 2.times.map do
        Timeout.timeout(2) { ready.pop }
      end
      expect(reached).to contain_exactly(0, 1)

      2.times { release << true }
      values = 2.times.map { Timeout.timeout(2) { results.pop } }
      workers.each(&:value) # surface exceptions raised inside worker threads
      expect(values).to contain_exactly(0, 2)
    ensure
      workers.each { |worker| worker.kill if worker.alive? }
      workers.each(&:join)
    end
  end
end
```

Require `timeout` explicitly when using `Timeout`. Ensure worker exceptions are surfaced to the example (for example, collect them in a result queue or use `Thread#value` after releasing all workers). Do not silently discard exceptions raised inside threads. The example above illustrates a barrier-like arrangement; production tests should also guarantee that blocked workers are released during cleanup.

### 39.3 Test shared mutable state and thread safety

Exercise the public operation from multiple threads and verify the invariant, not merely that no exception occurred. A useful regression test starts workers behind a barrier, performs concurrent increments/claims, joins them, and checks the final count or ownership state. Include a control case where the same operation is sequential if it clarifies expected semantics.

Do not assume the Ruby implementation, GVL, or a particular runtime makes compound read-modify-write operations safe. Test on the runtime and deployment mode that matter. Keep thread-safety guarantees explicit for service objects, memoized state, caches, registries, and singleton collaborators.

For a mutex-protected unit, test the externally visible invariant and avoid asserting that a specific mutex method was called. A test that only expects `Mutex#synchronize` to receive a message is coupled to implementation and cannot prove correctness.

### 39.4 Database concurrency: locks, constraints, and isolation

Test database guarantees using separate database connections and independently executing transactions. A single connection shared by threads does not reproduce independent transaction behavior. Be aware that transactional fixtures/wrappers can hide uncommitted data from other connections or prevent realistic lock behavior; use committed setup data and an explicit cleanup strategy for these integration tests.

Cover the relevant persistence contract:

- **Pessimistic locking:** concurrent updates to one row serialize or fail according to the adapter and lock strategy. Assert the final invariant and documented conflict behavior.
- **Optimistic locking:** stale updates are rejected (commonly with `ActiveRecord::StaleObjectError` when `lock_version` is configured) and the caller handles the conflict safely.
- **Unique constraints:** two concurrent creators cannot both persist the same supposedly unique business key. Assert the database constraint is the final authority, not only a model-level validation.
- **Isolation anomalies:** test lost updates, duplicate claims, or inconsistent reads only when the application depends on a specific isolation guarantee. Adapter behavior differs; do not write adapter-agnostic expectations for database-specific locking semantics.
- **Lock timeout/deadlock:** assert bounded failure and retry policy where configured. Do not rely on timing-sensitive assertions for exact lock duration.

Use the actual production database engine for behavior that depends on row locks, isolation levels, or constraint semantics. SQLite-based tests are not evidence that PostgreSQL or MySQL concurrency behavior is correct.

### 39.5 Parallel test-worker isolation

Parallel execution is a resource-isolation problem, not just a test-runner option. Verify each worker has an independent namespace for every mutable external resource it touches:

- Database/schema and migration state.
- Redis/cache keys and namespaces.
- Temporary directories and uploaded files.
- Local TCP ports and test servers.
- Queues, job backends, and scheduled-job state.
- Object-storage buckets/prefixes and generated artifacts.
- External-service stubs, recordings, and test accounts.

Use the worker identifier supplied by the runner to derive deterministic namespaces. Never let workers share a destructive cleanup target. Add a parallel CI lane that runs representative integration tests with more than one worker; a serial green build does not prove isolation.

For Rails' built-in parallel testing, follow the hooks and worker database behavior supported by the Rails version in the application's bundle. For `parallel_tests`, verify its database creation, migration, and partitioning configuration independently. Do not mix assumptions from the two runners.

### 39.6 Concurrent requests, idempotency, and background jobs

Test duplicate requests arriving concurrently with the same idempotency key. Assert that the business effect occurs once and that responses follow the documented replay contract. The test should verify the database uniqueness/claim boundary and persisted result, not just that a controller method was called once.

For job processing, cover duplicate delivery, simultaneous execution, retry after partial failure, and two workers claiming the same logical work. Assert idempotent state transitions and side-effect counts. Test the actual queue adapter separately when its delivery/locking guarantees matter; the Rails test adapter does not prove production queue semantics.

### 39.7 Deadlocks, lock ordering, and retry behavior

Where multiple rows/resources are locked, define and consistently apply a global lock order. Test the application's bounded retry policy for recognized transient database errors and ensure retries do not duplicate external side effects. Do not make a test manufacture a deadlock through uncontrolled scheduling; use explicit coordination and a real database integration environment if deadlock behavior itself is the subject.

A retry test should establish that: (1) the transient failure is classified correctly, (2) retry count is bounded, (3) backoff is controlled or stubbed without sleeping, (4) the operation is safe to retry, and (5) permanent errors are not retried.

### 39.8 Stress, soak, and load tests versus ordinary specs

Keep deterministic correctness tests in the normal suite. Put high-volume stress, soak, and load tests in a separately selected suite or performance environment. Define workload, duration, concurrency, warm-up, resource limits, and success criteria before running them. Track throughput, latency percentiles, error rate, resource growth, and queue lag where relevant.

Avoid brittle CI assertions such as “must finish in exactly 100 ms.” Prefer broad regression budgets with controlled environments and trend reporting. A stress test that passes once is not a proof of race freedom; combine it with deterministic invariant tests and production observability.

### 39.9 Diagnose intermittent concurrency failures

Record enough context to reproduce a failure: random seed, worker/process ID, runtime version, database adapter/version, relevant transaction or job identifiers, input identifiers, and the invariant that failed. Preserve logs from all workers, not only the process that reports the final failure.

When a failure is intermittent:

1. Reduce the case to the smallest shared resource and invariant.
2. Replace timing guesses with explicit coordination points.
3. Run the test repeatedly in isolation and under parallel execution.
4. Confirm that test cleanup does not erase evidence or interfere with other workers.
5. Reproduce on the production database/runtime before changing locking or retry behavior.
6. Keep a regression test that fails for the original defect and passes for the fix.

### 39.10 RSpec concurrency review checklist

- [ ] The test states a business invariant and a defined conflict/replay outcome.
- [ ] Threads/processes are coordinated without arbitrary sleeps.
- [ ] Every wait is bounded; worker exceptions are propagated.
- [ ] Cleanup releases and joins workers even after assertion failure.
- [ ] Database tests use independent connections where required.
- [ ] Transactional fixtures are not masking cross-connection visibility or locks.
- [ ] Adapter-specific behavior is tested against the production database engine.
- [ ] Parallel workers cannot collide on DB, cache, files, ports, queues, or external state.
- [ ] Duplicate requests/jobs prove idempotency at the persistence boundary.
- [ ] Stress/load tests are separated from deterministic correctness specs.
- [ ] Failure reports include seed, worker, runtime, adapter, and relevant identifiers.

## 40. Distributed-systems and cross-component integration testing

Distributed behavior is not proved by testing each class in isolation. A reliable integration suite verifies the contract across the boundaries that can fail independently: database commits, message publication, job delivery, external HTTP calls, caches, and consumer processing. Keep these tests deterministic and local where possible; reserve real multi-process, broker, and network failure experiments for dedicated integration or resilience environments.

### 40.1 Model the workflow and its consistency contract

Before writing examples, map the write path and identify the authoritative state at each step. For example: request → database transaction → outbox record → publisher → broker → consumer → downstream state. Define what is synchronous, what is eventually consistent, and what the caller is promised when an intermediate component is unavailable.

Specify invariants such as:

- A committed business change has a durable event to publish.
- An event is not published for a rolled-back transaction.
- Duplicate delivery does not duplicate the business effect.
- A consumer can safely retry after a crash between persistence and acknowledgement.
- A stale or out-of-order event cannot move state backwards.
- A timeout does not imply that the remote operation definitely failed.

Assert observable state and externally visible messages. Avoid asserting private call order unless ordering itself is a documented contract.

### 40.2 Test the transactional outbox boundary

An outbox test should prove atomicity between the business write and the durable event record. It should not require a live broker to prove the database transaction contract.

```ruby
RSpec.describe TransferService do
  let(:source) { create(:account) }
  let(:destination) { create(:account) }

  describe '#call' do
    it 'persists the transfer and its event in the same transaction' do
      expect {
        described_class.new(from: source, to: destination, amount: 25).call
      }.to change(Transfer, :count).by(1)
        .and change(OutboxEvent, :count).by(1)

      event = OutboxEvent.order(:created_at).last
      expect(event.event_type).to eq('transfer.completed')
      expect(event.payload).to include('transfer_id' => Transfer.last.id)
    end

    it 'rolls back the transfer when its outbox event cannot be persisted' do
      transfer_count = Transfer.count
      event_count = OutboxEvent.count
      invalid_event = OutboxEvent.new
      allow(OutboxEvent).to receive(:create!).and_raise(
        ActiveRecord::RecordInvalid.new(invalid_event)
      )

      expect {
        described_class.new(from: source, to: destination, amount: 25).call
      }.to raise_error(ActiveRecord::RecordInvalid)

      expect(Transfer.count).to eq(transfer_count)
      expect(OutboxEvent.count).to eq(event_count)
    end
  end
end
```

The example defines minimal source/destination accounts so the service has concrete collaborators. Adapt those factories to the domain's account invariants. Adapt the failure injection to a real transaction failure in at least one integration test. A stubbed exception alone does not prove database rollback semantics. Test the publisher separately: pending records are claimed safely, published records are marked only after the broker confirms acceptance, and transient failures remain retryable. If multiple publisher processes may run, verify claim/lease behavior against the actual database adapter.

### 40.3 Verify inbox deduplication and idempotent consumers

A consumer should treat delivery as at-least-once unless the transport explicitly guarantees otherwise. Test the same event more than once and assert one business effect, not merely one invocation.

```ruby
RSpec.describe ProcessPaymentEvent do
  it 'applies a delivery once when the same event is received again' do
    event = build(:payment_event, event_id: 'evt-123')

    expect { 2.times { described_class.new.call(event) } }
      .to change(Payment, :count).by(1)

    expect(InboxMessage.where(event_id: 'evt-123')).to exist
  end
end
```

Exercise the important crash windows: before the consumer transaction commits; after the business state commits but before acknowledgement; and after an inbox record is created. The business update and deduplication marker generally need one atomic persistence boundary. Verify uniqueness at the database level, because application-level `find`-then-`create` checks race under concurrent delivery.

### 40.4 Test eventual consistency without arbitrary sleeps

Do not use `sleep(1)` and hope a background worker has completed. Prefer a synchronous test adapter when the contract is enqueueing, explicit worker invocation when the contract is processing, and bounded polling only when exercising a genuinely asynchronous boundary. Poll a meaningful condition with a monotonic deadline and a short interval; fail with the last observed state.

```ruby
require "timeout"

def wait_until(timeout: 2, interval: 0.01)
  unless timeout.is_a?(Numeric) && timeout.real? && timeout.finite? && timeout >= 0
    raise ArgumentError, "timeout must be a finite non-negative number"
  end

  unless interval.is_a?(Numeric) && interval.real? && interval.finite? && interval.positive?
    raise ArgumentError, "interval must be a finite positive number"
  end

  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout

  loop do
    value = yield
    return value if value

    remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
    raise Timeout::Error, "condition was not met before timeout" if remaining <= 0

    sleep([interval, remaining].min)
  end
end
```

Keep polling helpers local to integration tests and include diagnostic state in timeout failures. Do not turn eventual consistency into a vague assertion that “it eventually works”; define the maximum application-level wait or retry contract where one exists.

### 40.5 Exercise retry, backoff, and failure classification

Test retry policy using controlled failures, not real delays. Verify which errors are retryable, maximum attempts, backoff calculation, jitter bounds, dead-letter behavior, and terminal failure reporting. Freeze or inject the clock/random source where the implementation supports it. Ensure tests do not sleep through production backoff intervals.

Distinguish a definite rejection from an ambiguous timeout. For an ambiguous timeout, retry only with an idempotency key or a reconciliation strategy. Assert that retries preserve the original operation identity and do not create duplicate charges, transfers, notifications, or records.

### 40.6 Test service boundaries and contract drift

For HTTP or RPC boundaries, verify request method/path, authentication, content type, schema, timeout policy, and interpretation of success/error responses. Use a local fake server or established HTTP stubbing library for deterministic component tests; add provider verification or a controlled test environment for shared contracts. Do not make the unit suite depend on a third-party sandbox's availability.

Test both directions of compatibility: consumers tolerate additive optional fields where promised, and providers preserve required fields/status semantics. Reject malformed payloads, unsupported versions, invalid signatures, and oversized inputs at the boundary. Never log credentials or full sensitive payloads in failure output.

### 40.7 Test distributed locks and leases as contracts

If a workflow uses a distributed lock, test ownership, expiry, renewal, release, and behavior after owner failure. A lock lease can expire while the original worker is still running; verify fencing tokens or version checks prevent a stale owner from overwriting newer work. Avoid tests that only assert that a lock method was called.

Use the actual lock backend for a focused integration suite. In-memory fakes cannot establish Redis/database atomicity, TTL behavior, or cross-process exclusion. Keep lock TTLs and waits bounded, and ensure cleanup does not release another worker's lock.

### 40.8 Test cache and database consistency boundaries

Verify cache invalidation after commit, not merely after an attempted write. Cover rollback, transaction callbacks, stale reads, cache stampedes, and failures of the cache backend. Assert that the database remains authoritative when cache operations fail. For read-through or write-through caches, test the documented consistency window and key versioning/namespace rules.

For multiple databases or shards, verify routing, transaction limitations, partial failure behavior, and reconciliation. Do not imply that a Rails transaction spanning independent database connections is globally atomic. Test compensation or repair workflows explicitly where distributed atomicity is unavailable.

### 40.9 Failure-injection matrix

At minimum, consider these points for each important workflow:

| Failure point | Expected test evidence |
|---|---|
| Before database commit | No business change and no durable event |
| After commit, before publish | Outbox record remains available for retry |
| Broker accepts, publisher crashes before marking sent | Duplicate publish is safe for consumers |
| Consumer crashes before transaction commit | Delivery can be retried without partial business state |
| Consumer commits, acknowledgement is lost | Redelivery produces no duplicate effect |
| Downstream timeout after remote success | Retry uses stable idempotency identity or reconciliation |
| Lock lease expires during work | Stale worker cannot overwrite newer state |
| Cache unavailable | Authoritative database behavior remains correct |

Do not attempt every combination in every PR. Select cases by business impact and failure likelihood, and maintain a smaller high-value regression suite.

### 40.10 RSpec distributed-integration review checklist

- The workflow's consistency and delivery guarantees are explicit.
- Outbox/business writes share the intended transaction boundary.
- Consumer deduplication is enforced by durable uniqueness, not only an in-memory check.
- Duplicate delivery and acknowledgement-loss windows are covered.
- Async waits are condition-based, bounded, and diagnostic.
- Retry tests avoid real backoff delays and distinguish ambiguous outcomes.
- Contract tests cover schema, authentication, versioning, and error semantics.
- Distributed lock tests use the real backend where backend semantics matter.
- Cache/database and multi-database failure behavior is explicit.
- Failure injection covers the highest-risk crash windows without making the suite combinatorial.

## 41. Advanced test-data engineering and database lifecycle reliability

Test data is part of the test's architecture. A reliable suite makes data ownership, creation, visibility, cleanup, and isolation explicit. Choose the smallest data setup that expresses the behavior under test; avoid building a large object graph when a focused record or direct value is sufficient.

### 41.1 Choose factories, fixtures, builders, and explicit records deliberately

Use factories when tests need varied object graphs, traits, transient attributes, or controlled invalid states. Use fixtures when a stable, named dataset is shared across many tests and its relationships are easy to understand. Use small builder methods for domain-specific setup that would otherwise repeat several meaningful steps. Do not introduce a factory layer that merely renames a one-line record creation.

Keep setup intent visible in the example. Prefer explicit traits such as `:published`, `:with_items`, or `:suspended` over opaque sequences of post-creation mutation. Avoid factories that trigger large callback cascades, network calls, jobs, or unrelated records by default. Make expensive associations opt-in.

```ruby
RSpec.describe Invoice, type: :model do
  let(:customer) { create(:customer) }
  let(:invoice) { create(:invoice, :overdue, customer: customer) }

  it "is overdue for the owning customer" do
    expect(invoice.customer).to eq(customer)
    expect(invoice).to be_overdue
  end
end
```

### 41.2 Treat factory behavior as a contract worth testing

Factories are test infrastructure and can fail independently of application behavior. Add focused checks for important traits, associations, transient attributes, and valid defaults when a factory is widely reused or unusually complex. Keep these checks small; do not duplicate every model validation in a factory spec. Validate that default factories remain valid after schema, validation, or callback changes.

Avoid hidden persistence in factory definitions. Be explicit about `build`, `create`, and `build_stubbed` semantics, and do not assume a stubbed object behaves like a persisted Active Record instance. Use `create` only when database behavior is part of the scenario.

### 41.3 Make test data deterministic without making it unrealistic

Use fixed values for behaviorally significant identifiers, timestamps, amounts, and ordering. Use sequence-generated values only where uniqueness is the requirement. Avoid dependence on global factory sequence state, database row order, current wall-clock time, or random data without a recorded seed. When randomized data is useful, preserve the seed and report it on failure.

Do not use production-like personal data. Prefer synthetic values and dedicated fixtures. Ensure test data cannot accidentally contact real customers, send real messages, or invoke live payment/provider systems. Test credentials and endpoints must be explicitly isolated.

### 41.4 Model tenant and authorization context in the data graph

For multi-tenant applications, create records with explicit tenant ownership and assert both positive access and cross-tenant exclusion. Do not rely on a global current-tenant setting left behind by another example. Include records with similar identifiers in different tenants to expose accidental unscoped lookups. Test setup should make tenant identity obvious at the point of creation.

When tenant context is thread-local, request-scoped, or stored in `Current`, verify it is reset between examples/jobs and after exceptions. Prefer the application's supported context boundary rather than setting internal globals directly.

### 41.5 Understand transactional cleanup and visibility

Transactional fixtures or RSpec transactional examples are efficient for ordinary database tests, but uncommitted data is not necessarily visible to another connection or process. Tests for concurrent workers, external processes, callbacks that run after commit, or separate database connections may require committed setup and a non-transactional cleanup strategy. Select cleanup based on the behavior under test, not by applying one global strategy blindly.

Use truncation/deletion selectively because it is slower and can affect sequences, foreign keys, and parallel workers. Ensure cleanup is scoped to the current test database/schema/worker. Never run destructive cleanup against an environment whose identity has not been verified as a test environment.

### 41.6 Keep database state isolated across parallel workers

Every worker needs a unique database/schema or a supported Rails parallel-testing arrangement. Namespace Redis keys, cache entries, object-storage prefixes, temporary directories, generated files, queue names, and any other shared resource by worker/run identity. Avoid hard-coded ports and globally shared records. Verify teardown cannot delete another worker's data.

A worker-specific database alone is insufficient if tests also share Redis, filesystem paths, external test accounts, or a local service. Include the worker identity in diagnostics so a collision can be traced.

### 41.7 Test reference data and seed behavior separately from ordinary fixtures

Treat roles, permissions, currencies, status catalogs, feature definitions, and other reference data as versioned application behavior. Test the supported bootstrap/seed operation for idempotency: running it twice should not create duplicates or reset user-modified state unless that is the explicit contract. Assert required records and stable natural keys, not incidental primary-key values.

Keep environment-specific seed behavior explicit. Production seeds, development convenience data, and test fixtures have different purposes; do not load a broad development dataset as a hidden prerequisite for a unit test.

### 41.8 Make migration and schema evolution tests targeted

Migration tests should verify the intended data transformation, constraints, defaults, and rollback expectations for migrations where rollback is supported. Use a representative pre-migration schema/data state and assert the resulting state, including nulls, duplicates, large values, and legacy representations where relevant. Avoid relying on the current test schema to represent an old schema version.

Do not run the entire migration history inside every example. Keep migration verification in a dedicated task or isolated database. Confirm the test database schema is current before ordinary tests, and make schema drift fail clearly rather than silently hiding a missing migration.

### 41.9 Use snapshots and large datasets with explicit boundaries

Database snapshots can speed integration setup, but they are opaque artifacts that need versioning, provenance, and compatibility checks. Prefer small generated datasets for ordinary tests. For large data paths, create only enough rows to exercise batching, pagination boundaries, uniqueness, and query plans. Use a dedicated performance/integration suite for production-scale volume rather than making the default suite slow.

When testing batch processing, include boundary sizes: zero rows, one row, exactly one batch, one more than a batch, and a final partial batch. Assert stable ordering when processing depends on it. Avoid tests that require a huge row count merely to prove that a loop works.

### 41.10 Detect test pollution and hidden order dependencies

Run relevant suites in randomized order and reproduce failures using the reported seed. Check for leaked global state, environment variables, time stubs, locale/time-zone changes, feature flags, caches, registered callbacks, background threads, and modified singleton configuration. Cleanup belongs in `ensure`/`around` boundaries so it executes after failures.

A test that passes alone but fails in the suite is evidence of shared state or order dependence. Do not fix it by adding arbitrary sleeps or forcing a preferred order. Identify the leaked resource and restore it explicitly.

### 41.11 RSpec test-data review checklist

- Factory/fixture choice is justified by the data shape and reuse.
- Factory defaults are valid, minimal, and free of unexpected side effects.
- `build`, `create`, and stubbed-object behavior are not conflated.
- Significant values are deterministic; random seeds are captured.
- Tenant ownership and cross-tenant isolation are explicit.
- Transactional cleanup matches connection/process visibility requirements.
- Parallel workers have isolated databases and external resource namespaces.
- Reference-data bootstrap is idempotent and uses stable natural keys.
- Migration tests use representative historical states and isolated databases.
- Large-data tests cover batch boundaries without bloating the default suite.
- Global state and external resources are restored even when an example fails.

## 42. Rails test isolation and lifecycle reliability

This section addresses state that survives longer than the example or test that created it. The objective is not merely to clean up records: it is to restore every mutable boundary to a known baseline, including thread-local state, callbacks, time, environment variables, queues, mail deliveries, caches, and external resources.

### 42.1 Define the isolation boundary explicitly

For each test, identify state by lifetime and owner:

| State | Typical owner | Required restoration |
|---|---|---|
| Database rows | Transaction/test database | Rollback or explicit cleanup; account for multiple connections |
| `Current` attributes | Execution context | Reset in `ensure` or use Rails executor boundaries |
| Time zone and clock | Thread/process | Restore previous zone and time after each example |
| ENV and global configuration | Process | Restore exact previous value, including absence |
| Cache entries | Cache namespace/store | Delete only test-owned keys or use isolated namespace |
| Jobs and mail deliveries | Test adapter/process | Clear before/after and assert the intended enqueue/delivery |
| Stubs and constants | Test process | Scope to example and restore even on exceptions |
| Files and temp directories | Filesystem | Use unique paths and deterministic teardown |

A test MUST NOT depend on cleanup performed by a different test. Cleanup SHOULD be local, exception-safe, and limited to resources owned by the test.

### 42.2 `Current` attributes and execution-context leakage

Test both the intended propagation and the reset boundary. `Current` state is especially dangerous when a request, job, or executor reuses a thread. Assert that a second operation does not inherit the first operation's tenant, user, request ID, or locale.

```ruby
RSpec.describe Current do
  around do |example|
    previous_user = Current.user
    previous_tenant = Current.tenant
    example.run
  ensure
    Current.user = previous_user
    Current.tenant = previous_tenant
  end

  it "does not retain a tenant after the context is reset" do
    Current.set(tenant: create(:tenant)) do
      expect(Current.tenant).to be_present
    end

    expect(Current.tenant).to be_nil
  end
end
```

Prefer the application's supported `Current.reset` or scoped `Current.set` API when available. Do not introduce a test-only reset method that hides missing production cleanup. For request/job boundaries, test the real middleware or Rails executor integration where the leak can occur; a unit test of the attribute holder alone is insufficient.

### 42.3 Callback and exception-path cleanup

Lifecycle hooks must restore state when the example fails halfway through. Prefer `around` for resources with paired setup/teardown and `ensure` for Ruby-level cleanup. Avoid relying on a trailing statement after an expectation because a failing expectation skips it.

```ruby
RSpec.describe "temporary process configuration" do
  around do |example|
    key = "FEATURE_SWITCH"
    existed = ENV.key?(key)
    previous = ENV[key]

    begin
      ENV[key] = "enabled"
      example.run
    ensure
      existed ? ENV[key] = previous : ENV.delete(key)
    end
  end

  it "runs with the feature enabled" do
    expect(ENV.fetch("FEATURE_SWITCH")).to eq("enabled")
  end
end
```

Avoid changing ENV, `$LOAD_PATH`, global registries, or constants in examples unless the behavior under test requires it. If mutation is necessary, restore the exact prior state in an `ensure` path and avoid parallel execution of process-global mutations.

### 42.4 Transactional fixtures and `after_commit`

Transactional tests commonly roll back the outer test transaction. Code that only runs after a real commit may therefore not execute in the same way as it does in production. A test that claims to cover `after_commit` behavior MUST prove that a commit boundary actually occurred.

Use a focused integration test with transaction wrapping disabled only for that example/group when supported by the project's Rails test configuration. Ensure records are cleaned up even if the test fails. Do not globally disable transactional tests merely to make one callback example pass.

```ruby
RSpec.describe Order, type: :model do
  describe "after-commit behavior", :real_commit do
    # The :real_commit strategy disables the outer test transaction for this group.
    it "publishes only after the transaction commits" do
      allow(EventPublisher).to receive(:publish)
      order = nil

      begin
        Order.transaction do
          order = described_class.create!(status: "confirmed")
          expect(EventPublisher).not_to have_received(:publish)
        end

        expect(EventPublisher).to have_received(:publish)
          .with("order.confirmed", order.id).once
      ensure
        order&.delete
      end
    end
  end
end
```

The `:real_commit` metadata above is illustrative, not a built-in RSpec or Rails feature. The suite MUST explicitly map it to a safe cleanup strategy and verify that the test uses a real commit. A spy used with `have_received` must be stubbed in the same example; RSpec clears mocks/stubs after each example. When testing rollback, assert that commit-only side effects are absent.

### 42.5 Time, time zone, and locale restoration

Use Rails time helpers or the project's established clock abstraction. Always scope time travel to an example and verify restoration after exceptions. Test application behavior at boundary instants, but do not let frozen time leak into later examples.

```ruby
RSpec.describe ExpirationPolicy do
  include ActiveSupport::Testing::TimeHelpers

  around do |example|
    travel_to(Time.zone.parse("2026-01-15 10:00:00")) { example.run }
  end

  it "treats the exact expiry instant according to the contract" do
    expect(described_class.expired_at?(2.hours.ago)).to be(true)
  end
end
```

Prefer `travel_to`/`travel_back` from the Rails test helpers over manually stubbing `Time.now`. When changing `Time.zone`, save and restore the previous value. Include DST transitions and date-boundary tests where the domain depends on local calendar time.

### 42.6 Jobs and mail delivery state

Clear test-adapter state before assertions and isolate examples from earlier enqueues or deliveries. Assert the intended job/mail properties rather than merely asserting that the global collection is non-empty.

```ruby
RSpec.describe ReceiptMailer do
  before do
    ActionMailer::Base.deliveries.clear
  end

  after do
    ActionMailer::Base.deliveries.clear
  end

  it "delivers the receipt to the order address" do
    expect {
      described_class.with(order: build(:order)).receipt.deliver_now
    }.to change { ActionMailer::Base.deliveries.size }.by(1)

    expect(ActionMailer::Base.deliveries.last.to).to eq(["buyer@example.test"])
  end
end
```

For Active Job, use the test adapter and the RSpec Rails job matchers supported by the installed version. Clear or scope enqueued/performed jobs deliberately. Do not run assertions against a shared queue while other examples can enqueue concurrently.

### 42.7 Cache isolation and invalidation

A cache test MUST control the cache store and key namespace. Prefer a per-example namespace or unique key containing a stable test identifier. Avoid `Rails.cache.clear` in a shared or parallel test process because it can erase data owned by another example or worker.

Test both positive and negative behavior: a write is visible to the intended reader, invalidation removes stale data, and a different tenant/user cannot observe the cached representation. When testing multi-process caches, use the real backend or a contract-faithful isolated instance; an in-memory store cannot prove distributed invalidation.

### 42.8 Test-environment configuration and process globals

Validate configuration through the same boot path used by the test process. Avoid tests that mutate `Rails.application.config` or global registries and assume the mutation is automatically undone. If the behavior requires configuration changes, isolate it in a subprocess or restore the exact previous value.

Tests that alter environment variables, global time, locale, logger destinations, or process-wide feature flags SHOULD NOT run concurrently in the same process. A subprocess is often safer than complicated global cleanup.

### 42.9 Teardown after partial setup or failure

Teardown must tolerate partial initialization. Initialize cleanup handles to `nil`, register cleanup immediately after resource creation, and make cleanup idempotent. Preserve the original test failure if cleanup also fails; report cleanup failures without silently masking the primary exception.

```ruby
RSpec.describe "temporary resource" do
  around do |example|
    resource = nil
    begin
      resource = create_temporary_resource
      example.run
    ensure
      begin
        resource&.close
      ensure
        resource&.remove
      end
    end
  end
end
```

The cleanup methods above are application-specific placeholders. The nested `ensure` guarantees that `remove` is attempted even if `close` raises. It does not aggregate multiple failures: if setup/example failure and cleanup failure can coincide, use the application's cleanup-error collector to report both without silently discarding teardown errors or masking the primary failure.

### 42.10 Isolation review checklist

- Does each example own and clean up every resource it creates?
- Does cleanup run when setup or the example raises?
- Are `Current`, thread-local values, ENV, time zone, locale, and global configuration restored?
- Does the test genuinely cross a database commit boundary when asserting `after_commit`?
- Are jobs, mail deliveries, caches, and event buffers scoped to the example?
- Can the test run in random order and in the configured parallel mode?
- Does cleanup avoid clearing resources owned by another worker?
- Are process-global mutations isolated or serialized explicitly?
- Are failure paths tested, not only successful teardown?

## 43. Advanced Rails security and authorization testing

Security tests MUST verify access decisions at the boundary where an attacker could exercise them. A controller unit test alone is insufficient when the real contract includes routing, authentication middleware, tenant scoping, serialization, or session state. Prefer request specs for HTTP authorization behavior and focused policy/service specs for decision logic.

### 43.1 Build an explicit authorization matrix

For each sensitive operation, enumerate anonymous, authenticated-but-unprivileged, permitted, revoked, suspended, and cross-tenant actors. Include resource ownership and state transitions where they affect access. Keep the matrix tied to the product's actual policy rather than assuming every application has the same roles.

```ruby
RSpec.describe "Invoices API", type: :request do
  let(:owner) { create(:user) }
  let(:other_user) { create(:user) }
  let(:invoice) { create(:invoice, user: owner) }

  it "does not disclose another user's invoice" do
    sign_in other_user

    get "/api/invoices/#{invoice.id}"

    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include(invoice.number)
  end
end
```

Use the status code required by the API contract; `404` can intentionally conceal resource existence, while `403` communicates that the resource is known but forbidden. Do not assert one universally.

### 43.2 Test policy boundaries and privilege transitions

- Cover each permission's allow and deny path, including combinations of role, ownership, tenant, resource state, and feature flag.
- Test revoked roles, expired memberships, disabled accounts, and stale sessions after privilege changes.
- Verify that authorization is applied to collection queries as well as individual record reads; filtering a detail endpoint does not prove list isolation.
- Assert forbidden mutations leave persisted state unchanged and emit no protected side effects.
- Test administrative bypasses explicitly and narrowly; avoid broad `allow_admin` assumptions.

### 43.3 Prevent IDOR and tenant-boundary regressions

Create records in at least two tenants and exercise read, update, delete, export, search, nested-resource, and bulk endpoints. Use identifiers belonging to another tenant, including valid IDs, UUIDs, slugs, and nested IDs. Assert both response behavior and absence of cross-tenant writes. Ensure background jobs and asynchronous exports retain tenant scope rather than relying on request-local state.

### 43.4 Mass assignment and unsafe parameter paths

Test hostile input for protected attributes such as `role`, `admin`, `account_id`, `tenant_id`, `owner_id`, and workflow state. Verify the persisted record and downstream effects, not merely the response shape. Include nested attributes, bulk updates, JSON APIs, and alternate endpoints that mutate the same model. A permitted parameter list in one controller does not prove all write paths are safe.

### 43.5 Sensitive-data exposure

Check response bodies, headers, rendered error pages, logs, audit events, and serialized job arguments for secrets and personal data. Prefer assertions against a small set of known sensitive values and stable output contracts; avoid brittle full-response snapshots. Ensure authorization failures do not reveal tokens, password-reset values, private attributes, or cross-tenant identifiers.

### 43.6 Authentication and session lifecycle

Test login/logout, session rotation after authentication, invalidation after logout, password-reset and invitation token expiry/reuse, account lockout policy, and revocation after credential changes. For cookie-backed sessions, assert relevant security attributes through the actual response contract. Do not inspect framework internals when an observable cookie/header assertion is available.

### 43.7 Rate limits, abuse controls, and security headers

Exercise threshold, just-below, and just-above cases with controlled clocks or isolated counters. Verify identity/IP keying and ensure one tenant or user cannot exhaust another's quota unless that is the intended policy. Assert configured security headers at the HTTP boundary. Avoid sleep-based rate-limit tests; inject or freeze time and isolate cache state.

### 43.8 Authorization caching and stale decisions

When permissions are cached, test cache population, invalidation after role/membership changes, tenant-aware cache keys, expiry, and behavior when the cache is unavailable. Include a regression proving a revoked permission is not honored from stale cache. Do not make tests depend on a particular cache implementation unless that implementation is part of the contract.

### 43.9 Security regression review checklist

- [ ] Anonymous and authenticated denial paths are covered.
- [ ] Collection and detail endpoints enforce equivalent tenant boundaries.
- [ ] Nested, bulk, export, and background-job paths preserve authorization context.
- [ ] Forbidden mutations persist no changes and trigger no side effects.
- [ ] Protected attributes cannot be modified through alternate parameter paths.
- [ ] Token/session expiry, revocation, and reuse behavior is covered.
- [ ] Sensitive values are absent from responses and diagnostics.
- [ ] Permission-cache invalidation is tested where applicable.
- [ ] Tests use isolated data and do not rely on production-like secrets.

## 44. Advanced authentication, identity, and cryptographic boundary testing

Authentication tests must establish who the caller is; authorization tests establish what that identity may do. Keep those contracts distinct. A successful login must not imply access to every resource, and a valid token must not imply that its claims are current or sufficient.

### 44.1 Build an authentication state-transition matrix

Cover the lifecycle rather than only the happy-path login:

| State | Expected contract |
|---|---|
| No credential | Reject protected operation; do not create an authenticated session |
| Malformed credential | Reject safely; do not disclose parser or key details |
| Valid, active credential | Resolve the intended subject and permitted claims |
| Expired credential | Reject even if its signature is valid |
| Revoked credential | Reject according to the revocation contract |
| Wrong issuer or audience | Reject; never accept a token minted for another service |
| Not-yet-valid credential | Reject when `nbf` is in the future, allowing only documented clock skew |
| Rotated signing key | Accept according to the configured key-overlap policy |
| Identity provider unavailable | Follow an explicit fail-closed or documented degraded-mode policy |

Use parameterized examples for stable input matrices, but keep distinct security reasons visible in test names. Do not collapse all failures into a single opaque example if doing so hides which invariant regressed.

```ruby
RSpec.describe Api::Authentication do
  subject(:result) { described_class.call(authorization: header) }

  context "without a credential" do
    let(:header) { nil }

    it "does not authenticate the request" do
      expect(result).to be_unauthenticated
    end
  end

  context "with a malformed bearer credential" do
    let(:header) { "Bearer not-a-valid-token" }

    it "rejects the credential without exposing parser details" do
      expect(result).to be_unauthenticated
      expect(result.error_code).to eq(:invalid_credential)
      expect(result.error_message).not_to include("JWT::")
    end
  end
end
```

The matcher and result object above are application contracts, not built-in RSpec APIs. Assert externally observable behavior and stable error categories, not internal decoder exceptions.

### 44.2 JWT validation: verify every security-relevant claim

A JWT is not trustworthy merely because it can be decoded. Tests should verify signature validation and the application's policy for `iss`, `aud`, `exp`, `nbf`, and any required subject or tenant claims. Reject algorithm confusion, unsigned tokens, unsupported algorithms, missing required claims, malformed claim types, and tokens signed by an unknown key. Never write tests that treat Base64 decoding as authentication.

Use a fixed test clock and test keys generated specifically for the test environment. Keep private keys out of source control and logs. Include boundary tests immediately before, at, and after expiration, taking the verifier's documented clock tolerance into account. Assert that a token with a correct signature but incorrect audience is still rejected.

### 44.3 Refresh-token rotation and replay

Test refresh-token behavior as a state machine. A successful refresh should invalidate or supersede the previous token according to the product contract. Reusing a consumed refresh token should be rejected; if token-family reuse detection is supported, verify that the family is revoked and that the event is auditable without logging the raw token.

Test concurrent refresh attempts with independent requests and deterministic coordination. Exactly one request should win when the contract requires single-use rotation. Verify database uniqueness/locking behavior at the persistence boundary; a unit test with a stubbed repository cannot prove race resistance.

### 44.4 OAuth 2.0 and OpenID Connect flow boundaries

For authorization-code flows, cover state binding, PKCE verifier/challenge matching, exact redirect URI validation, code expiry, single-use authorization codes, client binding, and rejection of replay. Verify that the callback cannot be completed with a state value from another browser session. Test issuer and audience validation for ID tokens independently of access-token validation.

Do not assert only that the callback redirects. Assert the resulting identity, session state, token storage policy, and absence of credentials in redirect URLs, logs, analytics events, and exception messages. For provider errors and timeouts, verify that partially created local sessions are not left authenticated.

### 44.5 API-key lifecycle and scope enforcement

Test API-key creation, one-time secret disclosure, hashing/storage behavior, scopes, owner/tenant binding, expiry, rotation, revocation, and audit events. After rotation or revocation, test that the old key fails on subsequent requests, including requests routed through caches or multiple application instances where relevant. Ensure list/show endpoints never return the secret after creation.

A key's identifier may be displayed for management, but the secret must not be. Tests should inspect response bodies, headers, logs, and serialized audit payloads for accidental secret exposure.

### 44.6 Password and credential-storage contracts

Avoid testing a specific hash string or depending on a particular salt. Test the security properties exposed by the password interface: correct password verifies, incorrect password does not, changing the password invalidates the old credential, and stored data is not plaintext. Verify that password reset tokens are single-use, expire, are bound to the intended account, and do not authenticate unrelated sessions unless the product explicitly specifies that behavior.

Do not use production credentials or real user data in fixtures. Keep test passwords synthetic and ensure failure output does not print them.

### 44.7 MFA, recovery, and step-up authentication

Cover enrollment confirmation, challenge expiry, replay prevention, attempt limits, recovery-code single use, recovery-code rotation, and removal of an authenticator. Test that sensitive actions require the required assurance level even when the user has an otherwise valid session. Verify that recovery flows do not bypass account ownership checks or tenant boundaries.

For time-based one-time passwords, freeze time and test accepted clock windows at their edges. Avoid embedding real authenticator secrets. Where the implementation uses a third-party provider, test the application contract with deterministic provider responses and retain a smaller integration suite for provider-specific behavior.

### 44.8 Signed webhooks and replay resistance

Test the exact bytes used for signature verification, not a re-serialized JSON object. Include valid signatures, invalid signatures, wrong secrets, malformed timestamps, stale timestamps, and repeated event identifiers. Verify constant-time comparison through the security library's supported API rather than attempting to benchmark timing in a unit test.

A valid signature proves message authenticity under the shared-secret model; it does not by itself prove freshness or uniqueness. Test timestamp tolerance and durable event-id deduplication separately. Ensure failed verification occurs before any business side effect.

### 44.9 Key rotation and key-discovery behavior

Test unknown `kid`, duplicate or malformed key identifiers, unavailable key-discovery endpoints, stale key caches, and rotation overlap. Define how quickly a revoked key stops being accepted and test the cache invalidation contract. Do not make network calls to public identity providers in ordinary unit tests; use a controlled fake key set or local test server.

Never log private keys, shared secrets, bearer tokens, refresh tokens, recovery codes, or full authorization headers. Test redaction at the logging boundary with representative secret values.

### 44.10 Security test layering and evidence

Use three complementary layers:

1. **Unit tests:** claim validation, state transitions, expiry calculations, signature-verification adapter behavior, and error mapping.
2. **Request/integration tests:** middleware, session persistence, database revocation, scopes, tenant binding, and endpoint responses.
3. **Provider/operational tests:** key rotation, identity-provider outages, cache propagation, and deployment configuration using controlled infrastructure.

A passing unit test does not prove that production key material, TLS, provider registration, callback URLs, or reverse-proxy configuration are correct. Keep deployment checks separate and do not copy secrets into test output.

### 44.11 RSpec review checklist

- [ ] Missing, malformed, expired, revoked, wrong-issuer, and wrong-audience credentials are rejected.
- [ ] Signature verification is exercised; tests do not merely decode tokens.
- [ ] Expiry and clock-skew boundaries use a controlled clock.
- [ ] Refresh rotation rejects reuse and handles concurrent refresh according to contract.
- [ ] OAuth state, PKCE, redirect URI, and authorization-code replay are covered.
- [ ] API-key scope, tenant binding, expiry, rotation, and revocation are covered.
- [ ] MFA and recovery paths cannot bypass step-up requirements.
- [ ] Webhook signature, freshness, and event deduplication are tested independently.
- [ ] Secrets are absent from responses, logs, and failure messages.
- [ ] Real adapter/provider behavior is covered by appropriately scoped integration tests.

## 45. File, upload, storage, and data-ingestion testing

File handling crosses several trust boundaries: request parsing, application validation, temporary storage, persistent storage, asynchronous scanning, and later retrieval. Test each boundary and the transitions between them. A successful upload response alone does not prove that the stored object is safe, private, complete, or retrievable.

### 45.1 Multipart request contracts

Exercise valid multipart requests and malformed or incomplete input. Cover missing file parts, empty files, unexpected field names, multiple files where only one is allowed, oversized payloads, invalid encodings, and malformed boundaries. Assert the public response and persisted outcome rather than Rack parser internals.

```ruby
RSpec.describe "POST /documents", type: :request do
  it "rejects a request without the required file" do
    post "/documents", params: { document: { title: "Invoice" } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(Document.count).to eq(0)
  end
end
```

Use small synthetic fixtures. Do not commit real customer files or secrets. Keep size-limit tests bounded; test the configured limit and one value beyond it without allocating huge payloads.

### 45.2 Content validation and file identity

Test extension, declared MIME type, detected content type, and file signature as distinct inputs. A client-provided filename or `Content-Type` header is untrusted metadata. Include mismatches such as a permitted extension with disallowed content, a disallowed extension with benign content, empty content, truncated files, and polyglot-like inputs where the security policy requires detection. Assert that rejection occurs before the object becomes downloadable or publicly addressable.

Avoid brittle assertions against a specific detector's wording. Assert the application-level validation result and that no durable attachment or ingestion record is left behind after rejection.

### 45.3 Filename and path safety

Cover traversal tokens, absolute paths, path separators, Unicode normalization, control characters, reserved names, very long names, and duplicate names. Assert that storage keys are generated independently of untrusted path components and that a user cannot select another tenant's object by manipulating a filename. Never make a test depend on the host operating system accepting a dangerous path.

### 45.4 Active Storage lifecycle and signed URLs

Test attachment presence, replacement, purge, variant/preview authorization, and failed-analysis behavior at the application boundary. For direct uploads, verify that the blob is not treated as trusted merely because a signed upload completed. Cover expired or invalid signed identifiers, content-type/byte-size constraints, unattached-blob cleanup, and tenant/user authorization on subsequent access.

```ruby
RSpec.describe "document attachment", type: :request do
  it "does not expose another user's attachment" do
    sign_in(other_user)

    get rails_blob_path(private_document.file, only_path: true)

    expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
  end
end
```

Prefer testing the application's authorized download endpoint when direct Active Storage routes are intentionally disabled or wrapped. Do not assert that an opaque signed URL is secret forever; test expiry, scope, and authorization policy.

### 45.5 Storage adapter behavior and failures

Use the test service for ordinary model/request tests. Add adapter-level integration tests for the actual production storage provider when behavior depends on provider semantics. Cover upload failure, read failure, timeout, transient retry, permanent rejection, deletion failure, and partial success. Assert cleanup and user-visible state after each failure. Do not silently convert a failed write into a successful attachment record.

Use dependency injection or the adapter's supported test seam to simulate failures. Avoid globally monkey-patching storage internals in examples that may run in parallel.

### 45.6 Streaming and large-file boundaries

Test streaming contracts with bounded IO objects and chunked readers: empty stream, exact boundary, one byte over, interrupted read, and consumer disconnect where relevant. Assert that the implementation does not require a full in-memory copy when streaming is part of the contract. Keep performance assertions out of ordinary unit tests; use dedicated benchmarks or load tests for throughput and memory ceilings.

### 45.7 Malware scanning and quarantine workflows

Test the state machine, not a real malware sample: `pending_scan` → `clean` or `quarantined`, plus scanner timeout/error and retry-exhaustion states. A quarantined object must not be downloadable, previewable, or included in exports. Verify that scan callbacks are idempotent and that stale or duplicate scanner events cannot move a quarantined object back to a trusted state without an explicit rescan policy.

Keep scanner integration tests against a controlled fake or sandbox service. Never place live malware in a normal test suite.

### 45.8 Archive extraction and decompression limits

Test archive entry traversal, absolute paths, symlinks, nested archives, duplicate entries, excessive entry counts, suspicious compression ratios, corrupt archives, and extraction limits. Assert that extracted paths remain inside an isolated temporary root and that failures clean up partial output. Use tiny synthetic archives that represent each boundary; do not build tests that consume excessive disk, CPU, or memory.

### 45.9 CSV, JSON, and XML ingestion

For each format, cover valid input, empty input, malformed syntax, invalid encoding, missing/unknown columns or keys, duplicate records, unexpected nesting, type coercion, and maximum row/depth/size limits. Assert both accepted domain values and rejected-row diagnostics. Do not assume a parser's permissive defaults match the product contract.

### 45.10 Atomicity, partial imports, and duplicate submissions

Specify whether ingestion is all-or-nothing, row-by-row with an error report, or resumable. Test the chosen contract explicitly: failure on a later row, database constraint violation, storage outage, duplicate submission, concurrent duplicate import, and retry after an ambiguous response. Use unique idempotency keys or durable import identifiers where the design requires them. Assert that retries do not duplicate already-committed rows or attachments.

### 45.11 Cleanup and privacy

Verify temporary-file cleanup on success, validation failure, exception, timeout, and process interruption where feasible. Assert that logs and error reports do not contain file contents, credentials, signed URLs, or sensitive filenames. Ensure tenant-scoped cleanup cannot delete another tenant's objects.

### 45.12 RSpec review checklist

- [ ] Multipart parsing and application validation cover malformed, empty, missing, and oversized input.
- [ ] Declared MIME type, extension, and detected content are not treated as equivalent.
- [ ] Dangerous filenames and traversal inputs cannot influence storage paths.
- [ ] Direct-upload completion does not bypass authorization or scanning.
- [ ] Signed URL expiry and resource authorization are tested.
- [ ] Storage-provider failures leave consistent records and cleanup state.
- [ ] Streaming and large-file boundaries use bounded test inputs.
- [ ] Quarantined content cannot be retrieved or processed as trusted.
- [ ] Archive extraction enforces path, count, and resource limits.
- [ ] Import atomicity, partial success, retries, and deduplication match the documented contract.
- [ ] Temporary files and sensitive metadata are cleaned or redacted.

## 46. Advanced Rails API and serialization edge-case testing

API tests should verify the representation that consumers actually receive, not only the Ruby object produced before rendering. Separate domain correctness, serializer behavior, transport behavior, and compatibility guarantees. Prefer request specs for externally observable HTTP contracts and focused serializer specs when the transformation itself has meaningful complexity.

### 46.1 Test the wire representation at the correct boundary

Use request specs to exercise routing, authentication, content negotiation, parameter parsing, rendering, and response headers together. Use serializer/unit specs for focused field-selection and transformation rules. Parse JSON before asserting semantic structure; raw JSON string comparisons are usually brittle because JSON object member order is not a semantic contract.

```ruby
require "json"

RSpec.describe "GET /api/v1/profiles/:id", type: :request do
  it "returns the documented public representation" do
    profile = create(:profile, display_name: "Ada")

    get "/api/v1/profiles/#{profile.id}", headers: { "Accept" => "application/json" }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")

    payload = JSON.parse(response.body)
    expect(payload.fetch("data")).to include(
      "id" => profile.id,
      "display_name" => "Ada"
    )
  end
end
```

Also cover unsupported `Accept` values, missing or incorrect `Content-Type`, empty bodies, malformed JSON, and the application's documented error envelope. Do not assert framework-generated exception text unless it is intentionally part of the public API.

### 46.2 Distinguish absent fields, explicit nulls, and empty values

These are different contracts. An omitted key can mean “not requested” or “not applicable”; a key with JSON `null` can mean “known to be empty”; an empty string, array, or object has yet another meaning. Assert key presence separately from its value. Cover nested objects and collection elements, not only top-level fields.

```ruby
require "json"

RSpec.describe "profile representation", type: :request do
  it "preserves the contract for an explicitly unknown nickname" do
    profile = create(:profile, nickname: nil)

    get "/api/v1/profiles/#{profile.id}"

    payload = JSON.parse(response.body).fetch("data")
    expect(payload).to have_key("nickname")
    expect(payload.fetch("nickname")).to be_nil
  end
end
```

Add a separate example for fields that must be omitted by authorization or sparse-field selection. Do not use `fetch(key, nil)` when the test must distinguish a missing key from a present `null` value.

### 46.3 Decimal precision, large integers, and numeric boundaries

Define whether money and high-precision decimals are JSON strings or JSON numbers. JSON consumers commonly parse numbers into binary floating-point values, so tests should not assume that arbitrary decimal fractions survive a client round trip exactly. For financial values, prefer a documented decimal-string or minor-unit integer contract where appropriate. Cover zero, negative values, scale, rounding boundaries, large values, and values at the domain maximum/minimum.

```ruby
require "bigdecimal"
require "json"

RSpec.describe "GET /api/v1/invoices/:id", type: :request do
  it "preserves the documented decimal representation" do
    invoice = create(:invoice, total: BigDecimal("12345678901234567890.1234"))

    get "/api/v1/invoices/#{invoice.id}"

    payload = JSON.parse(response.body).fetch("data")
    # This API contract deliberately represents decimal money as a string.
    expect(payload.fetch("total")).to eq("12345678901234567890.1234")
  end
end
```

Adapt the expected type and scale to the application's contract. Do not make a test pass by converting a rounded `Float` back to `BigDecimal`; that cannot restore lost precision.

### 46.4 Dates, timestamps, time zones, and precision

Specify whether a field is a calendar date, local date-time, or an instant. For instants, define the timezone representation (commonly UTC), precision, and accepted parsing behavior. Test values around midnight, UTC offset changes, daylight-saving transitions relevant to supported zones, fractional-second precision, and database precision truncation/rounding. Freeze time only when the contract depends on the current clock; otherwise use explicit values.

Avoid comparing timestamps as free-form strings if equivalent offsets are allowed. Parse them and compare instants, while separately asserting the wire-format requirement when one exists.

### 46.5 Unicode, escaping, and invalid encodings

Exercise non-ASCII scripts, combining characters, emoji, right-to-left text, quotes, backslashes, control characters, and long-but-bounded strings. Decide whether the application normalizes Unicode (for example NFC) or preserves the original code-point sequence; test the chosen contract instead of normalizing implicitly in the test. Include malformed byte sequences at the request boundary and assert a controlled client error or documented replacement behavior. Never assume a malformed encoding can be safely represented in JSON.

```ruby
require "rails_helper"
require "json"

RSpec.describe "profile API Unicode handling", type: :request do
  it "round-trips supported Unicode text" do
    label = "Cafe\u0301 東京 🧪"
    post "/api/v1/profiles", params: { profile: { display_name: label } }, as: :json

    expect(response).to have_http_status(:created)
    payload = JSON.parse(response.body)
    expect(payload.dig("data", "display_name")).to eq(label)
  end
end
```

If normalization is required, test both the input normalization rule and the resulting stable representation. Do not conflate visual equivalence with byte-for-byte or code-point equality.

### 46.6 Nested payloads, arrays, and structural limits

Cover empty and deeply nested objects, empty arrays, mixed optional fields, null collection entries, duplicate identifiers, unexpected keys, and arrays at the documented maximum size. Test depth, body-size, and element-count limits without allocating huge payloads. Assert the validation location and stable error code where these are part of the API contract. A parser accepting a document does not mean the application should accept its structure.

### 46.7 Pagination consistency and cursor semantics

For offset pagination, test stable sort order, page boundaries, empty final pages, invalid page/limit values, and maximum page size. For cursor pagination, test cursor round trips, invalid/tampered/expired cursors where applicable, stable tie-breaking, and no duplicate or skipped records across adjacent pages under the documented consistency model. A cursor should encode or reference the complete ordering boundary, not only a non-unique sort value.

When concurrent inserts/deletes are possible, state whether pagination provides snapshot consistency or best-effort traversal. Build tests around that explicit contract; do not require snapshot behavior from an API that does not promise it.

```ruby
require "json"

RSpec.describe "GET /api/v1/events", type: :request do
  it "returns a stable order with a unique tie-breaker" do
    first = create(:event, occurred_at: Time.utc(2026, 1, 1, 10), id: 101)
    second = create(:event, occurred_at: Time.utc(2026, 1, 1, 10), id: 102)

    get "/api/v1/events", params: { limit: 10 }

    ids = JSON.parse(response.body).fetch("data").map { |event| event.fetch("id") }
    expect(ids).to include(first.id, second.id)
    expect(ids.index(first.id)).to be < ids.index(second.id)
  end
end
```

Use the application's documented tie-breaker rather than assuming `id` is always the correct one.

### 46.8 Serializer field selection and association behavior

Test allowlisted fields, excluded internal attributes, nested association shape, conditional attributes, sparse fieldsets, and authorization-dependent output. Verify that an association is absent or represented as documented when it is unloaded, missing, or inaccessible. Include regression cases for accidental exposure of credentials, tokens, internal flags, and tenant identifiers. Where query count matters, use targeted query instrumentation and a stable threshold; avoid pinning tests to incidental SQL text.

For Active Model serialization, test the documented `serializable_hash`/`as_json` contract and any custom attribute-reading behavior separately from controller rendering. Do not infer JSON behavior solely from a Ruby hash assertion.

### 46.9 Schema evolution and backward compatibility

Maintain representative response fixtures or schema contracts for supported API versions. Test additive changes, deprecations, renamed fields, enum expansion, nullability changes, and old-client behavior. An additive field can still break strict clients; decide whether unknown fields are tolerated and test that behavior in consumer/provider contract suites. Keep historical fixtures small, sanitized, and intentionally versioned.

Prefer semantic assertions or schema validation over a snapshot of the entire raw JSON string. If snapshots are used, review every change and ensure volatile identifiers, timestamps, ordering, and secrets are normalized without erasing meaningful differences.

### 46.10 Property-based and round-trip invariants

Where a property-testing library is already installed, generate bounded values for serializers and parsers. Useful invariants include encode/decode preserving supported values, normalization being idempotent, pagination cursors continuing after the last returned item, and invalid inputs never producing a successful partial representation. Bound string length, nesting depth, array count, and execution time. Record the generator seed and minimized counterexample so failures are reproducible. Property tests complement named boundary examples; they do not replace them.

### 46.11 RSpec review checklist

- [ ] Request specs assert the actual response body, media type, status, and documented headers.
- [ ] Assertions distinguish missing keys, JSON `null`, and empty values.
- [ ] Decimal, money, and large-integer representation follows an explicit precision contract.
- [ ] Date, timestamp, timezone, and fractional-second behavior is specified and tested.
- [ ] Unicode, escaping, normalization, and malformed-encoding behavior is covered.
- [ ] Nested payload depth, size, array count, and unknown-key rules are bounded.
- [ ] Pagination has deterministic ordering, unique tie-breaking, and documented consistency semantics.
- [ ] Serializer output does not leak protected or internal fields.
- [ ] Versioned response contracts remain compatible with supported consumers.
- [ ] Generated/property tests are bounded and preserve reproducible seeds/counterexamples.

## 47. Advanced GraphQL testing

GraphQL tests should verify the schema as a consumer-visible contract and exercise resolver behavior at the right boundary. Separate schema/type validation, resolver unit behavior, and full query/mutation execution. Use the application's real schema execution path for authorization, null propagation, validation errors, and response shape; avoid testing only resolver methods when middleware or schema-level behavior can change the result.

### 47.1 Schema and operation contracts

Assert important type names, field names, argument types, nullability, enum values, and deprecation metadata through the schema API or introspection where introspection is part of the supported contract. Prefer focused assertions over snapshotting the entire schema: broad snapshots create noisy changes and can conceal the specific compatibility break.

```ruby
require "rails_helper"
require "graphql"

RSpec.describe ApiSchema do
  it "keeps the public profile field nullable contract" do
    field = ApiSchema.types.fetch("Profile").fields.fetch("displayName")

    expect(field.type).not_to be_a(GraphQL::Schema::NonNull)
  end
end
```

For executable operations, assert the response data and errors separately. Include operation name and variables in test setup when clients use persisted or named operations. Cover unknown fields, unknown arguments, invalid variable types, missing required variables, and invalid enum values. Do not assert unstable parser wording unless the application deliberately exposes it as a contract.

### 47.2 Resolver behavior and authorization

Test resolver outcomes for permitted, denied, anonymous, wrong-owner, cross-tenant, and revoked identities. Prefer authorization at the schema/resolver boundary that consumers invoke; a policy unit test alone does not prove every GraphQL field applies the policy. Test nested associations and list fields independently because authorization on a parent object does not automatically guarantee that every child field is safe.

```ruby
RSpec.describe "profile query", type: :request do
  it "does not expose another tenant's profile" do
    profile = create(:profile)
    other_tenant_user = create(:user)

    result = ApiSchema.execute(
      '{ profile(id: "' + profile.id.to_s + '") { id displayName } }',
      context: { current_user: other_tenant_user }
    )

    expect(result.dig("data", "profile")).to be_nil
    expect(result.fetch("errors")).to be_present
  end
end
```

Adapt the example to the application's actual schema authorization policy: some APIs intentionally return `null`, some return a typed error, and others return a top-level execution error. Assert the documented behavior, not a preferred convention.

### 47.3 Null propagation and partial data

Exercise nullable and non-null fields when a resolver returns `nil`, raises an expected execution error, or encounters a missing association. Verify where GraphQL null propagation stops, whether sibling fields remain available, and whether the error path identifies the failing field. Include nested list elements and non-null list/item combinations. A test that only checks `errors` can miss accidental loss of otherwise valid sibling data.

### 47.4 Mutations and input validation

Test mutation success, validation failure, authorization failure, malformed input, and side effects. Assert persisted state and emitted jobs/events, not only the mutation payload. For invalid input, verify no partial write or side effect occurs unless partial success is explicitly part of the contract. Cover omitted input keys versus explicit `null`, empty strings, empty lists, enum coercion, scalar boundaries, and nested input objects.

### 47.5 Pagination, batching, and N+1 behavior

For Relay-style connections, test cursor stability, `first`/`after` and `last`/`before` boundaries, empty pages, deleted records between requests, stable ordering, and authorization filtering before pagination. For offset pagination, verify documented page/total semantics. Test DataLoader/batch behavior with multiple parents and assert bounded query counts at an integration boundary; avoid brittle exact counts where framework or adapter behavior legitimately adds queries. Ensure loader caches are scoped to one query execution and cannot leak records across users or tenants.

### 47.6 Complexity, depth, and resource limits

Exercise configured query depth/complexity limits with just-below, at-limit, and over-limit operations. Verify rejected operations do not invoke expensive resolvers or enqueue work. Include aliases, fragments, nested connections, and repeated fields because syntactic size alone may not reflect execution cost. Keep stress/load testing separate from deterministic request specs.

### 47.7 Subscriptions and schema evolution

Where subscriptions are enabled, test authorization at subscribe and delivery time, unsubscribe behavior, tenant isolation, event payload compatibility, and cleanup after disconnect. For schema evolution, preserve representative client operations and variables as compatibility fixtures; test deprecated fields during the promised window and removal only when the versioning policy permits it.

### 47.8 RSpec review checklist

- Does the test execute the real schema for public behavior?
- Are schema contract checks focused on supported fields and nullability?
- Are authorization cases covered at nested field and collection boundaries?
- Are partial data and null propagation asserted with error paths?
- Do mutations verify atomic state and side effects?
- Are pagination cursors stable and tenant-safe?
- Are batching/query-count checks bounded and scoped to a realistic boundary?
- Are depth/complexity rejection and subscription lifecycle covered where enabled?

## 48. Advanced Action Cable, WebSocket, and real-time testing

Action Cable tests must distinguish connection admission, channel subscription, stream routing, application broadcasts, and browser-visible updates. A passing channel unit test does not prove that the production pub/sub adapter, WebSocket server, browser client, or deployment topology works end to end. Select the narrowest test that proves each contract, then add a small number of integration/system tests for the complete path.

### 48.1 Connection authentication and admission

Test the connection class independently from channels. Cover valid session/cookie credentials, missing credentials, invalid or expired sessions, revoked users, disabled accounts, and authorization changes. Assert identifiers are assigned from trusted server-side identity, not blindly copied from client-supplied query parameters.

```ruby
RSpec.describe ApplicationCable::Connection, type: :connection do
  it 'identifies an authenticated user from the session' do
    user = create(:user)
    cookies.signed[:user_id] = user.id

    connect

    expect(connection.current_user).to eq(user)
  end

  it 'rejects an unauthenticated connection' do
    expect { connect }.to raise_error(ActionCable::Connection::Authorization::UnauthorizedError)
  end
end
```

Adapt cookie/session setup and the rejection exception to the application's connection implementation and RSpec Rails version. Also test that a forged `user_id` parameter cannot impersonate another account, and that reconnecting after logout/revocation is rejected.

### 48.2 Subscription authorization and lifecycle

For every channel, cover authorized subscription, unauthorized subscription, missing/deleted resources, cross-tenant identifiers, and privilege changes. Assert both the subscription result and the absence of streams on rejection. A rejected subscription must not leak resource existence through distinguishable payloads or stream names.

```ruby
RSpec.describe RoomsChannel, type: :channel do
  let(:room) { create(:room) }
  let(:member) { create(:user) }

  before do
    room.members << member
    stub_connection current_user: member
  end

  it 'subscribes an authorized member to the room stream' do
    subscribe(room_id: room.id)

    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_for(room)
  end

  it 'rejects a non-member without opening a stream' do
    room.members.delete(member)

    subscribe(room_id: room.id)

    expect(subscription).to be_rejected
    expect(subscription).not_to have_streams
  end
end
```

Use the matchers supplied by the installed RSpec Rails release; if channel-spec support differs, assert the channel's observable subscription state using that release's documented API. Test unsubscribe/disconnect cleanup where the application has custom callbacks or external resource registrations.

### 48.3 Stream isolation and tenant boundaries

Treat stream names as security-sensitive routing identifiers. Verify that user, room, account, and tenant streams cannot be guessed or crossed. Test same numeric IDs in different tenants, membership removal, private versus public streams, and model-specific `stream_for`/`broadcast_to` behavior. Assert negative cases: an unauthorized subscriber receives no transmission and cannot trigger a broadcast into another tenant's stream.

Do not test only the generated stream string if the security property is authorization. Exercise the channel's authorization decision and prove the denied subscriber receives nothing.

### 48.4 Channel actions and input contracts

Exercise public channel actions through `perform`, not by invoking private methods. Cover missing keys, unexpected types, oversized payloads, invalid identifiers, unauthorized actions, malformed JSON, and rate/abuse limits where implemented. Assert durable state changes and emitted broadcasts separately. A client transmission should not be assumed to be a server broadcast.

```ruby
RSpec.describe ChatChannel, type: :channel do
  it 'persists an accepted message and broadcasts its public representation' do
    user = create(:user)
    room = create(:room, members: [user])
    stub_connection current_user: user
    subscribe(room_id: room.id)

    expect {
      perform :speak, message: 'Hello'
    }.to change { room.messages.count }.by(1)

    expect(transmissions.last).to include('message' => 'Hello')
  end
end
```

The exact transmission contract depends on the channel. Prefer assertions on stable public payload fields and separately assert persisted effects; avoid coupling tests to internal callback order.

### 48.5 Broadcast contracts from other components

When a model, job, controller, or service broadcasts, test the producer at that boundary with Action Cable's test adapter/helpers. Assert the intended stream and payload, including stable event type, resource identifier, schema/version when applicable, and absence of secrets or private fields. Assert the expected count to catch accidental duplicate broadcasts.

```ruby
RSpec.describe PublishRoomUpdate do
  it 'broadcasts the room update to its authorized stream' do
    room = create(:room)

    expect {
      described_class.call(room)
    }.to have_broadcasted_to(room).with(hash_including(type: 'room_updated'))
  end
end
```

RSpec matcher availability and syntax vary by RSpec Rails version and configured helpers. Where that matcher is unavailable, use `ActionCable::TestHelper` (`capture_broadcasts`, `assert_broadcast_on`) through a small adapter/helper or assert the application's broadcast wrapper. Do not silently substitute a mock expectation for a test of the configured test adapter.

### 48.6 Delivery, ordering, duplication, and reconnection

Define the actual delivery guarantee. Action Cable broadcastings are online pub/sub delivery, not a durable event log: clients that are disconnected when a broadcast occurs should not be assumed to receive it later. If the product requires recovery, test the separate durable cursor/replay or state-refresh mechanism.

Test duplicate event handling at the consumer boundary when retries or multiple producers can repeat events. Test ordering only where the application promises an order, and identify the ordering key (per room, aggregate, or connection). Do not assert global ordering across independent streams. Test reconnect behavior as a fresh subscription: authorization is re-evaluated, streams are re-established, and missed state is recovered through the documented sync path.

### 48.7 Asynchronous work and deterministic synchronization

Avoid sleeps to wait for broadcasts. Use the test adapter's capture/assertion helpers, perform jobs synchronously when the test is about job behavior, and use explicit barriers/queues only when proving real concurrency. Separate assertions for job enqueueing, job execution, broadcast publication, and client receipt. Ensure test cleanup resets broadcasts and does not leak subscribers between examples.

### 48.8 Adapter and deployment integration

The in-process test adapter proves application-level publication contracts, not Redis/PostgreSQL adapter connectivity, cross-process fan-out, TLS, reverse-proxy upgrade headers, sticky sessions, or production capacity. Add environment-backed integration checks for the configured adapter and deployment path where risk warrants them. Verify multiple app processes can publish/subscribe, adapter outages fail predictably, reconnect storms are bounded, and secrets are not logged. Keep these checks isolated from the fast unit suite and never make ordinary tests depend on a developer's live Redis service.

### 48.9 Turbo Streams and browser-visible real-time behavior

Test server-side Turbo Stream rendering/payloads at the producer boundary, then use a system/browser test for the user-visible behavior that matters: a subscribed page updates, the correct target changes, unrelated tenants/pages do not update, and reconnect or navigation does not leave duplicate subscriptions. Assert accessible/user-visible outcomes rather than internal WebSocket frame timing. Keep a small number of browser tests; cover most authorization and payload logic at channel/request/job boundaries.

### 48.10 Real-time test review checklist

- [ ] Connection identity comes from trusted authentication state; invalid/revoked sessions are rejected.
- [ ] Each channel has positive and negative authorization coverage.
- [ ] Rejected subscriptions open no streams and disclose no cross-tenant data.
- [ ] Stream naming and model broadcasting are tenant/user scoped.
- [ ] Channel action inputs are validated and unauthorized actions have no side effects.
- [ ] Broadcast payloads are explicit, stable, minimal, and secret-free.
- [ ] Duplicate delivery and ordering guarantees are tested only where promised.
- [ ] Reconnect re-authenticates/re-authorizes and has a defined missed-state recovery path.
- [ ] Async tests synchronize on observable events rather than arbitrary sleeps.
- [ ] Adapter/deployment integration is distinguished from in-process test-adapter coverage.
- [ ] Turbo/browser tests verify user-visible outcomes without overfitting to frame timing.

## 49. Advanced Rails caching and cache-invalidation testing

Caching tests must prove both the value returned to callers and the conditions under which cached values remain valid. A test that only asserts `Rails.cache.fetch` returns a value does not establish that keys include the correct identity, that invalidation occurs after committed changes, or that stale data cannot cross tenant or authorization boundaries. Keep unit-level cache contract tests fast, then add focused integration tests for Rails fragment caching and the configured cache store.

### 49.1 Cache-key contracts and versioning

- Assert keys include every dimension that changes the representation: record identity, tenant, locale, permissions/visibility scope, feature version, and relevant query parameters.
- Prefer stable, inspectable key builders over duplicating key string construction throughout controllers and views.
- Test record cache versioning (`cache_key`, `cache_key_with_version`) when updates should naturally produce a new key.
- Test collection/query cache keys against membership changes, ordering changes, pagination, and filters.
- Avoid asserting Rails-generated key strings unless the exact format is part of your application contract; assert distinctness and invalidation behavior instead.

```ruby
RSpec.describe ProductCardCacheKey do
  subject(:key) { described_class.call(product:, locale:, tenant:) }

  let(:product) { create(:product) }
  let(:tenant) { create(:tenant) }
  let(:locale) { :en }

  it 'changes when the locale changes' do
    english = described_class.call(product:, locale: :en, tenant:)
    french = described_class.call(product:, locale: :fr, tenant:)

    expect(english).not_to eq(french)
  end

  it 'isolates the same record across tenants' do
    other_tenant = create(:tenant)

    expect(key).not_to eq(described_class.call(product:, locale:, tenant: other_tenant))
  end
end
```

### 49.2 Fetch, hit, miss, expiration, and stale-value behavior

- Test the cold path (block executes), warm path (block is skipped), and expiry path (block executes again).
- Use a deterministic clock or short controlled expiry with time helpers; do not use real sleeps.
- Assert the observable value and side-effect count, not internal store implementation details.
- Test nil/false values, serialization boundaries, and cache misses explicitly where the application relies on them.
- Distinguish `Rails.cache.fetch` behavior from application-level fallback behavior.

```ruby
RSpec.describe ProductSummary do
  include ActiveSupport::Testing::TimeHelpers

  subject(:summary) { described_class.call(product_id) }

  let(:product_id) { 42 }

  it 'computes once while the entry is fresh' do
    allow(ProductSummary).to receive(:load_from_database).with(product_id).and_return({ name: 'Widget' })

    2.times { summary }

    expect(ProductSummary).to have_received(:load_from_database).once
  end

  it 'recomputes after expiration' do
    allow(ProductSummary).to receive(:load_from_database).with(product_id).and_return({ name: 'Widget' })

    # This example requires a dedicated test cache store or isolated namespace;
    # never clear a cache shared with other examples or parallel workers.
    travel_to(Time.zone.parse('2026-01-01 10:00')) do
      described_class.cache_store.clear
      described_class.call(product_id)
      travel 10.minutes
      described_class.call(product_id)
    end

    expect(ProductSummary).to have_received(:load_from_database).twice
  end
end
```

Adapt the seam and expiry to the actual implementation. The expiry example stubs `load_from_database` in each example because RSpec resets stubs between examples and `have_received` requires a stubbed method or spy. Configure `ProductSummary` with a dedicated test cache store or isolated namespace before calling `cache_store.clear`; never clear a cache shared by other examples or parallel workers. Prefer injecting a cache or loader dependency over stubbing global cache internals.

### 49.3 Invalidation after writes and transaction boundaries

- Verify create/update/destroy invalidation for every cached representation affected by the mutation.
- When invalidation is registered with `after_commit`, mark the example for the project's real-commit strategy and clean up persisted rows explicitly; default transactional examples do not prove the outer commit.
- Assert invalidation happens after a successful commit when cache state must reflect committed database state.
- Test rollback: a rolled-back write must not publish a cache value derived from uncommitted state.
- Cover nested transactions and `after_commit` callbacks where they are part of the design.
- Test bulk updates/deletes separately: they may bypass model callbacks and therefore require explicit invalidation.
- Verify dependent records and collection caches are invalidated, not only the directly modified record.

```ruby
RSpec.describe UpdateProduct, :real_commit do
  let!(:product) { create(:product) }

  after do
    if product
      begin
        product.delete
      ensure
        Rails.cache.delete([:product_summary, product.id])
      end
    end
  end

  it 'expires the product summary after the transaction commits' do
    Rails.cache.write([:product_summary, product.id], 'old')

    described_class.call(product:, attributes: { name: 'New name' })

    expect(Rails.cache.read([:product_summary, product.id])).to be_nil
  end

  it 'does not expose data from a rolled-back transaction' do
    key = [:product_summary, product.id]
    Rails.cache.write(key, 'Original')

    expect do
      Product.transaction do
        product.update!(name: 'Uncommitted')
        raise ActiveRecord::Rollback
      end
    end.not_to change { Rails.cache.read(key) }
  end
end
```

The rollback example is appropriate only when invalidation is commit-driven. If the application intentionally invalidates eagerly, assert the documented recovery behavior instead.

### 49.4 Fragment, Russian-doll, and template caching

- Test fragment output for relevant inputs and ensure changing an inner dependency expires the outer representation.
- Cover collection caching, pagination, locale, authorization-dependent fragments, and feature flags.
- Verify cache digests change when relevant templates/partials change through the framework's integration mechanisms; avoid brittle digest-string assertions.
- Test that private or user-specific content is not rendered into a publicly shared fragment.
- Prefer a small number of view/request/system specs for rendered behavior; do not duplicate every template assertion at multiple layers.

### 49.5 Tenant, user, and authorization isolation

- Prove two tenants cannot read each other's cached records, aggregates, or rendered fragments.
- Include user role/permission changes in cache identity or invalidation where output depends on authorization.
- Test revocation: a previously authorized user must not continue seeing cached protected content.
- Test locale and currency isolation when formatting is cached.
- Treat cache keys as security boundaries, not merely performance details.

### 49.6 Stampede prevention, concurrency, and race conditions

- If the application uses `race_condition_ttl`, locks, single-flight loading, or stale-while-revalidate, test the intended contract explicitly.
- Coordinate concurrent workers with queues/barriers rather than timing assumptions.
- Assert expensive computation is bounded when single-flight behavior is promised; do not assume every cache store provides distributed locking.
- Test lock timeout, loader failure, process interruption, and lock release.
- Verify a slow refresh cannot overwrite a newer value written by a concurrent update; use versions/CAS where required.
- Run store-specific concurrency tests against the actual Redis/Memcached/database adapter in an integration environment.

### 49.7 Cache poisoning, serialization, and failure modes

- Validate inputs before constructing keys; untrusted input must not let callers select another tenant's namespace or inject arbitrary cache keys.
- Test serialization/deserialization of supported value types and schema changes across deployments.
- Cover corrupt or incompatible entries, cache read/write exceptions, unavailable stores, and fallback behavior.
- Ensure cached payloads do not contain credentials, tokens, secrets, or data beyond the caller's authorization scope.
- Verify a cache outage degrades safely and does not silently turn into unbounded database load.

### 49.8 Store and environment boundaries

- Use the Rails test cache for deterministic unit/integration tests, but do not claim this proves Redis/Memcached behavior.
- Add focused adapter integration tests for TTL precision, namespace configuration, serialization, eviction assumptions, connection failures, and cross-process visibility.
- Verify test, development, and production cache configuration intentionally; avoid tests that depend on a developer's local store.
- Clear or namespace cache state between examples/workers. Avoid global `clear` in shared environments where it can erase unrelated data.
- Test deployment namespace/version changes and rolling-deploy compatibility when cache entries can be read by multiple application versions.

### 49.9 Test patterns and anti-patterns

- Assert behavior through the public cache interface and application output.
- Use `ActiveSupport::Testing::TimeHelpers` for expiry boundaries.
- Use unique keys and isolated stores; clean up only the keys created by the example.
- Do not assert that a cache method was called as a substitute for proving stale data is not returned.
- Do not use arbitrary `sleep`, depend on cache eviction order, or assume TTL expiration is exact to the millisecond.
- Do not run destructive cache-clear tests against shared Redis/database namespaces.

### 49.10 RSpec checklist

- [ ] Cold, warm, expired, and failed-load paths are covered.
- [ ] Cache keys include all representation and security dimensions.
- [ ] Create/update/destroy and bulk-write invalidation are covered.
- [ ] Commit and rollback semantics match the implementation.
- [ ] Fragment and nested dependency invalidation are covered where used.
- [ ] Tenant, user, role, locale, and feature-flag isolation are verified.
- [ ] Concurrent refresh and stale-writer races are tested where promised.
- [ ] Serialization, corrupt entries, store outages, and fallback behavior are covered.
- [ ] Adapter-specific claims are backed by tests against that adapter.

## 50. Advanced Active Storage, external storage, and integration testing

Active Storage tests must verify the application's upload and access contract without accidentally depending on a real cloud account. Separate request-level upload behavior, Active Record attachment lifecycle, background processing, storage-service contracts, and browser-driven direct uploads. Use the test service for routine application tests; reserve real-provider verification for a deliberately isolated integration environment.

### 50.1 Upload request contracts and fixture files

- Exercise the same public request boundary used by the application: multipart parameter shape, authentication, authorization, validation response, persisted record, and attachment state.
- Prefer small, deterministic files under the framework's fixture directory. Use valid image/PDF fixtures when testing processors; arbitrary text renamed as an image does not test image decoding.
- Test successful uploads and rejected uploads through the request boundary. Cover missing files, empty files, oversize files, disallowed extensions, misleading MIME types, and content that does not match the claimed type when those rules exist.
- Assert the resulting attachment and relevant user-visible response. Do not assert an implementation-specific storage key or an exact generated service URL unless it is a public contract.

```ruby
RSpec.describe 'Profile uploads', type: :request do
  let(:user) { create(:user) }

  it 'persists an authorized profile image' do
    sign_in(user) # Replace with the application's authentication helper.
    upload = fixture_file_upload(
      Rails.root.join('spec/fixtures/files/avatar.png'),
      'image/png'
    )

    patch profile_path, params: { profile: { avatar: upload } }

    expect(response).to have_http_status(:redirect)
    expect(user.reload.avatar).to be_attached
    expect(user.avatar.blob.content_type).to eq('image/png')
  end
end
```

The route, parameter name, authentication helper, and response status above are illustrative. Preserve the target application's actual request contract.

### 50.2 Attachment persistence, replacement, and association semantics

- Test `has_one_attached` and `has_many_attached` behavior separately where both are used.
- Verify attachment state only after the associated record is successfully saved. Cover replacement versus append semantics and removal of one item from a collection.
- Cover validation failure and transaction rollback. Database rows may roll back while bytes already written to a storage service remain; test cleanup must account for this side effect.
- Verify that a blob cannot be silently reassigned across records or tenants when the application imposes ownership rules.
- Prefer public attachment behavior (`attached?`, attachment association, blob metadata, and download contents) over assertions on internal Active Storage tables.

```ruby
require "stringio"

RSpec.describe User, type: :model do
  it 'stores the uploaded bytes with the saved attachment' do
    user = build(:user)
    user.avatar.attach(
      io: StringIO.new('small fixture payload'),
      filename: 'avatar.txt',
      content_type: 'text/plain'
    )

    user.save!

    expect(user.reload.avatar).to be_attached
    expect(user.avatar.blob.download).to eq('small fixture payload')
  end
end
```

Use tiny in-memory payloads for attachment lifecycle tests. Keep large-file streaming and memory behavior in a separate bounded integration test.

### 50.3 Metadata, content validation, and upload security

- Distinguish a client-supplied content type from the content type inferred by server-side identification. Test the exact policy the application promises; do not treat the browser's MIME header as proof of file content.
- Cover filename normalization, dangerous extensions, path separators, Unicode names, empty names, and unusually long names.
- Test byte-size limits at boundary values: one byte below, exactly at, and one byte above the configured limit.
- Verify checksum/integrity failures are surfaced and do not leave a usable attachment pointing to incomplete bytes.
- Treat user-supplied storage keys, metadata, and service names as untrusted. Do not allow arbitrary user input to select a bucket, key prefix, or private/public storage policy.
- Test that rejected uploads do not become downloadable and that error responses/logs do not disclose storage credentials, signed URLs, or private object identifiers.

### 50.4 Direct uploads and signed blob IDs

Direct uploads have two distinct phases: the application creates upload metadata and a signed blob reference, then the browser transfers bytes to the configured service. Test both phases; a successful metadata response does not prove that the bytes reached storage or that the final record accepted the blob.

- Verify authenticated users can request upload metadata only within the application's policy. Test unauthenticated, unauthorized, wrong-tenant, oversized, and invalid-content requests.
- Test the signed blob ID handoff from the upload form to the final create/update action. Cover tampered, expired, malformed, already-attached, and cross-tenant references as applicable.
- Verify the final action checks ownership/authorization rather than trusting possession of a signed ID as authorization to attach any blob.
- Test failed final form validation after a direct upload. The application should preserve or intentionally purge unattached uploads according to its documented workflow.
- Test the browser integration for progress, completion, and error events only where custom JavaScript changes user-visible behavior. Verify CORS and provider request headers in deployment-level tests, not by assuming a Rails request spec proves cloud CORS configuration.

```ruby
require "base64"
require "digest"

RSpec.describe 'Direct-upload blob references', type: :model do
  it 'rejects a modified signed blob identifier' do
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: 'report.pdf',
      byte_size: 12,
      checksum: Base64.strict_encode64(Digest::MD5.digest('hello world!')),
      content_type: 'application/pdf'
    )

    expect(ActiveStorage::Blob.find_signed!(blob.signed_id)).to eq(blob)
    expect do
      ActiveStorage::Blob.find_signed!("#{blob.signed_id}tampered")
    end.to raise_error(ActiveSupport::MessageVerifier::InvalidSignature)
  end
end
```

This test verifies signature integrity, not authorization. The controller/service that accepts the signed ID must still enforce the application's record and tenant ownership rules. `create_before_direct_upload!` creates blob metadata and a signed reference; it does not upload the file bytes. A test that exercises the browser/service upload phase must separately remove any uploaded object from its isolated test service, because rolling back the blob row does not remove stored bytes.

### 50.5 Test storage configuration and adapter boundaries

- Configure a dedicated local Disk service for ordinary tests. Also configure a test override for every attachment-level service name used in models; a model configured with `service: :s3` can otherwise use the real S3 configuration in tests.
- Fail fast when test configuration resolves to a production bucket, cloud account, or shared developer location.
- Keep service-specific tests behind a narrow adapter boundary. Verify the arguments and error mapping your application sends to the provider SDK; do not mock Active Storage internals across the entire suite.
- Use SDK stub modes or a local compatible test service for provider request construction. Keep live credentials and external network calls out of default CI.
- Test authentication/signature configuration, bucket/container selection, object metadata, encryption options, and public/private ACL policy only where the application configures them.

Example `config/storage/test.yml` override (adapt service names and paths to the application's `config/storage.yml`):

```yaml
test:
  service: Disk
  root: <%= Rails.root.join("tmp/storage-test") %>

s3:
  service: Disk
  root: <%= Rails.root.join("tmp/storage-s3-test") %>
```

A test override is important even when the default test service is Disk: per-attachment service declarations can select a separately named service. Use a different root per process/worker when tests run in parallel.

### 50.6 Variants, previews, and processor dependencies

- Use real, small fixture files that exercise the supported format and configured processor. A successful `variant` URL generation does not prove that the image can be decoded or transformed.
- Separate transformation contract tests (requested crop/resize/format and expected dimensions) from provider storage tests.
- Cover missing processor binaries/gems as environment or installation failures, not as application-level image validation success.
- Verify preview generation for supported document/video formats only when the application relies on it. Keep fixtures small and avoid requiring large external media binaries in every unit test.
- Verify that failed processing does not return a successful representation URL or leave misleading processed state.
- Bound memory, input dimensions, decompression, and processing time for hostile or unusually large media.

```ruby
RSpec.describe 'Avatar representation', type: :request do
  it 'serves a processed thumbnail for a valid image' do
    user = create(:user, :with_avatar_fixture)

    get avatar_thumbnail_path(user)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('image/webp')
  end
end
```

The response format and route are application-specific. A separate processor integration spec should assert dimensions or transformation details using the installed image processor and a known fixture.

### 50.7 Analysis jobs, purge jobs, and lifecycle cleanup

- Test whether analysis is enqueued at the expected point and whether the resulting metadata is persisted. Cover job failure and retry behavior where the app relies on it.
- Verify `purge_later` enqueues the purge job and that successful purge removes both the blob record and remote object. Do not invoke synchronous remote deletion inside a database transaction or model callback.
- Test attachment removal separately from blob deletion when a blob may be shared or referenced elsewhere.
- Cover unattached direct-upload cleanup with age cutoffs, retention policy, and exclusions. Ensure cleanup cannot purge recently uploaded or still-in-flight blobs.
- Remember that database rollback does not remove uploaded files. Use a dedicated test service and clean its files explicitly; do not recursively delete a shared storage root.

```ruby
require "rails_helper"
require "stringio"

RSpec.describe 'Active Storage purge scheduling', type: :model do
  include ActiveJob::TestHelper

  it 'schedules a blob for asynchronous purge' do
    # The test suite must use Active Job's :test adapter and an isolated
    # local Active Storage :test service; never use a production provider.
    blob = nil
    begin
      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new('temporary payload'),
        filename: 'temporary.txt',
        content_type: 'text/plain'
      )

      expect do
        blob.purge_later
      end.to have_enqueued_job(ActiveStorage::PurgeJob).with(blob)
    ensure
      if blob
        begin
          # Delete only this blob's bytes from the isolated local test service.
          # Do not call purge inside the open test transaction.
          blob.delete
        ensure
          # Explicitly remove the metadata row too; transaction rollback is
          # not a substitute for storage cleanup when transactions are disabled.
          blob.destroy! if blob.persisted?
        end
      end
    end
  end
end
```

Run cleanup in an `ensure`/teardown path and use unique service roots. When fixture blobs are uploaded during suite setup, remove only their dedicated fixture service root after the suite has completed.

### 50.8 Mirroring, migration, and multi-service behavior

- Treat mirror replication as non-atomic. Test primary upload success independently from secondary replication success and verify the application's recovery/monitoring response to a failed mirror.
- For direct uploads with mirroring, verify the secondary copy is triggered after attachment according to the Rails version and configured job adapter.
- Test which service serves downloads during migration; do not assume that all mirrors are interchangeable read replicas.
- During service migration, verify inventory/copy completeness, byte integrity, metadata, private/public access behavior, and rollback before switching the primary service.
- Test deletion propagation and the treatment of orphaned secondary objects. A successful primary delete does not by itself prove every replica is clean.
- Use separate test buckets/prefixes or isolated Disk roots for each service. Never share destructive migration fixtures with developer or production storage.

### 50.9 Provider failures, retries, checksums, and ambiguous outcomes

- Simulate timeouts, throttling, authentication errors, not-found responses, checksum mismatches, connection resets, and provider 5xx responses at the adapter boundary.
- Define whether each failure is retryable, terminal, or safe to report as an unknown outcome. A timeout after upload may mean the provider stored the object even though the client did not receive confirmation.
- Test idempotent retry behavior and reconciliation for ambiguous outcomes. Do not blindly repeat a non-idempotent upload or create duplicate records after a timeout.
- Verify retry count/backoff limits and that exhausted retries produce an observable error or durable failure state.
- Test partial success across database and storage boundaries: record saved/file upload failed, file uploaded/record rolled back, primary succeeded/mirror failed, and purge record deleted/object deletion failed.
- Ensure logs and exception reporting redact access keys, secret tokens, signed URLs, and sensitive filenames where required.

### 50.10 Download authorization, URLs, and privacy

- Test authorization at the download/representation endpoint, not merely at the page that renders the link. Active Storage's default controllers are publicly reachable by URL unless the application adds access control.
- Cover anonymous access, wrong tenant, revoked membership, expired signed access, and private/public attachment differences.
- Verify redirects/proxy responses do not leak permanent private provider URLs into logs, HTML, analytics, or third-party referrers.
- Test content disposition and content type for inline versus attachment downloads, including untrusted filenames.
- Verify caching headers and URL expiry align with sensitivity and revocation expectations.

### 50.11 Active Storage test checklist

- [ ] Request tests cover authentication, authorization, multipart shape, validations, and persisted attachment behavior.
- [ ] Fixtures contain real files of the format being tested and stay small and deterministic.
- [ ] Replacement, append, removal, validation failure, and transaction rollback semantics are covered.
- [ ] MIME type, filename, size, checksum, and content inspection boundaries are tested.
- [ ] Direct-upload metadata, signed-ID integrity, final attachment, and orphan cleanup are covered.
- [ ] Every service name used by an attachment is redirected to an isolated test service.
- [ ] Variants/previews run only in focused tests with the required processors available.
- [ ] Analysis and purge jobs have deterministic enqueue/execution/failure tests.
- [ ] Mirror failure, partial success, and migration verification are tested where mirroring is used.
- [ ] Provider timeout/retry/idempotency and checksum failure behavior are explicit.
- [ ] Download authorization is enforced at the file-serving boundary.
- [ ] Disk roots and fixture services are cleaned safely across failures and parallel workers.
- [ ] Default CI does not upload to production or shared cloud storage.

## 51. Advanced Action Mailbox and Action Text testing

Action Mailbox and Action Text sit at security-sensitive boundaries. Inbound email is untrusted external input that may trigger durable domain changes, outbound messages, and asynchronous work. Rich text is persisted user-controlled markup that may embed uploaded blobs or model references and is later rendered as HTML. Test the complete observable contract at the appropriate boundary; do not treat successful parsing or persistence as proof of authorization, safe rendering, or idempotent processing.

### 51.1 Inbound email construction and deterministic mailbox tests

- Prefer Rails' `ActionMailbox::TestHelper` to create realistic inbound messages. Keep raw MIME fixtures for multipart, transfer-encoding, charset, and malformed-message cases that keyword-based helper inputs cannot represent faithfully.
- Exercise the mailbox through its supported processing path instead of directly calling private parsing methods. Include `ActiveJob::TestHelper` when the route/processing path is queued and execute only the jobs relevant to the example.
- Assert the application outcome: created/updated records, ownership, side effects, and user-visible result. Do not assert only that an `InboundEmail` row exists.
- Keep fixtures small and deterministic. Use synthetic addresses and message IDs; do not commit real customer email, credentials, or private attachments.

```ruby
RSpec.describe SupportMailbox do
  include ActionMailbox::TestHelper
  include ActiveJob::TestHelper

  it 'creates one authorized ticket from a valid inbound message' do
    customer = create(:customer, email: 'customer@example.test')

    expect do
      perform_enqueued_jobs do
        receive_inbound_email_from_mail(
          to: 'support@example.test',
          from: customer.email,
          subject: 'Cannot sign in',
          body: 'Please help with my account.'
        )
      end
    end.to change(Ticket, :count).by(1)

    ticket = Ticket.order(:id).last
    expect(ticket.customer).to eq(customer)
    expect(ticket.subject).to eq('Cannot sign in')
  end
end
```

The mailbox class, routing address, model, and association are application-specific. Keep the test aligned with the app's `ApplicationMailbox` routes and processing semantics.

### 51.2 Routing, ingress authentication, and provider boundaries

- Cover routes matching `to`, `cc`, and `bcc` addresses, case behavior, aliases, subdomains, and overlapping patterns where the application configures them.
- Verify an unmatched address follows the documented reject, bounce, or catch-all policy. A missing route must not silently create an unrelated domain record.
- Test ingress authentication and request-shape validation at the HTTP boundary. Use fake credentials and signed/request fixtures; never call the real provider from the normal suite.
- Verify provider-specific webhook authentication, timestamp/replay checks, and raw MIME requirements in adapter/contract tests when the provider integration adds those controls. Rails ingress authentication and sender identity are different concerns.
- Treat `From`, `Reply-To`, display names, and message headers as untrusted claims. A syntactically valid sender address is not proof that the sender owns an application account.

### 51.3 Mail parsing, MIME structure, and hostile input

- Cover plain text, multipart/alternative, multipart/mixed, HTML-only, attachment-bearing, non-ASCII, quoted-printable, base64, and unusual charset messages where supported.
- Test absent, duplicated, malformed, and oversized headers; empty bodies; long subjects; invalid dates; and malformed MIME boundaries.
- Verify that the application chooses the intended body part and does not accidentally process an attachment as trusted text or interpret quoted/forwarded content as authenticated instructions.
- Apply explicit limits to raw message size, attachment count, per-file size, decoded body size, and processing time. Test each configured limit at below, exact, and above-boundary values.
- Do not use a single happy-path `.decoded` assertion as a substitute for parsing adversarial MIME input.

### 51.4 Authorization and business identity

- Resolve the sender to an application identity using the application's verified ownership rules. Test unknown, disabled, unverified, duplicated, aliased, and cross-tenant sender addresses.
- Test that message headers cannot choose a tenant, account, recipient, or record outside the authenticated sender's permitted scope.
- Cover mailbox-specific authorization in callbacks and processing logic, including `before_processing`, `after_processing`, `around_processing`, and bounce behavior where used.
- Verify that a rejected or bounced message causes no protected domain mutation and no unintended notification.
- Include authorization checks for every operation triggered by an email: creating records, changing state, attaching files, replying, or triggering background jobs.

### 51.5 Idempotency, retries, and processing lifecycle

- Test repeated delivery of the same message and provider retry after an ambiguous response. Use the application's chosen deduplication identity (for example, a normalized provider/message identifier) and assert the promised business effect occurs once.
- Distinguish duplicate transport delivery from two distinct messages with similar subjects or bodies. Do not deduplicate solely by subject or body text unless that is an explicit product rule.
- Verify processing is safe when a job retries after partial work. Persist a durable idempotency marker or use a transaction/outbox boundary when multiple external side effects are involved.
- Test the documented `InboundEmail` lifecycle (`pending`, `processing`, `delivered`, `failed`, or `bounced`) against the Rails version in the app. Assert state transitions only where they are part of the app's dependency contract; avoid depending on transient states that a test adapter may process too quickly to observe.
- Cover mailbox exceptions, retry exhaustion, bounce behavior, and notification failure independently. A failed outbound reply must not silently repeat an already committed domain mutation.

### 51.6 Outbound mail triggered by inbound processing

- Assert the intended mail is enqueued or delivered using the app's configured Action Mailer test adapter; keep SMTP/provider delivery outside the normal suite.
- Verify recipient, sender, subject, content, attachments, and reply/thread headers when these are application contracts.
- Ensure inbound sender-controlled values are escaped or validated before being included in headers or HTML. Test header injection/newline input and invalid recipient addresses.
- Test duplicate inbound processing does not send duplicate outbound replies unless the product explicitly allows it.
- Keep domain persistence and external delivery semantics explicit. If delivery is asynchronous, assert enqueueing separately from job execution and provider success.

### 51.7 Retention, privacy, and cleanup

- Test the application's retention policy for original inbound messages and attachments, including the configured Action Mailbox incineration window where the app relies on it.
- Verify deletion/retention of the inbound message does not accidentally delete domain records or attachments that were intentionally extracted and retained.
- Assert logs, job arguments, exception reports, and audit events do not expose raw message bodies, tokens, passwords, or private attachments.
- Test storage cleanup after failed ingestion and after mailbox processing that creates partial attachments. Clean only files owned by the example.
- Use test storage and fake ingress credentials. Never let test setup or teardown invoke production ingress endpoints or delete shared cloud objects.

### 51.8 Action Text persistence and rendering contracts

- Test rich-text persistence through the model/form/request path the application exposes. Verify formatting, links, and text survive reload without coupling to internal serialized database representation.
- Distinguish `ActionText::RichText#to_s`/rendered HTML from `to_plain_text`. Plain text is not automatically safe to insert into an HTML document.
- Assert output at the rendering boundary (view, request, or system test) when partials, custom rendering, or layout behavior matter. A model-level rich-text assertion does not prove the browser output is correct.
- Cover blank content, whitespace, Unicode, long content, malformed markup, and concurrent edits if those cases are relevant to the product.
- Test rich-text fields independently for each model/attribute, including polymorphic record identity and any UUID/custom-primary-key configuration.

```ruby
RSpec.describe Article, type: :model do
  it 'persists formatted rich text and exposes the expected plain text' do
    article = create(:article, content: '<p>Release <strong>notes</strong></p>')

    reloaded = Article.find(article.id)

    expect(reloaded.content.to_s).to include('<strong>notes</strong>')
    expect(reloaded.content.to_plain_text).to include('Release notes')
  end
end
```

### 51.9 Sanitization, XSS, and safe HTML behavior

- Test the rendered HTML against hostile content: script elements, event-handler attributes, `javascript:` URLs, dangerous embedded elements, malformed nesting, and encoded payload variants.
- Assert dangerous constructs are absent and the intended safe formatting remains. Avoid pinning the entire sanitizer allowlist because behavior can vary with Rails, sanitizer, and parser versions.
- Exercise the actual rendering path used by the application. Sanitizing one manually constructed string does not prove all templates render safely.
- Test URL schemes, link targets, CSS/style handling, and custom attachment partials according to the application's policy. Use explicit safe URL allowlists when a product needs links beyond the framework defaults.
- Verify that the application does not call `html_safe` on user-supplied rich text or plain text to bypass sanitization.

```ruby
RSpec.describe Article, type: :model do
  it 'does not render executable markup from untrusted rich text' do
    article = create(
      :article,
      content: '<p>hello</p><script>alert(1)</script><img src="x" onerror="alert(1)">' 
    )

    html = article.reload.content.to_s

    expect(html).to include('<p>hello</p>')
    expect(html).not_to match(/<script\b/i)
    expect(html).not_to match(/\sonerror\s*=/i)
    expect(html).not_to match(/javascript\s*:/i)
  end
end
```

This is a regression shape, not a complete XSS scanner. Add a payload corpus based on the app's supported HTML and sanitizer versions.

### 51.10 Embedded attachments, Signed GlobalIDs, and missing records

- Cover both Active Storage blobs and application-defined attachables referenced from rich text. Assert only authorized and supported objects can be embedded.
- Treat a Signed GlobalID as a signed reference, not as a substitute for application authorization. Test cross-tenant and revoked-access cases in the custom rendering/attachable path.
- Test valid, malformed, expired (when expiry is configured), and unresolved signed identifiers. Verify deleted records use the intended missing-attachment fallback and do not raise a page-wide exception.
- Cover attachment upload lifecycle, unattached direct uploads, deletion, and storage cleanup using the Active Storage guidance in the previous section.
- Test custom attachable partials for escaped text, correct record locals, safe links, and authorization. Do not infer that a signed identifier grants every viewer permission to see the referenced record.

```ruby
RSpec.describe 'Action Text attachables' do
  it 'resolves an explicitly attachable record from its signed global id' do
    person = create(:person)
    html = %(<action-text-attachment sgid="#{person.attachable_sgid}"></action-text-attachment>)

    content = ActionText::Content.new(html)

    expect(content.attachables).to include(person)
  end
end
```

The model must support Action Text attachment resolution (for example, by including `ActionText::Attachable` where required). Keep the app's actual visibility rules in the renderer/policy layer.

### 51.11 Browser, performance, and integrated workflow testing

- Use a system test for the user journey that edits rich text, uploads an embedded file, saves, reloads, and verifies rendered content. Prefer accessible labels and stable application-level selectors over Trix's private DOM structure.
- Test direct-upload progress/error UI and failed uploads only when the application customizes or depends on those browser events; lower-level storage tests do not verify JavaScript event handling.
- Verify missing image-processing dependencies or failed preview generation produces the documented fallback rather than a blank page or leaked exception.
- Add query-count/performance assertions for attachable rendering only where N+1 behavior is a measured risk. Use the relevant preload scopes (such as `with_rich_text_<attribute>` and `with_rich_text_<attribute>_and_embeds`) based on the Rails version in use.
- Build one high-value end-to-end flow from inbound email to authorized domain record, outbound notification, and rich-text display when the product uses that combination. Keep provider ingress and SMTP calls stubbed/faked; test provider integration separately.

### 51.12 RSpec checklist

- [ ] Inbound messages are built with Action Mailbox test helpers or realistic raw MIME fixtures.
- [ ] Routes, ingress authentication, malformed messages, MIME variants, and size limits are covered.
- [ ] Sender identity is not trusted solely from `From`; tenant and resource authorization are enforced.
- [ ] Duplicate delivery, partial processing, retries, bounce, and outbound notification semantics are covered.
- [ ] Retention, storage cleanup, and sensitive-data redaction are verified.
- [ ] Rich-text persistence and rendered HTML are tested at the appropriate boundaries.
- [ ] XSS payloads, URL schemes, custom partials, and missing/unauthorized attachables are covered.
- [ ] Browser tests cover customized editor/upload behavior without depending on brittle vendor internals.

## 52. Advanced Action Mailer and outbound email testing

Action Mailer is an external-delivery boundary with several distinct contracts: message construction, rendering, enqueueing, delivery execution, provider interaction, and recipient-visible behavior. Test each at the layer that owns it. A mailer spec proves what message the application constructs; a request/job spec proves when and why it is scheduled; a delivery/provider test proves how failures and external outcomes are handled. A passing rendering spec does not prove that a message was enqueued, and a passing enqueue assertion does not prove that the message can be delivered.

### 52.1 Isolate the delivery adapter and global delivery state

- The Rails test environment MUST use the `:test` delivery method (or an equally isolated fake). Normal CI MUST NOT connect to production SMTP, SES, SendGrid, Mailgun, Postmark, or another live provider.
- Keep the test adapter and Active Job test adapter configured consistently. A mail sent with `deliver_now` is recorded in `ActionMailer::Base.deliveries`; a mail sent with `deliver_later` is first represented by a queued job.
- Reset or isolate delivery state when tests run outside Rails mailer/integration test cases that perform cleanup automatically. Do not clear a process-global deliveries array while parallel examples can write to it.
- Restore any temporary `ActionMailer::Base` configuration, delivery method, interceptors, observers, queue settings, host settings, or global callbacks in an `ensure`/cleanup hook.
- Prefer an explicit test of the configured test adapter over changing global delivery configuration independently in every example.

```ruby
RSpec.describe ReceiptMailer, type: :mailer do
  it "builds a message without contacting an SMTP server" do
    user = create(:user, email: "buyer@example.test")

    mail = described_class.receipt(user)

    expect(mail.to).to eq(["buyer@example.test"])
    expect(mail.subject).to eq("Your receipt")
    expect(ActionMailer::Base.delivery_method).to eq(:test)
  end
end
```

The exact configured adapter may be supplied by the application test environment. Avoid a test that mutates it and forgets to restore it.

### 52.2 Treat message headers and recipient routing as public contracts

- Assert only headers that are meaningful to the product: `to`, `from`, `cc`, `bcc`, `reply_to`, `return_path`, `subject`, and selected custom headers. Compare parsed addresses rather than incidental formatting when possible.
- Verify that the correct account, tenant, locale, and notification category determine sender identity and reply routing. A shared mailer default must not leak one tenant's branding or address into another tenant's message.
- Distinguish visible headers from the SMTP envelope. BCC recipients must receive the message without being disclosed to other recipients; test the behavior at the boundary that exposes the final message/envelope.
- Validate dynamic values before putting them into headers. Test CR/LF and other control-character input at the application validation boundary, and ensure untrusted values cannot add recipient or header lines.
- Prefer semantic subject assertions over full raw-message comparisons. Test exact values only when exact wording or a stable protocol header is part of the contract.

```ruby
RSpec.describe AccountMailer, type: :mailer do
  it "routes an invitation to the intended recipient with a safe reply address" do
    inviter = create(:user, email: "owner@example.test")
    invitee = create(:invitation, email: "guest@example.test", inviter: inviter)

    mail = described_class.invitation(invitee)

    expect(mail.to).to eq(["guest@example.test"])
    expect(mail.from).to eq(["notifications@example.test"])
    expect(mail.reply_to).to eq([inviter.email])
  end
end
```

### 52.3 Test multipart content as separate representations

- When both text and HTML templates are supplied, assert the message is multipart and inspect the text and HTML parts independently.
- Assert the essential information is consistent across alternatives: recipient name, amount, date, action URL, and legal/notification content. Do not require byte-for-byte equality between formats.
- Test meaningful HTML semantics and escaped untrusted values. Avoid snapshots of complete generated HTML unless a deliberate template contract requires them.
- Cover absent template parts only when the application intentionally supports a single-part message or fallback behavior.
- Verify the rendered MIME charset and transfer encoding for internationalized content or integration constraints; avoid duplicating mail-gem behavior tests without an application requirement.

```ruby
RSpec.describe ReceiptMailer, type: :mailer do
  it "renders equivalent text and HTML receipt information" do
    order = create(:order, number: "R-1042", total_cents: 12500)
    mail = described_class.receipt(order)

    expect(mail).to be_multipart
    expect(mail.text_part.body.decoded).to include("R-1042", "$125.00")
    expect(mail.html_part.body.decoded).to include("R-1042", "$125.00")
  end
end
```

### 52.4 Cover parameterized mailers and serialized delivery arguments

- Test `with(...)` parameters as an explicit input contract. Verify missing, nil, stale, unauthorized, and malformed parameters when they affect behavior.
- Test ordinary action arguments separately from parameterized mailer parameters. For `deliver_later`, verify that the delivery job receives the expected mailer/action and arguments through supported framework matchers/helpers.
- Prefer passing stable identifiers or GlobalID-compatible records when appropriate. Test what happens when a record is deleted or becomes inaccessible before the job executes.
- Never assume that a record's authorization at enqueue time remains valid at delivery time. Re-check sensitive access at the relevant execution boundary when the product requires it.
- Keep parameter payloads small and serializable. Do not enqueue request objects, open file handles, provider clients, or arbitrary unserializable state.

```ruby
RSpec.describe ReceiptMailer, type: :mailer do
  it "uses the supplied tenant context" do
    tenant = create(:tenant, mail_from: "billing@example.test")
    user = create(:user, tenant: tenant)

    mail = described_class.with(tenant: tenant, user: user).receipt

    expect(mail.to).to eq([user.email])
    expect(mail.from).to eq([tenant.mail_from])
  end
end
```

### 52.5 Verify URL generation, locale, and time-zone behavior

- Configure a deterministic default URL host/protocol in test. Assert generated links use the expected HTTPS host and the correct tenant/account context; mailers cannot rely on a browser request's host.
- Test absolute links, URL encoding of query parameters, and safe handling of user-controlled path/query data.
- Wrap locale-sensitive mail rendering in an explicit locale context. Verify translated subject and body use the same intended locale and fall back according to the application's policy.
- Test time-zone-sensitive dates and times using explicit time-zone fixtures and controlled time. Confirm the displayed time is the recipient's intended zone, not merely the server zone.
- Avoid tests that depend on machine locale, local time zone, external DNS, or a production host configuration.

### 52.6 Test attachments and inline resources without large or sensitive fixtures

- Assert attachment count, filename, MIME type, disposition, and decoded content for representative small fixtures. Test the contract, not the Mail gem's complete MIME serialization.
- For inline attachments, verify a stable content ID relationship between the message part and the HTML reference. Do not assert generated content IDs byte-for-byte unless the application defines them.
- Cover missing files, unreadable files, unexpected content types, oversized files, and filename normalization where the application accepts uploaded or generated documents.
- Verify sensitive documents are attached only for authorized recipients and are not accidentally copied to CC/BCC or unrelated notifications.
- Keep fixtures synthetic and small. Do not load production exports, personal information, or secrets into test attachments.
- When attachments originate in Active Storage, test mailer selection/authorization here and attachment lifecycle/storage behavior in the Active Storage suite.

```ruby
RSpec.describe StatementMailer, type: :mailer do
  it "attaches the statement with the documented media type" do
    account = create(:account)
    mail = described_class.monthly_statement(account, file_fixture("statement.pdf").read)

    attachment = mail.attachments.first
    expect(attachment.filename).to eq("statement.pdf")
    expect(attachment.mime_type).to eq("application/pdf")
    expect(attachment.body.decoded).not_to be_empty
  end
end
```

Adapt the mailer arguments and attachment source to the application. If the mailer accepts a file path, ensure test setup uses a controlled fixture path and does not open arbitrary caller-supplied paths.

### 52.7 Separate enqueue assertions from actual delivery assertions

- At the request/service/job boundary, assert that the correct mailer and action are enqueued with the intended recipient/context. Use `have_enqueued_mail` when supported by the locked RSpec Rails version.
- In a mailer spec, call the mailer action and inspect the resulting `Mail::Message`; do not use a delivery assertion as a substitute for checking message content.
- When a test must execute the delivery job, use the Active Job test adapter and framework helpers to perform only the relevant enqueued mail. Then assert the resulting test delivery.
- Verify queue name, scheduled time, and priority only when they are part of the application's operational contract. Use time helpers rather than wall-clock sleeps.
- Assert no mail is enqueued for rejected, unauthorized, invalid, duplicate, or opted-out actions when that is the intended behavior.
- Be explicit about delivery semantics: `deliver_later` enqueues work; it does not prove successful provider delivery. `deliver_now` executes delivery in the current process. `deliver_later!` has different failure/perform-delivery semantics and must be tested deliberately if used.

```ruby
RSpec.describe "creating an invitation", type: :request do
  it "enqueues one invitation email" do
    expect do
      post invitations_path, params: { email: "guest@example.test" }
    end.to have_enqueued_mail(InvitationMailer, :invitation)
  end
end
```

The test requires the Active Job test adapter and RSpec Rails mailer matcher support. If either is absent in the locked environment, use the corresponding Rails helper or assert the delivery job contract directly without inventing a local matcher.

### 52.8 Test delayed delivery, queue selection, and job execution deterministically

- Assert delayed mail is scheduled with the correct timestamp/queue when scheduling is part of the behavior. Freeze/travel time to exact boundaries; do not sleep.
- Test that executing a queued mail delivery invokes the intended mailer action with persisted, serializable arguments and the current policy decision.
- Test deleted records, revoked access, changed email addresses, and changed notification preferences between enqueue and execution.
- Verify retry count, backoff, discard, and terminal failure state on the configured delivery job. Do not retry forever or enqueue duplicate compensation mail after an ambiguous provider outcome.
- Where delivery uses an outbox or a custom delivery job, test the outbox/job state machine and idempotency separately from the basic mailer rendering suite.
- Use `perform_enqueued_jobs` or the relevant RSpec Rails/Active Job helper around a narrow block; broad queue draining can execute unrelated jobs and obscure the source of a failure.

### 52.9 Test mailer callbacks and delivery suppression as observable behavior

- Cover `before_action`/`after_action` when they change message headers, templates, or attachments; cover `before_deliver`/`around_deliver`/`after_deliver` when they change or govern actual delivery.
- Assert the resulting message or durable business audit state rather than merely asserting that a callback method was called.
- Verify suppression rules for unsubscribed recipients, disabled notifications, invalid destinations, or policy blocks. A suppressed message should not be delivered; whether it should be enqueued is a separate product decision.
- Test that delivery callbacks do not create duplicate audit records or duplicate follow-up jobs when the delivery job is retried.
- Make callback order an assertion only if ordering is an explicit dependency in the application. Keep callback side effects small and recoverable.

### 52.10 Verify interceptors and observers without leaking global registration

- An interceptor changes a message before the delivery agent receives it; an observer reacts after delivery. Test each responsibility at the appropriate point.
- Cover staging/sandbox recipient rewriting and ensure production recipient behavior is not accidentally applied in test or development.
- Verify observers create only the intended audit/metric record and do not log message bodies, authentication tokens, reset links, or attachment contents.
- Register test interceptors/observers in a scoped manner and restore global registrations after the example. Avoid order-dependent tests that leave classes registered for later examples.
- Test preview interceptors separately when they intentionally transform preview output; a preview path is not evidence of successful delivery.

### 52.11 Isolate SMTP/provider adapters and exercise failure policy

- Keep the ordinary suite on the test delivery adapter. Provider-specific tests should use a fake adapter, local stub server, or HTTP request stubs, not real credentials or live provider accounts.
- Assert the provider request contract: recipient envelope, sender, headers, MIME payload, metadata/tags, and idempotency key where supported by the provider.
- Simulate authentication failure, throttling, timeout, connection reset, invalid recipient, 4xx/5xx responses, and malformed provider responses.
- Distinguish definite rejection from an ambiguous timeout after the provider may have accepted the message. An at-least-once job retry can produce duplicate emails; test the application's deduplication/reconciliation policy rather than assuming SMTP or a provider makes delivery exactly once.
- Verify `raise_delivery_errors`, `perform_deliveries`, and any custom delivery job behavior at the configured boundary. Treat `deliver_later!` specially because Rails documents that it uses bang delivery semantics.
- Test provider credentials/configuration are injected from test secrets or fakes and never printed in exception messages, logs, assertion diffs, or CI artifacts.

### 52.12 Test privacy, recipient eligibility, and header-injection defenses

- Test authorization and recipient eligibility before constructing or scheduling sensitive messages. A valid email address is not proof that the user may receive a specific record or attachment.
- Cover stale/changed email addresses, cross-tenant destinations, unsubscribed recipients, suppression lists, and revoked access according to the application's notification policy.
- Test CR/LF and control characters in any untrusted value used in subject, display name, reply address, custom headers, or generated URLs. Reject or safely normalize them before message construction.
- Verify secrets and personal data are not leaked through `to`, `cc`, `bcc`, `reply_to`, custom headers, URL query parameters, previews, logs, or exception reporting.
- Ensure unsubscribe URLs are recipient-scoped, signed or otherwise unforgeable according to the design, and cannot unsubscribe another user by editing an identifier.
- Prefer explicit allowlists and policy tests to tests that merely assert a malformed header raises a particular Mail gem exception.

### 52.13 Treat previews as a separate developer-facing contract

- Test that each important preview action returns the intended mailer message using synthetic fixtures. Preview data must not depend on a production database or real recipient address.
- Verify preview interceptors and preview paths only when the application customizes them.
- A preview test proves rendering and sample-data setup; it does not prove queueing, delivery, provider acceptance, or recipient authorization.
- Never expose real reset tokens, signed download URLs, secrets, or customer details in preview pages or committed preview fixtures.

### 52.14 Test fan-out, digest, and bulk notification behavior

- For multi-recipient workflows, assert recipient partitioning, tenant boundaries, per-recipient personalization, and expected enqueue counts. Avoid accidentally sending one recipient's private data to a group message.
- Test batching/chunking and rate-limit handling with bounded datasets. Assert no duplicate delivery-job scheduling across retries or overlapping batch runs when the application promises deduplication.
- Verify an individual invalid/suppressed recipient does not silently corrupt the entire batch unless all-or-nothing behavior is intentional.
- Test digest windows, recipient time zones, and cutoff boundaries with controlled time. Confirm messages include only records the recipient remains authorized to see.
- Do not assert a large number of identical job internals; assert the externally meaningful recipient set, grouping, and count.

### 52.15 Action Mailer review checklist

- [ ] Test adapter is isolated; no ordinary test can reach a live SMTP/provider endpoint.
- [ ] Message headers, recipient routing, and tenant context are correct.
- [ ] Multipart text and HTML parts contain consistent essential information.
- [ ] Parameterized mailers and serialized delivery arguments are covered.
- [ ] URL host/protocol, locale, and time-zone behavior are deterministic.
- [ ] Attachments and inline resources use correct names/types and are authorized.
- [ ] Enqueueing and delivery execution are tested as separate contracts.
- [ ] Delayed delivery, queue routing, retries, and failures are deterministic.
- [ ] Delivery callbacks, interceptors, observers, and suppression rules are covered where customized.
- [ ] Provider adapter contracts and ambiguous outcomes are tested without live credentials.
- [ ] Header injection, recipient privacy, opt-out, token leakage, and attachment authorization are covered.
- [ ] Previews use synthetic data and are not mistaken for delivery tests.
- [ ] Bulk mail fan-out is bounded, tenant-safe, and duplicate-aware.

## 53. Advanced Rails internationalization (I18n) and localization testing

Internationalization tests verify more than whether a translation key returns a string. They verify locale selection, request isolation, fallback policy, pluralization, interpolation, localized formatting, translated Rails conventions, and the security boundary around HTML-safe translations. Keep tests aligned with the application's supported locales and the actual I18n backend/gems in its lockfile.

### 53.1. Define the supported-locale contract

- Treat `I18n.available_locales`, the configured default locale, and `enforce_available_locales` as application policy. Test the actual policy rather than assuming every syntactically valid locale is supported.
- Verify accepted locale representations at the boundary: route parameter, query parameter, user preference, cookie/session, domain, or `Accept-Language` header—whichever the application actually supports.
- Test invalid, unsupported, missing, and malformed locale input. Assert the chosen policy (reject, redirect, or use the default) and verify that invalid user input never silently expands the supported-locale set.
- Test locale precedence when more than one source is present. A route locale may intentionally override a stored preference; encode that rule in a request spec.
- Avoid testing private controller methods when an HTTP request can prove the locale selection contract.

```ruby
RSpec.describe "localized pages", type: :request do
  it "renders the requested supported locale" do
    get root_path(locale: :fr)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Bienvenue")
  end

  it "rejects an unsupported locale" do
    expect do
      get root_path(locale: :zz)
    end.to raise_error(I18n::InvalidLocale)
  end
end
```

The second example is appropriate only when the application's configured policy raises `I18n::InvalidLocale`. If the application deliberately redirects or falls back, assert that public behavior instead.

### 53.2. Test request-scoped locale restoration and isolation

- Prefer application code based on `I18n.with_locale` around each request or operation. A direct assignment to `I18n.locale` can leak into later work on the same thread if it is not reliably restored.
- Test sequential requests with different locales in the same example or integration session. The second request must not inherit the first request's locale unless that persistence is an explicit product rule.
- Test the default-locale path as well as translated paths; it is common for a translated request to pass while an unlocalized route accidentally retains stale state.
- Assert restoration when the action raises. Locale cleanup is part of correctness, not just test hygiene.
- For threaded work, test the application's explicit propagation policy. Do not assume a locale automatically crosses a thread, process, job, or external queue boundary.

```ruby
RSpec.describe LocaleSwitcher do
  around do |example|
    original_locale = I18n.locale
    example.run
  ensure
    I18n.locale = original_locale
  end

  it "restores the previous locale after the scoped operation" do
    previous_locale = I18n.locale

    I18n.with_locale(:fr) do
      expect(I18n.locale).to eq(:fr)
    end

    expect(I18n.locale).to eq(previous_locale)
  end

  it "restores the locale when the operation raises" do
    previous_locale = I18n.locale

    expect do
      I18n.with_locale(:fr) { raise "failure" }
    end.to raise_error("failure")

    expect(I18n.locale).to eq(previous_locale)
  end
end
```

The around hook is a defensive test-suite boundary. It does not replace testing the application's own request/job locale scoping.

### 53.3. Verify translation lookup, completeness, and fallback policy

- Test user-visible output at the view/request boundary for representative high-value screens, not only raw key lookup.
- For required keys, use `I18n.exists?` or a project-owned translation audit to check each supported locale. Enumerate a deliberately maintained required-key set; do not require every locale file to contain every framework key.
- Test fallback only where configured. Assert both that a missing localized key resolves to the intended fallback and that a locale-specific override wins when present.
- Do not treat fallback as proof that a translation is complete. A fallback can hide an untranslated page. Add a completeness check for keys that must be translated before release.
- Include nested keys, interpolated keys, pluralized keys, and scope-relative keys in the audit. Keep the key inventory independent from the locale files when the purpose is to detect omissions.
- Test missing-translation behavior using the application's actual `raise_on_missing_translations` / backend exception policy. Avoid toggling global configuration per example without restoring it.

```ruby
RSpec.describe "required translations" do
  REQUIRED_KEYS = %w[
    navigation.home
    checkout.submit
    checkout.payment_failed
  ].freeze

  SUPPORTED_LOCALES = %i[en fr].freeze

  it "defines every required key in every release locale" do
    missing = SUPPORTED_LOCALES.flat_map do |locale|
      REQUIRED_KEYS.filter_map do |key|
        [locale, key] unless I18n.exists?(key, locale)
      end
    end

    expect(missing).to be_empty, "Missing translations: #{missing.inspect}"
  end
end
```

If fallback is intentionally part of the completeness contract, maintain two explicit sets: keys that must exist locally and keys that may resolve through the fallback chain.

### 53.4. Test fallback chains as ordered behavior

- Cover each supported regional variant and its intended fallback path, for example `fr-CA` to `fr` to the default locale, if that is the configured rule.
- Verify fallback order when more than one fallback contains a key. The first eligible source should win according to the configured backend.
- Verify that explicit locale-specific translations override fallback values.
- Test missing keys that are intentionally allowed to fall back separately from mandatory local translations.
- Avoid depending on implicit default fallback behavior: configure it deliberately and assert its observable result.

```ruby
RSpec.describe "regional translation fallback" do
  it "uses the regional translation before the language fallback" do
    expect(I18n.t("date.formats.short", locale: :fr_CA)).to eq("%d/%m/%Y")
  end

  it "uses the default locale only for keys absent from the regional chain" do
    expect(I18n.t("shared.application_name", locale: :fr_CA)).to eq("Example")
  end
end
```

The key/value examples above must be replaced with keys and expected values that exist in the application's actual locale dictionaries and fallback configuration.

### 53.5. Exercise pluralization boundaries for every language family

- Test `count: 0`, `1`, `2`, and relevant larger values for each pluralized message. Include category boundaries such as 3, 5, 11, 21, 100, or decimal values where the locale's rules and product domain require them.
- Do not apply English `one`/`other` expectations to every language. Some languages use more categories; the default I18n backend does not automatically provide every locale's full grammatical rule set.
- Test the actual configured pluralization backend and locale data (for example, the project's selected `rails-i18n` or custom rule dependency).
- Ensure `count` is interpolated as the same value used for category selection. Include boundary and invalid-count cases where the application accepts untrusted input.
- Cover zero-specific messages only when the locale dictionary and product copy define them.

```ruby
RSpec.describe "inbox pluralization" do
  it "uses the singular form for one message" do
    expect(I18n.t("inbox.messages", count: 1, locale: :en)).to eq("1 message")
  end

  it "uses the plural form for multiple messages" do
    expect(I18n.t("inbox.messages", count: 3, locale: :en)).to eq("3 messages")
  end
end
```

For locales with complex rules, build a table of counts and expected strings from approved linguistic requirements. Do not write a generic test that assumes all non-English locales have the same plural categories.

### 53.6. Test interpolation, missing variables, and escaping

- Verify interpolation for user names, counts, dates, URLs, and other dynamic values. Include punctuation, Unicode, whitespace, and long values where they affect layout or output.
- Test missing interpolation variables against the configured exception handler. A missing variable should not silently produce misleading user-facing text.
- Assert that dynamic user-controlled values are escaped when rendered through HTML-safe translation helpers.
- Treat translation strings ending in `_html` or named `html` as trusted application content. Review who can modify locale files; translation catalogs must not become an untrusted content channel.
- Verify that passing an already HTML-safe value does not bypass the application's sanitization policy. Test malicious tags, event-handler attributes, script URLs, and malformed markup at the actual rendering boundary.
- Do not use `raw` merely to make a translation test pass.

```ruby
RSpec.describe "localized greeting", type: :request do
  it "escapes an interpolated user name in an HTML translation" do
    user = create(:user, name: '<img src=x onerror="alert(1)">')
    sign_in(user)

    get profile_path(locale: :en)

    expect(response.body).to include("&lt;img")
    expect(response.body).not_to include('<img src=x onerror=')
  end
end
```

Use the application's authentication helper and view structure. The important assertion is the escaping boundary, not the particular markup in this illustration.

### 53.7. Verify localized dates, times, numbers, and currency

- Use fixed instants and explicit time zones. Assert the displayed result, not the host machine's local time zone.
- Separate locale formatting from time-zone conversion: a locale controls conventions and names; the selected `Time.zone` controls the displayed zone/offset.
- Test date boundaries around midnight, month/year rollover, leap day, daylight-saving transitions where relevant, and ambiguous/nonexistent local times.
- Test decimal separators, grouping separators, currency placement, precision, negative values, and rounding. Use the application's configured currency/number helpers and approved locale formats.
- Avoid brittle assumptions based on system locale or operating-system locale packages. Rails formatting should be exercised through the I18n/Active Support APIs the application actually uses.

```ruby
RSpec.describe "localized invoice formatting" do
  it "formats the same instant with the requested locale and time zone" do
    instant = Time.utc(2026, 3, 1, 12, 0, 0)

    formatted = I18n.with_locale(:en) do
      Time.use_zone("Asia/Kolkata") do
        I18n.l(instant.in_time_zone, format: :short)
      end
    end

    expect(formatted).to eq("Mar 01, 05:30 PM")
  end
end
```

The expected string is only valid if the application's `:short` format is defined that way. Prefer an app-owned format fixture and assert its exact contract.

### 53.8. Cover translated model, validation, and form metadata

- Test translated model names, attribute labels, enum labels, and validation messages where Rails I18n conventions are used.
- Verify that form labels and validation summaries use the expected locale, not merely that a model's `errors` collection contains a translated string.
- Test custom full-message formats only when the app enables the corresponding Active Model configuration.
- Keep application-content translation (a user's multilingual article title/body) separate from interface localization (the label for “Title”). They are different data models and need different tests.
- For translated-attribute gems or custom backends, test persistence, query, fallback, uniqueness, validation, and locale switching using that dependency's own contract. Do not infer database-backed translation behavior from ordinary `I18n.t` tests.

```ruby
RSpec.describe User do
  it "returns the localized attribute label" do
    label = I18n.with_locale(:fr) do
      User.human_attribute_name(:email)
    end

    expect(label).to eq("Adresse e-mail")
  end

  it "localizes validation errors" do
    user = User.new(email: "invalid")

    I18n.with_locale(:fr) { user.valid? }

    expect(user.errors.full_messages).to include("Adresse e-mail n'est pas valide")
  end
end
```

The sample strings are application-specific. Match the actual locale dictionary and custom validation configuration.

### 53.9. Test localized routes, links, redirects, and canonical URLs

- Verify that generated links preserve the active locale when locale is encoded in path segments, query parameters, or domain names.
- Test redirects, pagination links, nested resources, form actions, and back-navigation—not just the initial localized page.
- Verify that the default locale follows the intended URL policy (prefixed or unprefixed) and that unsupported locale segments are rejected or redirected consistently.
- Test route helpers and externally visible URLs with request/system specs. A route helper's unit-level output does not prove middleware/controller locale selection.
- Verify canonical URL and alternate-language metadata when the application publishes them. Ensure a locale switch does not retain unsafe or irrelevant query parameters.

### 53.10. Test localized views, templates, and content negotiation

- When Rails localized template variants are used, test both the locale-specific template and the generic fallback template.
- Cover `Accept-Language` negotiation only if supported. Test quality values, multiple language tags, unsupported tags, and default behavior using representative real headers.
- Verify locale selection precedence across route, profile, cookie/session, domain, and header when several are present.
- Assert response content and response status at request/system boundaries. Avoid brittle comparisons of the entire HTML document when only translated content is relevant.

### 53.11. Verify Unicode, encoding, normalization, and text direction

- Include accents, combining characters, non-Latin scripts, right-to-left text, emoji, and mixed-direction strings in persistence, search, display, and export tests where the product supports them.
- Distinguish byte length, code-point length, grapheme-cluster length, and user-visible character count. Validate against the product's chosen rule, not Ruby `String#length` by assumption.
- Test Unicode normalization only when the application explicitly normalizes input or compares normalized content. Do not assume every database or I18n backend normalizes strings automatically.
- Verify encoding round trips at HTTP, database, mailer, CSV/PDF/export, and background-job boundaries.
- Test bidirectional isolation and rendering when user-controlled text can be embedded in a different-direction interface. Include layout/system tests for RTL behavior; string equality alone cannot prove visual correctness.

### 53.12. Test locale isolation in jobs, mailers, threads, and async workflows

- State whether locale is passed explicitly, stored in a job argument, derived from a user preference, or captured through an application context. Test the chosen contract.
- Enqueue a job under one locale and execute it under another to prove whether the intended locale comes from enqueue time or execution time.
- Verify mail subject, body, date/number formatting, and generated URLs under the intended locale and time zone.
- Assert that `ensure`/scoped locale handling restores the previous locale after exceptions and retries.
- For parallel tests, avoid mutating global backend translations or global locale configuration. Use isolated locale fixtures, process-safe setup, and restoration.
- Test concurrent requests with different locales where the server/runtime supports the concurrency model. Assert that one request's output never contains another request's locale.

### 53.13. Validate translation catalog loading and backend behavior

- Test locale file syntax and loadability in CI. A YAML parse success does not prove the nested translation structure or required keys are correct.
- Test duplicate/overwritten keys, unexpected locale files, backend reload behavior, and lazy loading only when the application relies on those behaviors.
- If using an alternate backend (database, gettext, custom), add adapter contract tests for lookup, fallback, reload/cache invalidation, interpolation, pluralization, and backend outages.
- Test release packaging includes every required locale file. A production image that omits translations can pass tests that run from the repository checkout.
- Prefer a catalog lint/audit tool for broad key consistency and use RSpec for business-critical observable behaviors and policy enforcement.

### 53.14. RSpec structure and isolation patterns

- Put public HTTP locale behavior in request specs, browser rendering in system specs, model labels/validation behavior in model specs, and backend/custom adapter behavior in focused unit/contract specs.
- Use shared examples only for genuinely common locale contracts; pass locale and expected values as explicit parameters.
- Avoid changing `I18n.backend`, `I18n.fallbacks`, `I18n.available_locales`, or global exception handlers in shared examples without restoring the exact previous state.
- Keep fixtures explicit and deterministic. Avoid tests that rely on host locale, current date, implicit timezone, or external translation service availability.
- Failure messages should identify the locale, key, expected fallback, and actual result.

### 53.15. Review checklist

- [ ] Supported locales and invalid-locale policy are explicit and tested.
- [ ] Locale source precedence matches the product contract.
- [ ] Locale state is scoped and restored across requests and failures.
- [ ] Required translations are checked independently from allowed fallback keys.
- [ ] Fallback order and locale overrides are verified.
- [ ] Pluralization tests use locale-specific categories and boundary counts.
- [ ] Interpolation errors and HTML escaping are covered.
- [ ] Date/time formatting is tested with explicit instants and time zones.
- [ ] Number/currency formatting matches approved locale conventions.
- [ ] Rails model labels, validation errors, forms, and localized views are covered.
- [ ] Localized routes and redirects preserve locale safely.
- [ ] Unicode, normalization, bidi, and export boundaries are tested where relevant.
- [ ] Jobs, mailers, and concurrent requests follow an explicit locale propagation policy.
- [ ] Locale catalogs are included and validated in the release artifact.

## 54. Advanced Active Record Encryption and sensitive-data persistence testing

Active Record Encryption tests must prove both the application contract and the confidentiality boundary. A passing round-trip test alone is insufficient: it can miss plaintext leakage through logs, SQL binds, errors, exports, indexes, fixtures, or operational tooling. Keep cryptographic implementation tests separate from application-level behavior, and use non-production test keys.

### 54.1 Test the declared encrypted-attribute contract

For every encrypted attribute, verify the model declaration, read/write behavior, validation behavior, and persistence round trip. Prefer observable behavior over assertions against Rails' internal ciphertext format.

```ruby
RSpec.describe Customer, type: :model do
  it 'round-trips an encrypted tax identifier' do
    customer = described_class.create!(tax_identifier: 'TEST-1234')

    expect(customer.reload.tax_identifier).to eq('TEST-1234')
  end

  it 'does not expose the plaintext in the stored attribute' do
    customer = described_class.create!(tax_identifier: 'TEST-1234')

    expect(customer.reload.read_attribute_before_type_cast(:tax_identifier)).not_to eq('TEST-1234')
  end
end
```

Do not assert a fixed ciphertext. Encryption output can change with keys, nonces, framework versions, and encryption mode. If the application deliberately uses deterministic encryption for lookup, test equality/search semantics without freezing ciphertext bytes.

### 54.2 Deterministic versus non-deterministic encryption

Test deterministic encrypted attributes for the exact query operations the application relies on. Test non-deterministic attributes for confidentiality and round-trip behavior, not equality of ciphertext.

```ruby
RSpec.describe User, type: :model do
  it 'finds a record through the supported deterministic lookup' do
    user = described_class.create!(email: 'person@example.test')

    expect(described_class.find_by(email: 'person@example.test')).to eq(user)
  end

  it 'does not rely on ciphertext equality for non-deterministic data' do
    first = described_class.create!(private_note: 'same text')
    second = described_class.create!(private_note: 'same text')

    expect(first.reload.private_note).to eq('same text')
    expect(second.reload.private_note).to eq('same text')
  end
end
```

Avoid asserting that two randomized ciphertexts must differ: randomness makes collision extraordinarily unlikely, but that is not a sound application contract. Instead assert that the application does not query or index the non-deterministic field as if it were deterministic.

### 54.3 Query, uniqueness, and case-folding semantics

Exercise only the query operators supported by the configured Rails encryption mode and schema. Cover case sensitivity, normalization, uniqueness validation, database unique indexes, and legacy rows. A model validation is not a substitute for a database constraint under concurrent writes.

```ruby
RSpec.describe Account, type: :model do
  it 'enforces the application email lookup contract' do
    account = described_class.create!(email: 'Owner@Example.test')

    expect(described_class.find_by(email: 'Owner@Example.test')).to eq(account)
  end

  it 'rejects a duplicate according to the configured normalization policy' do
    described_class.create!(email: 'owner@example.test')

    duplicate = described_class.new(email: 'owner@example.test')
    expect(duplicate).not_to be_valid
    expect(duplicate.errors.of_kind?(:email, :taken)).to be(true)
  end
end
```

If case-insensitive lookup is required, state whether normalization happens before encryption, through Rails' support options, or in a separate normalized attribute. Test the exact configured behavior rather than assuming encrypted values support arbitrary SQL functions, `LIKE`, ordering, or range comparisons.

### 54.4 Key configuration and environment isolation

Use dedicated test credentials and deterministic test configuration. Never copy production keys into CI, fixtures, snapshots, examples, or developer test setup. Assert required configuration is present at boot and fail closed when encryption cannot initialize. When a test must compare against a production-key reference, provide a precomputed SHA-256 digest through a protected CI variable; compare booleans so RSpec failure output cannot print raw key values.

```ruby
require "digest"

RSpec.describe 'Active Record Encryption configuration' do
  it 'does not use production credentials in the test environment' do
    test_key = Rails.application.credentials.dig(:active_record_encryption, :primary_key)
    production_key_digest = ENV.fetch('PRODUCTION_ENCRYPTION_PRIMARY_KEY_SHA256')

    expect(test_key).to be_present
    # Compare booleans so RSpec failure output never renders either key value.
    expect(Digest::SHA256.hexdigest(test_key) == production_key_digest).to be(false)
  end
end
```

Prefer checking an explicit environment policy or injected key provider over comparing secret values in a test report. Do not print secrets on assertion failure. Keep test keys out of committed logs and generated artifacts.

### 54.5 Key rotation and previous schemes

Test rotation as a compatibility workflow: data written with an old scheme remains readable while that scheme is configured; new writes use the active scheme; migration/re-encryption changes are bounded and observable; and old schemes are removed only after verification. Avoid assuming rotation automatically rewrites every historical row.

```ruby
RSpec.describe 'encrypted data key rotation' do
  it 'continues reading legacy ciphertext during the transition' do
    record = LegacyEncryptedRecord.create!(secret: 'legacy-value')

    expect(record.reload.secret).to eq('legacy-value')
  end
end
```

Use versioned, non-production fixtures generated by a controlled test key set when compatibility with historical ciphertext is a requirement. A fixture created with the current test key does not prove old-key compatibility. Verify the rotation job's batching, retry, progress, and idempotency separately.

### 54.6 Encryption context, tenant boundaries, and key separation

Where the application uses per-tenant keys or encryption context, test that data encrypted under one context cannot be transparently decrypted or treated as belonging to another. Verify tenant selection is server-derived and cannot be overridden by untrusted request parameters.

```ruby
RSpec.describe TenantSecret do
  it 'does not resolve another tenant context as the current tenant' do
    first = create(:tenant_secret, tenant: create(:tenant, slug: 'alpha'), value: 'alpha-only')
    second_tenant = create(:tenant, slug: 'beta')
    previous_tenant = Current.tenant

    Current.set(tenant: second_tenant) do
      expect(described_class.where(tenant: Current.tenant)).not_to include(first)
    end

    expect(Current.tenant).to eq(previous_tenant)
  end
end
```

This is an application isolation test, not proof that a particular key-management service provides cryptographic tenant separation. Add adapter-level tests for the key provider and authorization tests for tenant access.

### 54.7 Serialization, encrypted attributes, and schema evolution

Exercise encrypted attributes through supported serializers, API representations, background-job arguments, and database reloads. Assert that plaintext is exposed only to authorized application code and only in explicitly permitted representations. Test migrations against rows written before and after encryption was enabled.

```ruby
RSpec.describe UserExporter do
  it 'omits encrypted secrets from the public export' do
    user = create(:user, recovery_code: 'private-code')

    payload = described_class.new(user).as_json

    expect(payload).not_to have_key('recovery_code')
    expect(payload.to_json).not_to include('private-code')
  end
end
```

Do not pass plaintext secrets in job arguments when a record identifier or opaque reference is sufficient. Test serialization boundaries explicitly, including error payloads and audit events.

### 54.8 Plaintext leakage in logs, SQL, errors, and instrumentation

Exercise failure paths as well as successful writes. Capture application logs and notifications at the boundary where sensitive values could leak. Avoid brittle assertions against complete log lines; assert that known test sentinels are absent and safe metadata remains available.

```ruby
require "stringio"

RSpec.describe 'encrypted attribute redaction' do
  it 'does not log plaintext during an encrypted-attribute update' do
    record = create(:user, recovery_code: 'SENTINEL-OLD-SECRET')
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output)
    allow(Rails).to receive(:logger).and_return(logger)

    record.update!(recovery_code: 'SENTINEL-NEW-SECRET')

    expect(record.reload.recovery_code).to eq('SENTINEL-NEW-SECRET')
    logger.flush
    expect(output.string).not_to include('SENTINEL-OLD-SECRET', 'SENTINEL-NEW-SECRET')
  end
end
```

Where SQL instrumentation is captured, inspect both SQL text and bind metadata. Do not assume encryption alone redacts application logs, exception messages, request parameters, tracing attributes, or third-party error reports.

### 54.9 Failure modes and tamper handling

Cover missing keys, invalid ciphertext, unsupported message versions, corrupt payloads, and unavailable key providers. Define whether the application raises, returns a controlled error, quarantines a record, or blocks the request. Never silently replace unreadable encrypted data with an empty value.

```ruby
RSpec.describe EncryptedProfile do
  it 'surfaces unreadable encrypted data as a controlled failure' do
    profile = create(:encrypted_profile)
    connection = described_class.connection
    table = connection.quote_table_name(described_class.table_name)
    column = connection.quote_column_name('secret')
    primary_key = connection.quote_column_name(described_class.primary_key)
    ciphertext = connection.quote('not-valid-ciphertext')
    record_id = connection.quote(profile.id)

    # Write malformed ciphertext below the Active Record type-casting layer.
    connection.execute(<<~SQL)
      UPDATE #{table}
      SET #{column} = #{ciphertext}
      WHERE #{primary_key} = #{record_id}
    SQL

    profile.reload
    expect { profile.secret }
      .to raise_error(ActiveRecord::Encryption::Errors::Decryption)
  end
end
```

The exact exception class and failure policy depend on Rails version and application handling. Prefer testing the public application error contract where exceptions are translated.

### 54.10 Migration and rollout tests

Test encryption rollout in phases: schema preparation, dual-read compatibility, new encrypted writes, historical data backfill, verification, and removal of legacy plaintext. Include interrupted batches, reruns, partial failures, and rollback limitations. A database migration test should verify both schema and representative data behavior; do not rely only on migration version advancement.

### 54.11 Review checklist

- [ ] Every encrypted field has round-trip and authorization coverage.
- [ ] Deterministic lookup tests match supported query semantics.
- [ ] Randomized ciphertext is not treated as a stable public contract.
- [ ] Test keys are isolated from production credentials.
- [ ] Historical ciphertext fixtures prove previous-scheme readability where required.
- [ ] Rotation/backfill jobs are resumable, bounded, and idempotent.
- [ ] Tenant and encryption-context selection is server-controlled.
- [ ] Plaintext sentinels are absent from logs, SQL instrumentation, errors, exports, and job payloads.
- [ ] Corrupt or undecryptable values fail safely and visibly.
- [ ] Database constraints cover concurrency-sensitive uniqueness rules.
- [ ] Framework-version-specific behavior is verified against the application's locked Rails version.

## 55. Advanced Rails credentials, secrets, and key-management testing

### 55.1. Define the configuration contract before testing it

Treat a secret as a value with an owner, purpose, environment, rotation policy, and access boundary. Tests should establish which source wins when a value may come from Rails encrypted credentials, environment variables, or a dedicated secret manager. Do not rely on undocumented precedence or test the internals of `Rails.application.credentials`.

Cover these contracts:

- Required and optional credentials, including absent, blank, malformed, and wrong-type values.
- Environment-specific credentials and production-versus-test separation.
- A deliberate precedence policy for environment overrides versus encrypted credentials.
- Boot-time behavior when a required secret is unavailable; fail closed with a useful configuration error.
- Secret-manager adapters: lookup, version selection, timeout, throttling, permission denial, unavailable service, and recovery.
- Secret rotation with an overlap period in which old and new credentials may both be accepted.
- Key-purpose separation: encryption, signing, webhook verification, database access, and third-party API authentication must not be silently interchangeable.

### 55.2. Test configuration behavior without depending on real secret material

Use clearly synthetic test values. Do not copy a production credential into fixtures, test logs, snapshots, exception messages, or CI variables. A small configuration object is easier to test than calling Rails credentials throughout domain code.

```ruby
RSpec.describe Payments::GatewayConfiguration do
  it "exposes the configured test endpoint and key" do
    configuration = described_class.new(
      endpoint: "https://gateway.test.invalid",
      api_key: "test-key-not-a-real-secret"
    )

    expect(configuration.endpoint).to eq("https://gateway.test.invalid")
    expect(configuration.api_key).to eq("test-key-not-a-real-secret")
  end

  it "rejects a missing required key" do
    expect do
      described_class.new(endpoint: "https://gateway.test.invalid", api_key: nil)
    end.to raise_error(Payments::ConfigurationError)
  end
end
```

The example tests the application's configuration contract, not Rails encryption. Keep a separate, narrowly scoped integration test for reading the intended test credentials file or environment-specific credential set.

### 55.3. Isolate `ENV` and credential selection

When code reads `ENV`, set only the required key and restore the original value in `ensure` or use a project helper that guarantees restoration. Avoid mutating process-wide environment state in parallel examples unless each worker has an isolated process.

```ruby
RSpec.describe Payments::CredentialResolver do
  around do |example|
    original = ENV["PAYMENTS_API_KEY"]
    begin
      ENV["PAYMENTS_API_KEY"] = "test-override"
      example.run
    ensure
      ENV["PAYMENTS_API_KEY"] = original
    end
  end

  it "uses the documented environment override" do
    resolver = described_class.new(credentials: { payments: { api_key: "credential-key" } })

    expect(resolver.api_key).to eq("test-override")
  end
end
```

Test both presence and absence of overrides, and assert the selected source where source selection is itself a contract. Do not assert Rails private cache state or mutate credential internals.

### 55.4. Verify master-key and encrypted-file failure boundaries

Use a temporary application or isolated subprocess for tests that exercise encrypted credential files. Cover a missing key, incorrect key, unreadable file, malformed encrypted payload, and a valid key/file pair. Never overwrite the consuming application's real `config/master.key` or environment-specific credentials during a test.

- Keep `RAILS_MASTER_KEY` out of committed files and test output.
- Verify boot fails clearly when a mandatory key is absent; do not silently fall back to an empty secret.
- Ensure development/test keys cannot decrypt production credentials unless the system intentionally uses the same key material (which should be a reviewed design decision).
- Confirm test commands do not invoke interactive credential editing or reveal decrypted content in logs.
- Prefer temporary directories, child processes, and synthetic credentials for filesystem/boot tests.

### 55.5. Test rotation as a protocol, not as a string replacement

Rotation is often a multi-deployment process. Test the actual compatibility window:

1. Existing data/messages signed or encrypted with the old key remain readable or verifiable during the transition when policy requires it.
2. New writes use the new active key after the activation boundary.
3. Old keys are rejected only after dependent data has been re-encrypted, expired, or deliberately invalidated.
4. Invalid, unknown, or revoked key identifiers fail closed.
5. A failed rotation/backfill can resume without corrupting already migrated records.

For signed tokens, assert purpose, expiry, audience, and key identifier as well as signature validity. For encrypted data, coordinate with the Active Record Encryption tests in section 55; credentials/key-management tests should prove key delivery and lifecycle rather than duplicate ciphertext assertions.

### 55.6. Prove secret redaction across observability and user-facing boundaries

Use a unique synthetic canary value and force representative failures. Assert that the canary is absent from captured logs, error reports, rendered exceptions, job arguments, notification payloads, HTTP debug output, and test failure diagnostics. Avoid logging entire configuration objects.

The example below intentionally relies on a host-provided `failing_transport` fixture. Define it with the application's actual `Payments::GatewayClient` transport contract (prefer a verifying double or a small fake); the transport method and response type are application-owned and should not be invented in a generic handbook example. Without that fixture, the excerpt is illustrative rather than a standalone executable spec.

```ruby
RSpec.describe Payments::GatewayClient do
  it "does not expose a configured key in a failure message" do
    secret = "synthetic-secret-canary-9481"
    client = described_class.new(api_key: secret, transport: failing_transport)

    expect { client.charge(amount: 100) }.to raise_error(Payments::GatewayUnavailable) { |error|
      expect(error.message).not_to include(secret)
    }
  end
end
```

The fake transport should be a real test double for the external boundary, not a stub of the code that performs redaction. Also test safe diagnostic context: provider name, request correlation ID, and error category may be useful without revealing authorization headers or request bodies.

### 55.7. CI and release checks

- Boot the test environment without production credentials or production secret-store access.
- Verify CI injects only the minimum test secrets required by the job.
- Ensure secret values are masked in CI logs, while remembering masking is not a substitute for avoiding output.
- Test credential file presence/format without printing decrypted content.
- Run a clean-process boot test to detect hidden reliance on a developer's local master key.
- Keep a separate deployment smoke test for secret-store permissions and rotation readiness; do not grant the unit-test job production access.

### 55.8. Review checklist

- [ ] Secret source and precedence are explicit and tested.
- [ ] Test credentials and keys are synthetic and environment-isolated.
- [ ] Missing/invalid credentials fail closed with safe diagnostics.
- [ ] ENV and global configuration are restored after each example.
- [ ] Rotation and old-key retirement boundaries are covered.
- [ ] Secret canaries never appear in logs, exceptions, snapshots, or CI output.
- [ ] Test processes cannot access production secret stores.
- [ ] Rails behavior is verified against the locked Rails version.

## 56. Advanced database migration, schema evolution, and production-safe migration testing

### 56.1. Separate migration correctness from application behavior

A migration is a versioned database transition, not an ordinary model unit. Test it against an isolated database or schema with the same database engine and relevant version family as production. SQLite passing does not prove PostgreSQL or MySQL DDL, lock, constraint, collation, or index behavior.

Cover:

- Fresh database creation from the checked-in schema dump.
- Upgrade from representative historical schema versions.
- Forward migration and rollback where rollback is genuinely supported.
- Schema dump changes and migration version bookkeeping.
- Foreign keys, unique/check constraints, indexes, nullability, defaults, precision, and collation.
- Database-specific DDL, lock behavior, concurrent index creation, and timeout policy.
- Multi-step rollout compatibility between old and new application versions.

### 56.2. Test migration behavior in a disposable database

Do not run destructive migration tests against the developer's configured database or the suite's shared test schema. Use a temporary database/schema, disposable service, or a dedicated CI database. The connection used by the migration must point at that disposable target, and the helper must restore the original connection. Verify setup and teardown in `ensure`; include a failure-path test that proves the temporary resource is removed after a migration error.

```ruby
RSpec.describe "AddReferenceToInvoices migration" do
  it "creates the expected foreign key and index" do
    # This app-owned helper must switch ActiveRecord::Base to a disposable DB,
    # run teardown in ensure, and restore the original connection afterwards.
    with_disposable_migration_database do |connection|
      migration = AddReferenceToInvoices.new
      migration.migrate(:up)

      expect(connection.column_exists?(:invoices, :account_id)).to be(true)
      expect(connection.index_exists?(:invoices, :account_id)).to be(true)
      expect(connection.foreign_key_exists?(:invoices, :accounts)).to be(true)
    end
  end
end
```

This is an illustrative isolated-schema test. `with_disposable_migration_database` is an app-owned support helper that must switch the Active Record connection to a new disposable database/schema and restore it in `ensure`; it is not a Rails built-in. The migration class and table names must match the project, and the base schema must be prepared before the migration runs. Never execute this sample against the main test database. Add a separate support-helper spec that forces the migration to raise and proves that the original connection is restored and the disposable database/schema is removed in the failure path.

### 56.3. Reversibility and irreversible operations

For reversible migrations, test both directions and assert the resulting schema and representative data. For intentionally irreversible operations, assert that rollback raises the expected migration error and document the manual recovery path. Do not claim a destructive data transform is reversible merely because `down` recreates the old column.

- Check `change` inference for supported operations.
- Check explicit `up`/`down` for transformations requiring direction-specific logic.
- Preserve data invariants when renaming or splitting columns.
- Test null/default transitions with existing rows.
- Test foreign-key creation when historical orphan rows exist.
- Verify duplicate historical values are handled before adding uniqueness constraints.

### 56.4. Test expand/contract deployment compatibility

Large schema changes should usually be deployed in compatible phases. Test the states that coexist during rollout:

1. Expand: add a nullable/new representation without removing the old one.
2. Dual compatibility: old application code still reads/writes safely; transitional code handles both forms.
3. Backfill: records are transformed in bounded, restartable batches.
4. Switch: reads use the new representation after verification.
5. Contract: old code paths and columns are removed only after all relevant application versions have moved on.

Use representative old/new serialized payloads and records in compatibility tests. Include rollback at each deployment boundary, not just migration rollback.

### 56.5. Backfill correctness and operational safety

A backfill should be idempotent, bounded, observable, restartable, and safe when rows change during processing. Test:

- Re-running a completed batch does not duplicate or corrupt data.
- Null, malformed, legacy, and already-migrated rows.
- Batch cursor progress and stable ordering.
- Concurrent application writes and stale source values.
- Checkpoint persistence only after successful batch completion.
- Failure halfway through and restart from the last safe checkpoint.
- No unbounded `find_each` callback storm or giant transaction.
- Rate/lock limits and dry-run reporting where supported.

### 56.6. Adapter-specific DDL, lock, and timeout tests

Use the production adapter in CI for behavior that depends on it. Examples include PostgreSQL concurrent indexes (which require migration transaction handling to be disabled), lock acquisition timeouts, enum changes, JSON defaults, partial indexes, and constraint validation. MySQL online DDL and lock algorithms have their own semantics. Keep generic schema contract tests separate from adapter-specific tests.

Integrate tools such as Strong Migrations as a guardrail, not as proof that a migration is safe at production data volume. Test application-specific checks and review every explicit safety override.

### 56.7. Schema drift and migration history

- Build a fresh database from the schema dump and compare required schema objects.
- Ensure schema dump changes are committed with migrations.
- Detect a migration present in code but absent from the expected migration table.
- Detect edits to already-deployed migrations through review/CI policy.
- Test migration ordering and duplicate timestamps/names.
- Verify multiple database migration paths independently.
- Confirm seed data is not required to make schema creation succeed.

### 56.8. Review checklist

- [ ] Destructive migration tests run only in disposable databases.
- [ ] Production database engine/version is represented in CI.
- [ ] Existing-row and historical-data cases are covered.
- [ ] Forward, rollback, and irreversible paths are explicit.
- [ ] Backfills are bounded, idempotent, restartable, and race-aware.
- [ ] Expand/contract compatibility includes mixed application versions.
- [ ] Lock, timeout, index, and constraint behavior is adapter-tested.
- [ ] Schema dumps and all database paths are verified.

## 57. Advanced multi-database, sharding, replica, and connection-switching testing

### 57.1. Test database routing as a correctness and isolation contract

When an application uses more than one database, test the configured connection owner, role, and shard for each model path. Do not infer routing from the model name or from a request verb alone. Include read/write roles, replicas, horizontal shards, separate abstract connection classes, and any custom resolver or selector middleware.

Cover:

- Writes always reach the intended writer; read-only paths use the intended reader when eligible.
- Read-after-write consistency and the configured sticky-writer window.
- Replica lag and stale reads, including the user-visible policy for sensitive reads.
- Tenant-to-shard resolution, unknown tenant behavior, and cross-tenant denial.
- `prevent_writes` behavior in reading contexts.
- Restoration of role/shard after normal completion and exceptions.
- Connection-pool exhaustion, unavailable replicas, failover, and recovery.
- Cross-database joins/transactions: do not assume a transaction spans independent connection pools.

### 57.2. Verify role switching within a bounded block

Use the application's abstract connection class and a real configured reading role in integration tests. `connected_to` scopes the switch and should restore the prior context after the block.

```ruby
RSpec.describe "read-only database routing" do
  it "uses the reading role inside the block and restores the writer afterward" do
    expect do
      ApplicationRecord.connected_to(role: :reading, prevent_writes: true) do
        expect(ApplicationRecord.current_role).to eq(:reading)
        expect { Account.create!(name: "must-not-write") }
          .to raise_error(ActiveRecord::ReadOnlyError)
      end
    end.not_to raise_error

    expect(ApplicationRecord.current_role).to eq(:writing)
  end
end
```

Adapt role names and error behavior to the Rails version and connection configuration. The database user for the replica should also be configured read-only; Rails' query guard is not a substitute for database permissions.

### 57.3. Test shard routing and tenant boundaries

Seed distinguishable records on two shards. Exercise the actual resolver/middleware path and prove that tenant A cannot read or mutate tenant B's data by changing a host, header, job argument, or request parameter. Test missing/unknown tenant resolution and ensure the system fails closed rather than silently falling back to the default shard.

Use a shard lock where tenant isolation requires it. Verify a request/job cannot switch shards halfway through a tenant-scoped operation unless that behavior is an explicit and reviewed requirement.

### 57.4. Read-after-write, replica lag, and failover

A replica may lag. Test the application's declared consistency policy rather than requiring impossible instantaneous replication from every adapter. Examples include:

- A just-written record is read from the writer during a stickiness window.
- A stale replica response is acceptable only for explicitly stale-tolerant reads.
- Critical authorization, balance, and ownership decisions are not made from stale data.
- Replica failure falls back to the writer only when configured; otherwise a bounded, observable error is returned.
- Failover restores routing and does not leak the prior role/shard into another request.

Prefer controlled replica fixtures or a deterministic lag simulator. Do not use arbitrary sleeps to wait for replication.

### 57.5. Cross-database consistency

Rails transactions are scoped to a database connection. Test workflows that write to two databases for partial success, retry, idempotency, and compensation/outbox behavior. Do not assert atomic rollback across independent databases unless a separate distributed transaction mechanism actually provides it.

### 57.6. Parallel and lifecycle isolation

Each parallel worker needs isolated database names/schemas and shard-specific fixtures. Test cleanup across all configured databases, not only the primary. Ensure connection role/shard state is restored after exceptions and jobs. Avoid using `connecting_to` as a request-scoped substitute for a block-scoped `connected_to`.

### 57.7. Database task and migration coverage

Verify create/drop/migrate/prepare tasks include every configured database and migration path. Test schema dumps separately and ensure a fresh environment can initialize all shards. Do not let a passing primary schema mask a missing secondary or engine schema.

### 57.8. Review checklist

- [ ] Each model uses the intended database, role, and shard.
- [ ] Writer/reader policy and stale-read tolerance are explicit.
- [ ] Read-only access is enforced by Rails and database permissions.
- [ ] Tenant routing cannot be influenced by untrusted caller input.
- [ ] Role/shard context restores after exceptions and job execution.
- [ ] Cross-database workflows handle partial failure and retry.
- [ ] All databases and shards participate in setup, cleanup, and CI.

## 58. Advanced Rails authorization policy and permission-regression testing

### 58.1. Define the authorization matrix first

For each protected resource, document the actor, action, resource state, tenant/organization, ownership, and expected decision. Include unauthenticated, anonymous, ordinary, elevated, suspended, revoked, and cross-tenant actors. A policy unit test is not sufficient if the controller, GraphQL resolver, job, export, or serializer can bypass it.

Test at least:

- Object actions: read, create, update, delete, publish, approve, export, and administrative operations.
- Collection scopes: only authorized records are returned; pagination and counts do not leak excluded records.
- Field-level rules: sensitive attributes are not exposed or writable when access is denied.
- Ownership and tenant/organization membership, including reassignment and deletion.
- Nested resources: authorization is evaluated against both parent and child relationships.
- Privilege changes, role revocation, account suspension, and stale sessions.
- Background jobs and service objects that execute outside a controller request.

### 58.2. Test policy objects as pure decision contracts

Keep policy decision tests focused on the actor/resource pair and avoid stubbing the authorization result under test.

```ruby
RSpec.describe InvoicePolicy do
  subject(:policy) { described_class.new(user, invoice) }

  let(:account) { create(:account) }
  let(:invoice) { create(:invoice, account: account) }
  let(:user) { create(:user, account: account, role: :member) }

  it "allows a member to view an invoice in their account" do
    expect(policy.show?).to be(true)
  end

  context "when the user belongs to another account" do
    let(:user) { create(:user, role: :member) }

    it { is_expected.not_to be_show }
  end
end
```

Adapt predicate matchers to the policy framework in use. If the application uses Pundit, test both the policy and `Scope#resolve`; if it uses CanCanCan or a custom policy layer, test that framework's public contract rather than importing Pundit conventions.

### 58.3. Test scopes independently and through endpoints

Policy scopes are security boundaries. Assert both inclusion and exclusion, including records that share an identifier pattern but belong to another tenant. Verify counts, pagination totals, exports, and search results do not reveal excluded records.

```ruby
RSpec.describe InvoicePolicy::Scope do
  it "returns only invoices in the user's account" do
    account = create(:account)
    user = create(:user, account: account)
    visible = create(:invoice, account: account)
    create(:invoice)

    result = described_class.new(user, Invoice.all).resolve

    expect(result).to contain_exactly(visible)
  end
end
```

Then add request/system coverage proving the route applies authorization and returns the intended denial behavior. Test direct object IDs and nested route IDs to prevent IDOR.

### 58.4. Verify authorization is actually invoked

If the app uses Pundit verification hooks such as `verify_authorized` or `verify_policy_scoped`, test that the appropriate controller actions trigger them and that intentional exceptions are explicit. These hooks are development safeguards, not a replacement for policy decisions or access control. Test the denied endpoint even when a policy unit test passes.

### 58.5. Test privilege transitions and caches

A permission decision may change during a session. Cover membership removal, role downgrade, account suspension, resource ownership transfer, policy configuration changes, and revoked API tokens. If authorization decisions are cached, include role, tenant, resource version, and relevant policy context in the cache contract; test invalidation after a privilege change.

### 58.6. Authorization beyond HTTP requests

- Jobs must re-check the actor/tenant or carry an immutable, validated authorization context.
- Service objects should enforce authorization at a defined boundary rather than trusting the controller.
- GraphQL fields, Action Cable subscriptions, exports, and file downloads need independent checks.
- Serializers must not expose protected fields merely because the record was loaded by an authorized parent request.
- Admin bypasses must be narrow, auditable, and tested for accidental privilege escalation.

### 58.7. Negative tests and security properties

For every allow case, add a denial case. Assert no mutation, enqueue, broadcast, file access, or external side effect occurs after denial. Check both response status and absence of protected data. Avoid checking only that a redirect occurred.

### 58.8. Review checklist

- [ ] Actor/action/resource/tenant matrix exists for protected operations.
- [ ] Policies and collection scopes are tested independently.
- [ ] Endpoint and nested-resource tests prove enforcement at the boundary.
- [ ] Denial has no state change or side effect.
- [ ] Role, membership, suspension, and ownership transitions revoke access.
- [ ] Authorization caches invalidate on relevant changes.
- [ ] Jobs, exports, GraphQL, channels, and downloads re-check permissions.

## 59. Advanced Rails performance, query-budget, allocation, and N+1 regression testing

### 59.1. Define performance contracts at stable boundaries

Performance tests should protect a known user-visible or system-level budget, not assert incidental implementation details. Identify the operation, representative data volume, warm/cold cache state, database adapter, and excluded work. Keep correctness assertions separate from performance diagnostics so failures explain what regressed.

Useful contracts include:

- Query-count budgets for a service, serializer, or request with a fixed dataset.
- No N+1 growth as collection size increases.
- No accidental full-table load or unbounded association traversal.
- Bounded allocations or retained memory for a stable operation.
- Pagination and streaming behavior for large result sets.
- Cache hit/miss query budgets, with cache state explicitly controlled.
- Response-time benchmarks in a dedicated, controlled performance environment.

### 59.2. Count SQL through Active Support notifications

Use `sql.active_record` instrumentation and filter schema/transaction/cache events according to the contract. Do not count every notification blindly: query cache hits, schema inspection, transaction statements, and framework setup can distort a budget.

```ruby
RSpec.describe InvoiceSummary do
  it "keeps the query count bounded for a fixed collection" do
    account = create(:account)
    create_list(:invoice, 10, account: account)

    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      next if payload[:name] == "SCHEMA" || payload[:cached]
      queries << payload[:sql]
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
      described_class.call(account: account)
    end

    expect(queries.length).to be <= 4
  end
end
```

The threshold is illustrative. Establish it from the intended implementation and stable environment; do not lower it merely to make a test pass. Ensure the observed block excludes fixture creation and setup queries.

### 59.3. Detect N+1 growth rather than brittle exact counts

A stronger N+1 regression test compares the query behavior for a small and larger dataset or verifies query growth is bounded. The query budget should not vary linearly with the number of rows for a preloaded association. Test the actual rendering/serialization path, because isolated relation inspection may not trigger the N+1.

- Cover empty, one-record, and representative multi-record sets.
- Assert nested associations are preloaded at the layer that consumes them.
- Include authorization scopes and conditional associations.
- Keep database query cache disabled or controlled when measuring N+1 behavior.
- Avoid coupling every test to the exact number of SQL statements emitted by Rails internals.

### 59.4. Allocation and memory regression checks

Ruby allocation counts vary with Ruby, Rails, gems, JIT, GC, and runtime environment. Prefer trend reporting or a generous, evidence-based ceiling in a dedicated job over tight assertions in ordinary unit tests.

```ruby
RSpec.describe Export::InvoiceBuilder do
  it "keeps allocations within the established budget" do
    records = create_list(:invoice, 100)
    GC.start
    before = GC.stat(:total_allocated_objects)

    described_class.new(records).call

    allocated = GC.stat(:total_allocated_objects) - before
    expect(allocated).to be < 25_000
  end
end
```

The numeric budget is a project-owned regression threshold, not a portable Rails/Ruby constant. Warm the code path before measuring, keep fixture construction outside the measured region, and calibrate the threshold on the supported Ruby/runtime matrix. Treat a GC-sensitive allocation assertion as a focused performance probe rather than a general unit-test gate.

The numeric threshold is a project-specific example and must be measured on the supported Ruby/runtime matrix. Do not assert process RSS in a normal unit test; RSS is noisy and allocator-dependent. For retained-memory or leak checks, run repeated operations in an isolated process and compare stable trends.

### 59.5. Benchmarking discipline

- Use representative, bounded datasets and production-like database indexes.
- Warm the code path separately from measured iterations when appropriate.
- Record Ruby, Rails, adapter, hardware, cache state, and data size.
- Use repeated samples and robust statistics; do not rely on one wall-clock measurement.
- Keep benchmarks separate from correctness specs and default CI if they are noisy.
- Establish budgets from a known baseline and review changes in context.
- Detect catastrophic regressions with generous gates; use dedicated profiling for deeper optimization.

### 59.6. Pagination, sorting, and large-result behavior

Test that pagination does not load all rows into memory, stable cursor ordering is used, deep offsets are bounded where required, and serializers do not trigger per-record queries. For streaming exports, assert bounded batch processing and correct cleanup after client disconnect/failure.

### 59.7. Cache-aware performance tests

Control cache state explicitly. Test cold miss and warm hit separately; assert the intended query and computation budget for each. Never let a warm global cache make a test falsely pass. Namespace or clear test cache entries without deleting shared resources used by parallel workers.

### 59.8. Review checklist

- [ ] Performance contract names operation, dataset, cache state, and environment.
- [ ] Query instrumentation filters setup/schema/cache noise intentionally.
- [ ] N+1 tests exercise the actual consumer path with multiple records.
- [ ] Query budgets avoid brittle dependency on framework internals.
- [ ] Allocation/memory limits are evidence-based and runtime-aware.
- [ ] Benchmarks use repeated samples and are separated from correctness tests.
- [ ] Pagination/streaming avoids unbounded materialization.
- [ ] Cache hit/miss states are deterministic.

## 60. Advanced Rails engine, plugin, and reusable component integration-contract testing

### 60.1. Test the engine in both isolation and a real host context

A Rails engine is not a complete application. Its dummy application provides a controlled host for unit, request, routing, and integration tests, but it cannot prove compatibility with every consuming application's routes, middleware, authentication, assets, or database configuration.

Use layers:

- Engine unit specs for policies, services, models, and configuration objects.
- Dummy-app request/system specs for mounted routes, controllers, views, and middleware.
- Host-app contract tests for integration points that depend on the surrounding application.
- Clean gem installation tests for the packaged artifact, not only the source checkout.

### 60.2. Verify mount paths and route isolation

Test the mount path, engine route helpers, host route helpers, route precedence, and collisions with host application routes. With an isolated namespace, assert model/table/route naming and polymorphic URL behavior. Verify that changing the mount path does not break hard-coded links or redirect destinations.

```ruby
RSpec.describe "mounted billing engine", type: :request do
  it "serves an engine route through the host mount" do
    get "/billing/invoices"

    expect(response).to have_http_status(:ok)
  end
end
```

The route must be mounted in the dummy host application. Prefer route helpers for ordinary behavior; keep one explicit mount-path contract to catch accidental mount changes.

### 60.3. Initializers, configuration, and middleware

Test the public configuration API and lifecycle: defaults, user overrides, invalid options, initializer order, middleware insertion order, and behavior when the engine is mounted more than once or loaded in a host with conflicting middleware. Avoid asserting private Rails middleware stack internals unless the order itself is a public integration contract.

- Configuration should be scoped to the engine and not leak between app instances/tests.
- Missing optional host integrations should produce a documented behavior.
- Initializers must not make network calls or mutate production data during test boot.
- Middleware should preserve request IDs, security headers, exception behavior, and host authentication context.

### 60.4. Engine migrations and install tasks

Verify the engine migration install task copies the expected migration files exactly once, preserves timestamps/ordering rules, and does not overwrite host migrations. Test migration paths against a disposable host database and cover namespace/table prefixes. Test rake task names, prerequisites, idempotency, and behavior when the host has not installed the engine migration.

### 60.5. Generators, assets, and locales

Run generators in a temporary host application and assert generated paths, namespace, configuration, and idempotency. Verify asset paths are namespaced and do not collide with host assets. Test engine locale load paths, translation precedence, and that host overrides behave as documented. Avoid running generators in the repository's live application tree.

### 60.6. Optional dependencies and host compatibility

If the engine supports optional gems or multiple Rails versions, test the supported matrix explicitly. Cover dependency absent/present, minimum and maximum supported versions, Ruby versions, adapter versions, and host configuration variations. Ensure requiring the engine does not eagerly load optional integrations or fail with an unrelated constant error.

### 60.7. Package the gem and test the installed artifact

A source-tree test can pass while the gem omits files. Build the gem, inspect its file manifest, install it into an isolated bundle or temporary application, and exercise a minimal boot/request path. Verify README/license/changelog, migrations, generators, assets, locales, and runtime dependencies are included. Do not rely only on `path:` dependencies that bypass the built artifact.

### 60.8. Review checklist

- [ ] Dummy application tests mounted routes and engine behavior.
- [ ] Host integration tests cover real integration contracts.
- [ ] Route helpers, mount paths, namespaces, and collision behavior are tested.
- [ ] Initializer/configuration/middleware behavior is public and isolated.
- [ ] Migration installation and rake tasks are idempotent.
- [ ] Generators run only in temporary host applications.
- [ ] Assets and locales are namespaced and override behavior is tested.
- [ ] Optional dependencies and compatibility matrices are explicit.
- [ ] Built gem is installed and tested independently of the source tree.

## 61. Advanced CLI, Rake task, and Rails command-entry testing

Command-line interfaces have more than one contract. A command object can be correct while its executable wrapper passes the wrong arguments, loads the wrong environment, writes diagnostics to the wrong stream, or returns the wrong exit code. Test the boundary that owns each behavior instead of making every example boot Rails or spawn a process.

### 61.1. Choose the narrowest test boundary that proves the contract

Use three complementary levels:

- **In-process command tests:** parse options, validate inputs, call collaborators, and verify output using injected `StringIO` streams and dependencies.
- **Subprocess contract tests:** execute the real `bin/*` entry point with an argument array and a controlled environment; verify stdout, stderr, exit status, and process-level behavior.
- **Rails boot/runner smoke tests:** verify a command is registered, loads the application, runs in the expected Rails environment, and reaches the intended Rails integration boundary.

Most behavior belongs in in-process tests. Add a small number of subprocess tests for the packaged executable path and one clean boot test for Rails commands where boot/registration is itself the contract. Do not make every unit test launch a child process.

### 61.2. Test OptionParser using fresh argument arrays

Prefer a command object that accepts an argument array and injected output streams. Do not mutate the process-wide `ARGV` in ordinary unit tests. `OptionParser#parse!` removes recognized options from the array it receives, so pass a fresh array per example and assert both parsed values and remaining positional arguments.

Test:

- Short and long options, required and optional values, defaults, and repeated options.
- Valid and invalid enum/value conversions.
- Missing option arguments, unknown options, and unexpected positional arguments.
- `--help` output and whether help exits successfully without executing the command's main side effect.
- `--` option termination and filenames beginning with `-`.
- Empty input, Unicode paths, spaces, and shell metacharacters as literal argument values.

Keep parser tests separate from exporter/importer/business behavior. Test the collaborator independently; use a narrow command example to prove the parsed options are passed to it correctly.

```ruby
require "stringio"

RSpec.describe ExportCommand do
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }
  let(:exporter) { instance_spy(Exporter) }
  subject(:command) { described_class.new(out: out, err: err, exporter: exporter) }

  it "passes parsed options and positional paths to the exporter" do
    status = command.run(["--format", "json", "reports/weekly.csv"])

    expect(status).to eq(0)
    expect(exporter).to have_received(:call).with(
      format: "json",
      input: "reports/weekly.csv"
    )
    expect(err.string).to be_empty
  end
end
```

The constructor and `run` contract above are an illustrative application command interface, not a Rails or OptionParser API. Adapt it to the command object's real public interface.

### 61.3. Treat stdout, stderr, and exit status as separate public outputs

Assert successful machine-readable output on stdout and diagnostics on stderr. Avoid matching entire help screens or stack traces unless exact formatting is a compatibility requirement; assert stable fragments, option names, and usage information. Test that quiet mode suppresses informational output without suppressing errors, and that verbose mode does not corrupt JSON/CSV output.

A command should return a status to its entry point or terminate through a single, testable boundary. Avoid scattering `exit!` through code under unit test. If the executable calls `exit`, test it in a subprocess and assert `Process::Status#exitstatus` rather than intercepting process termination inside the main test runner.

### 61.4. Verify the real executable with Open3 and argument arrays

Use `Open3.capture3` for a synchronous process contract. It returns stdout, stderr, and a `Process::Status`. Pass the executable and each argument separately; do not interpolate user-controlled values into a shell command string. Set only the environment variables needed by the test, set an explicit working directory, and use a temporary directory for files.

```ruby
require "rails_helper"
require "json"
require "open3"
require "rbconfig"

RSpec.describe "bin/export" do
  it "emits JSON and exits successfully" do
    stdout, stderr, status = Open3.capture3(
      { "RAILS_ENV" => "test" },
      RbConfig.ruby,
      Rails.root.join("bin/export").to_s,
      "--format", "json",
      chdir: Rails.root.to_s
    )

    expect(status).to be_success
    expect(stderr).to be_empty
    expect(JSON.parse(stdout)).to include("records")
  end
end
```

This is an integration example: it assumes the executable is a Ruby script, the host application is bootable, and the command emits a JSON object containing `records`. Adjust the contract to the actual executable. Use the Ruby executable plus script path when testing a Ruby script; for a native executable, invoke its path directly. Add a bounded timeout at the process orchestration layer if commands can hang, and ensure child processes are terminated and reaped on timeout.

Test failure paths too: invalid arguments, missing input, unreadable files, unavailable dependencies, and a non-zero status. Verify that a failure does not accidentally print credentials, tokens, full environment dumps, or sensitive file contents. Keep stdout/stderr assertions independent because merging them can hide a broken output contract.

### 61.5. Isolate environment, working directory, and filesystem state

Subprocess tests should receive an explicit environment hash and `chdir:` option. Use temporary directories and files; never depend on a developer's home directory, current shell directory, locale, timezone, or globally installed executable. Do not copy the entire parent environment into a snapshot assertion. Verify only the variables the command promises to read or set.

For in-process code that reads `ENV`, preserve and restore changed keys in `ensure` or use a helper that guarantees cleanup even when an expectation fails. Prefer dependency injection over stubbing `ENV` globally. Do not change `Dir.chdir`, `$stdin`, `$stdout`, `$stderr`, or `ARGV` without exception-safe restoration. Avoid parallel examples that mutate process-wide state.

### 61.6. Test stdin and interactive prompts without a terminal

Inject an input stream such as `StringIO` for unit tests. Cover empty input, EOF, invalid answers, retry limits, and confirmation defaults. For a subprocess, pass `stdin_data:` to `Open3.capture3` and assert the complete observable behavior. Do not require a pseudo-terminal unless the command's contract specifically depends on terminal detection, password masking, color, or interactive job control; terminal behavior needs a separate integration test with a PTY-capable harness.

### 61.7. Exercise Rake task arguments, prerequisites, and namespacing

Test the task's public name, argument mapping, prerequisites, and side effects. Distinguish `Rake::Task#invoke` from `#execute`: invocation follows the task lifecycle and invokes prerequisites; execution runs task actions directly and is not a substitute when prerequisite behavior is under test. Assert observable collaborator calls or produced files rather than private Rake internals.

Rake tasks are memoized in the current `Rake.application`. An invoked task is normally skipped on a second invocation. `reenable` resets a task's invocation state; if the task has already-invoked prerequisites, reenable those prerequisites too when the test intentionally needs them to run again. Prefer a fresh `Rake::Application` per example over relying on the order of examples.

```ruby
require "rake"

RSpec.describe "reports:daily Rake task" do
  it "passes the period argument to the report generator" do
    previous_application = Rake.application
    calls = []

    begin
      Rake.application = Rake::Application.new
      Rake.application.init
      dsl = Object.new.extend(Rake::DSL)
      dsl.instance_eval do
        namespace :reports do
          task :daily, [:period] do |_task, args|
            calls << args[:period]
          end
        end
      end

      Rake::Task["reports:daily"].invoke("2026-12")

      expect(calls).to eq(["2026-12"])
    ensure
      Rake.application = previous_application
    end
  end
end
```

This isolated task-definition example verifies Rake argument and invocation semantics. It does **not** prove that the application's actual `.rake` file is loaded or that Rails registers the task. Add a separate smoke/contract test that loads the real task file or boots the real Rails application and verifies the task is present. Keep the application-specific loader and task dependencies explicit.

### 61.8. Prevent Rake application and task-state leakage

Save and restore `Rake.application` in an exception-safe hook. Do not call broad task-clearing APIs against the host suite's shared application unless the test owns and restores that state. Avoid loading the same task file repeatedly into one application and assuming actions or prerequisites were replaced; duplicate task definitions may append actions. A fresh application is usually easier to reason about.

If a test deliberately invokes a task twice, specify whether the contract is one-time execution or repeatable execution. For repeatable execution, explicitly reenable the task and any prerequisites whose work must repeat. Do not add `reenable` merely to make a test pass: it changes the task lifecycle being tested.

### 61.9. Verify Rails commands and runner behavior in the test environment

Rails commands often boot the application. A command test should make the environment explicit (`RAILS_ENV=test`) and avoid production credentials, external endpoints, live mail, real queues, or destructive database commands. Test `bin/rails runner` only when the Rails application context is part of the behavior: it executes code inside the application and may run through the Rails Executor. Use a small test script or a harmless expression with a known output; do not run arbitrary maintenance code as a test fixture.

For generated commands, assert the generated file's contents and executable mode where relevant, then run a focused smoke test in a temporary or dummy application. For custom Rails commands, test parsing/dispatch in process and verify command discovery/registration with a narrow boot test. Never validate a destructive task by pointing it at a shared development, staging, or production database.

### 61.10. Test task safety, dry-run, and destructive-operation guards

For cleanup, migration, import, export, or maintenance tasks, verify:

- Dry-run reports the planned actions and performs no writes, deletes, sends, or external calls.
- Explicit confirmation is required for destructive behavior and refusal is a no-op.
- Environment guards reject unsafe environments before side effects begin.
- Tenant/account scoping cannot widen when an argument is omitted or malformed.
- Retries are idempotent or explicitly report partial completion.
- A failure midway leaves the documented recoverable state and useful exit status.

Do not assert safety solely from a log line. Verify the database rows, files, queue, or external-service spy remained unchanged.

### 61.11. Test file tasks and timestamps without arbitrary sleeps

For Rake file tasks, create source and destination files in a temporary directory and control timestamps with `File.utime`. Assert whether the task runs based on the documented timestamp rule; do not call `sleep` to wait for filesystem timestamp changes. Be aware of filesystem timestamp precision and platform differences. When timestamp granularity is relevant, choose distinct timestamps with a safe margin and keep that test separate from task business logic.

### 61.12. Test packaging and installed command behavior

A source-checkout test cannot prove that a packaged gem includes the executable or task files. Build the gem/package in a temporary directory, inspect its file list, install it into an isolated bundle or temporary gem home, and execute the installed entry point. Confirm executable permissions, load paths, runtime dependencies, and behavior when optional dependencies are absent. Keep package smoke tests in a small integration layer because they are slower than command-object tests.

### 61.13. Security and failure cases for command boundaries

Treat CLI arguments, environment values, filenames, task arguments, and stdin as untrusted input. Test shell metacharacters as literal data; path traversal and symlink boundaries; invalid encodings; oversized input; secrets in diagnostics; and environment-specific authorization. Use argument arrays with `Open3`/`Process.spawn`; a string command can invoke shell parsing and introduce command injection. Validate paths after canonicalization and enforce the intended root directory. Do not let `--force` or an omitted scope silently bypass safety checks.

### 61.14. CLI/Rake/Rails command review checklist

- Is business behavior tested in process, with only a few tests crossing the process boundary?
- Are parser tests given fresh arrays instead of mutating global `ARGV`?
- Are stdout, stderr, and exit status tested independently?
- Are subprocess commands passed as executable plus arguments, with explicit `chdir` and controlled environment?
- Are stdin, timeouts, process cleanup, and temporary files deterministic?
- Is `Rake.application` isolated and restored? Are task invocation and prerequisite states understood?
- Does a real boot/registration test verify the application's actual Rake/Rails command wiring?
- Are all commands constrained to `test` and temporary resources, with dry-run and destructive guards tested?
- Are package-installed entry points tested separately from source-checkout execution?
- Are failure messages useful without leaking secrets or sensitive input?

### 61.15. Sources and version-sensitive API boundaries

- [Rake::Task API](https://ruby.github.io/rake/Rake/Task.html) — task invocation, prerequisites, task state, and `reenable`.
- [Rakefile documentation](https://github.com/ruby/rake/blob/master/doc/rakefile.rdoc) — task DSL, namespaces, arguments, and file tasks.
- [Rails Command Line Guide — Rails 8.1](https://guides.rubyonrails.org/v8.1/command_line.html) — `bin/rails`, task commands, and `runner` application context.
- [Ruby OptionParser tutorial](https://docs.ruby-lang.org/en/master/optparse/tutorial_rdoc.html) — option parsing, `parse!`, help, and invalid options.
- [Ruby Open3 API](https://docs.ruby-lang.org/en/master/Open3.html) — subprocess streams, argument forms, environment, and status.

Verify APIs against the installed Ruby, Rake, and Rails versions. In particular, confirm Rake task lifecycle behavior against the bundled Rake version and avoid relying on Rails command flags from a different Rails major.

## 62. Advanced Rails boot, initialization, Zeitwerk autoloading, and reload lifecycle testing

Many Rails failures do not occur when a class method is called in isolation. They occur when the application boots, eager loads, resolves a constant, runs an initializer, reloads code, or changes environments. Test these as lifecycle contracts in a real or isolated Rails application process; avoid manipulating Zeitwerk's private state in ordinary examples.

### 62.1. Separate unit tests from application lifecycle tests

Use the narrowest useful layer:

- Unit specs for configuration objects, registries, initializer collaborators, and code that can be injected without booting Rails.
- Boot/initialization specs for the actual application configuration, initializer ordering, environment-specific settings, and middleware/configuration wiring.
- Eager-load checks for constants and files that load only when the application is eager loaded.
- Isolated reload tests for behavior that depends on `to_prepare`, reload callbacks, or replacement of reloadable constants.

Do not repeatedly initialize the host Rails application inside ordinary examples. Rails application initialization is a one-time lifecycle; boot a dedicated dummy/temporary app or child process when a test needs a fresh lifecycle.

### 62.2. Make eager loading part of CI verification

Rails applications commonly avoid eager loading in test to reduce boot time. That means the ordinary test suite may never load a file that only fails during eager loading. Add one focused check that calls the public application API:

```ruby
RSpec.describe "application eager loading" do
  it "loads all configured application code" do
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end
```

Run this in a CI job or a dedicated test process where the test environment and dependencies are configured for eager loading. Do not hide failures by rescuing `Zeitwerk::NameError`, `NameError`, or `LoadError`. If an optional component is conditionally absent, test the documented configuration branch separately.

### 62.3. Verify file-to-constant and namespace contracts

For Zeitwerk-managed paths, a file's path and basename determine the constant it is expected to define. Test representative public constants or eager load the entire application rather than duplicating Zeitwerk's inflector in custom test code. Include:

- Acronyms and custom inflections (`HTMLParser`, `APIClient`, and project-specific names).
- Nested namespaces and directory names.
- Explicit namespaces and collapsed/ignored directories where configured.
- One file defining the expected constant, not unrelated constants that mask a naming mismatch.
- Files whose names differ only by case, which can behave differently across case-sensitive and case-insensitive filesystems.

Avoid assertions against Zeitwerk's private registry or internal file maps. A public constant lookup and a real eager-load pass are more durable contracts.

### 62.4. Distinguish autoloaded, autoload-once, and explicitly required code

Test which lifecycle owns a path:

- Reloadable application code belongs in the main autoloader's configured paths.
- Code that must be available during initialization and survive reloads belongs in an appropriate autoload-once path.
- Standard-library and gem code is loaded by Ruby/Bundler, not by Rails' application autoloaders.
- `lib` autoloading is version/configuration-sensitive; verify the application's `config.autoload_lib` or explicit path setup rather than assuming every `lib` directory is managed automatically.

Do not `require` reloadable application files just to make an initializer or test pass. That can bypass the intended loader lifecycle and retain a class object that Rails later replaces.

### 62.5. Test initializer ordering through observable contracts

Avoid asserting the entire private Rails initializer list. Test the dependency that matters: a configured collaborator exists before it is consumed, a framework extension is applied after its dependency is ready, or a middleware/configuration object is present at the expected public boundary.

Use an isolated application boot when order matters. Capture observable events through test-only collaborators or a controlled initializer in a dummy app. Keep application initializers free of external network calls, non-idempotent data writes, and production-only assumptions. A test that requires the application twice in one process does not prove a clean boot.

### 62.6. Keep initializers from retaining reloadable class objects

Initializers run during boot; they are not automatically re-executed on every code reload. A reloadable class stored in a long-lived registry, middleware stack, serializer list, or callback can become a stale class object after reload. Test that long-lived registrations refer to stable/autoload-once code, or are rebuilt through the appropriate preparation hook.

When configuration must reference reloadable application code, Rails' `to_prepare` callback is designed to run on boot and after reloads. Rails documents historical cases where the callback may run more than once, so its body must be idempotent. Verify the observable result (one effective registration, no duplicated handler, no repeated side effect), not a brittle exact callback count.
### 62.7. Test to_prepare idempotence and reload behavior in isolation

Prefer an isolated dummy application with a small collaborator that records registrations. Trigger the supported Rails reload lifecycle in that app and assert that repeated preparation leaves the same effective configuration. Do not call `Object.remove_const`, mutate loader internals, or manually `load` application files to imitate a Rails reload.

If the behavior depends on the development file watcher, test it in a separate process configured for reloading and use the application's documented reload mechanism. Keep file-change detection tests distinct from the logical callback/idempotence test; filesystem watcher timing is environment-dependent.

### 62.8. Detect stale references across reload boundaries

A reload replaces the constant's class/module object; existing instances, subclasses, registries, and captured constants can still point at the old object. Test the public failure mode:

- A registry does not retain a reloadable class object past the reload boundary.
- A long-lived object does not cache a class that is expected to be replaced.
- Callbacks and middleware use stable code or a reload-safe indirection.
- Reloaded constants are resolved at use time where that is the intended contract.

Do not assert a particular `object_id` as a general Rails guarantee. If identity is the specific contract, scope it to a controlled isolated process and document why class identity matters.

### 62.9. Verify environment-specific configuration and boot mode

Exercise the settings that materially change behavior across `test`, `development`, and `production`: eager loading, reloading, cache classes, file watchers, autoload paths, credentials, logging, and external integrations. Prefer an application boot subprocess with explicit `RAILS_ENV` and minimal environment variables when the setting is fixed during boot.

Do not switch `Rails.env` in a live initialized app and assume the application reconfigures itself. Boot a separate process or test application per environment. Assert that test configuration does not connect to production services, and that production-like eager loading exposes missing constants before deployment.

### 62.10. Test configuration defaults and overrides without leaking global state

Test public configuration values and their effective behavior, not every assignment in `config/application.rb`. Cover defaults, environment overrides, invalid values, and precedence between environment variables, encrypted credentials, and explicit config. Where a configuration object is mutable, restore it in `ensure` or use a dedicated app instance. Avoid changing Rails global configuration in parallel examples.

Test the fallback path when an optional gem or environment variable is absent. Do not make the test suite depend on the developer's shell environment or a secret that exists only in CI.

### 62.11. Verify autoload paths, ignored paths, and eager-load paths

If the application customizes autoloading, test the intended public behavior:

- Application constants under configured paths resolve without ad hoc `require` calls.
- Ignored task, generator, asset, or template directories are not treated as application namespaces.
- Eager-load paths contain code that must be available in production boot.
- Autoload-once paths contain code that is intentionally stable through reloads.
- Custom inflections resolve the expected constant.

Rails recommends the public configuration APIs such as `config.autoload_paths`, `config.eager_load_paths`, and version-appropriate helpers. Avoid mutating deprecated/internal dependency path collections directly.

### 62.12. Test Rails engines and gems in the host loader context

Engine code participates in the parent application's loading/reloading/eager-loading lifecycle. Add a host/dummy-app eager-load check for the engine, especially for namespaced constants, custom inflections, ignored directories, and middleware/configuration registrations. Source-checkout unit tests alone do not prove that the packaged gem's paths and files are compatible with the host loader.

For reusable gems, distinguish code managed by Rails' loader from ordinary gem code loaded via `require`. Verify a clean install and a host-app boot in an isolated bundle when packaging or load-path behavior is part of the release contract.

### 62.13. Test concurrency and thread boundaries around loading

Do not create races by manually invoking loader internals from tests. Exercise constants through supported application entry points under the same concurrency model used by the app. When testing lazy loading under concurrent requests, verify that callers observe a complete class/module and that no application-level registry is mutated unsafely during load hooks. Keep stress tests bounded and separate from deterministic unit tests.

### 62.14. Boot/reload review checklist

- Is a fresh Rails process or isolated dummy app used when the test needs a fresh boot lifecycle?
- Does CI run a public eager-load check so lazy test loading cannot hide missing constants?
- Do file paths, namespaces, and inflections map to the expected constants?
- Are reloadable, autoload-once, and explicitly required paths distinguished correctly?
- Are initializer dependencies tested through observable public behavior rather than a private initializer list?
- Are `to_prepare` effects idempotent and safe if the callback runs more than once?
- Are no reloadable class objects retained in long-lived registries or middleware?
- Are environment-specific settings verified in separately booted processes?
- Are custom autoload/ignore/eager-load paths exercised without mutating internal Rails state?
- Do engine/gem tests include a real host-loader/eager-load boundary?

### 62.15. Sources and version-sensitive API boundaries

- [Autoloading and Reloading Constants — Rails Guide](https://guides.rubyonrails.org/autoloading_and_reloading_constants.html) — Zeitwerk paths, naming, eager loading, reloading, stale objects, and initialization restrictions.
- [Testing Rails Applications — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/testing.html) — testing eager loading in CI and with `Rails.application.eager_load!`.
- [Configuring Rails Applications — Rails Guide](https://guides.rubyonrails.org/configuring.html) — initializer locations, initialization events, `to_prepare`, and environment configuration.
- [The Rails Initialization Process — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/initialization.html) — boot stages and initialization lifecycle.

Rails autoloading and configuration APIs evolve across releases. Verify the target app's Rails version, Zeitwerk integration, and environment settings before applying a particular configuration helper or reload hook.

## 63. Advanced Ruby and Rails upgrade-compatibility, deprecation, and support-matrix testing

Upgrade testing is a compatibility contract, not merely a successful `bundle update`. Test the application and its test harness against the Ruby, Rails, RSpec Core, RSpec Rails, database adapter, and important integration versions that the project explicitly supports. Keep the matrix grounded in the support policy; do not infer compatibility from a gem resolving successfully.

### 63.1. Define a support matrix that matches the public promise

- Record the minimum supported and primary production versions for Ruby, Rails, RSpec Core, RSpec Rails, Minitest (where applicable), database adapters, and critical integrations.
- Separate required jobs from advisory/experimental jobs. An experimental matrix leg must not silently satisfy a required compatibility guarantee.
- Test the lower bound with the lowest dependency versions allowed by the lockfile/gemspec constraints, not just the newest versions.
- Exercise the actual combination of Rails and `rspec-rails`; the adapter has its own compatibility policy and release cycle.
- Keep a scheduled matrix run for combinations too expensive for every pull request, but make release-critical combinations blocking.

Example RSpec configuration contract:

```ruby
RSpec.describe 'application eager loading' do
  it 'is initialized and eager-loads application code' do
    # rails_helper has already booted this process. Test fresh boot/initializers
    # in a clean subprocess instead of calling initialize! a second time here.
    expect(Rails.application).to be_initialized
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end
```

Avoid asserting private framework constants or exact internal implementation details. The test above is a smoke contract; the CI matrix supplies the version dimensions.

### 63.2. Treat deprecations as a managed compatibility budget

- Capture deprecation output in a dedicated upgrade job and fail on newly introduced, actionable warnings.
- Distinguish application-owned deprecations from dependency-owned warnings. Track dependency warnings with an owner and an expiration/review date rather than broad global suppression.
- Do not globally silence warnings to make an upgrade green.
- Test the replacement behavior before removing the old path; if a compatibility shim is temporarily required, test both paths and define its removal condition.
- Avoid brittle assertions on the complete wording of framework warning strings. Prefer warning category, source location, or an application-owned deprecation event when the API exposes one.

```ruby
RSpec.describe 'deprecation policy' do
  it 'does not introduce application-owned deprecations in the critical path' do
    warnings = []
    allow(Warning).to receive(:warn).and_wrap_original do |method, message, **options|
      warnings << [message, options]
      method.call(message, **options)
    end

    Rails.application.eager_load!

    owned = warnings.select { |message, _| message.include?('/app/') }
    expect(owned).to be_empty
  end
end
```

This is an illustrative interception pattern, not a universal Rails deprecation API. In a real suite, prefer the framework's configured deprecation behavior and restore global warning handlers in an `ensure`/around hook. Keep this test isolated because `Warning.warn` is process-global.

### 63.3. Test framework-default transitions separately from framework upgrades

Rails upgrades can change defaults independently of an application's `config.load_defaults` setting. Test the intended behavior when defaults are enabled in stages:

- Keep the old defaults while upgrading the framework when that is the documented migration path.
- Enable new defaults in a separate change and run behavior-focused regression tests.
- Cover serialization, cookies/sessions, time zones, cache formats, Active Record behavior, autoloading, and security defaults that the application actually uses.
- Remove temporary framework-default initializer files only after the new settings are covered and accepted.

Do not assert only the configured version number. Assert the user-visible or persisted behavior that the default controls.

### 63.4. Verify dependency resolution and loadability at the edges

- Run `bundle check` and the test suite under the lowest supported Ruby/Rails combination and the primary combination.
- Test clean installation of packaged gems and engines from the built artifact, not only from the source checkout.
- Detect incompatible transitive dependency constraints before merging dependency updates.
- Keep optional integration dependencies optional in tests; verify that absence is handled intentionally.
- Test one-step-at-a-time upgrade paths when intermediate versions are part of the support promise.

```ruby
require "bundler"
require "open3"
require "rbconfig"

RSpec.describe "optional adapter loading" do
  it "loads the core library when the optional adapter is absent" do
    core_gemfile = File.expand_path(ENV.fetch("CORE_ONLY_GEMFILE"))
    stdout, stderr, status = Bundler.with_unbundled_env do
      Open3.capture3(
        { "BUNDLE_GEMFILE" => core_gemfile },
        RbConfig.ruby, "-S", "bundle", "exec", "ruby", "-e",
        'require "my_library"; abort "optional adapter loaded" if defined?(MyLibrary::OptionalAdapter)'
      )
    end

    expect(status).to be_success, stderr
    expect(stdout).to be_empty
  end
end
```

Provide `CORE_ONLY_GEMFILE` as a test-owned Gemfile that includes the core library but deliberately excludes the optional adapter gem. Replace `MyLibrary::OptionalAdapter` with the actual adapter constant exported by the project. The child process is important: the main RSpec process may already have loaded the adapter, making an in-process `require` check pass for the wrong reason. `Bundler.with_unbundled_env` clears the parent bundle's environment before launching `bundle exec` with the core-only Gemfile, preventing inherited `BUNDLE_*` variables and `RUBYOPT` from selecting the main application bundle. The isolated bundle also prevents a globally installed optional gem from satisfying the load accidentally.

### 63.5. Use compatibility fixtures as executable historical contracts

Keep representative persisted payloads, signed tokens, serialized records, and API responses produced by previously supported releases. Verify that the new version can read or intentionally reject them according to the migration policy. Do not regenerate the fixtures during the same test run; that would erase the historical contract.

### 63.6. Upgrade rehearsal and rollback checks

- Rehearse the dependency update in a clean worktree/container with the production Ruby version.
- Run schema checks and representative migrations against the target database adapter.
- Verify boot, eager load, job execution, mail rendering, and an application request after the upgrade.
- If rollback is promised, test rollback compatibility with data written by the upgraded release; otherwise document that downgrade is unsupported.
- Record the exact matrix, lockfile, and command that produced a result.

### 63.7. Upgrade-compatibility review checklist

- Is each supported Ruby/Rails/test-framework combination explicitly identified?
- Are required and advisory matrix jobs distinguishable?
- Are lower bounds tested rather than only newest dependencies?
- Are RSpec Core and RSpec Rails compatibility checked independently?
- Are deprecations visible, owned, and time-bounded rather than globally suppressed?
- Are new framework defaults tested as a separate behavioral change?
- Are historical serialized fixtures preserved and exercised?
- Are optional dependencies absent in at least one clean-process test?
- Is the packaged artifact tested outside the source checkout?
- Is the upgrade/rollback contract explicit for persisted data?

### 63.8. Sources and version-sensitive boundaries

- [Upgrading Ruby on Rails](https://guides.rubyonrails.org/upgrading_ruby_on_rails.html) — supported upgrade sequencing, deprecations, and framework-default transitions.
- [RSpec Rails repository and supported versions](https://github.com/rspec/rspec-rails) — the RSpec Rails adapter publishes its own Rails compatibility policy; confirm the current matrix before upgrading.
- [RSpec Rails upgrade documentation](https://rspec.info/features/8-0/rspec-rails/upgrade/) — adapter-specific migration notes; select the documentation matching the installed major.
- [Minitest repository](https://github.com/minitest/minitest) — Minitest release support and Ruby compatibility notes.

Do not copy a compatibility matrix from this document into a project without checking the current dependency constraints and upstream support statements. APIs, supported versions, and upgrade instructions change over time.

## 64. Advanced CI test-pipeline reliability, matrix execution, sharding, and failure-evidence testing

A green CI result is meaningful only when the intended tests ran against the intended environment and failures remain observable. Test the pipeline as a system: selection, sharding, environment, external services, result aggregation, retries, and required status checks.

### 64.1. Treat test selection as a contract

- Verify that every changed test file is included in at least one CI job.
- Ensure unit, integration, system, and any opt-in slow suites are not accidentally omitted from release gates.
- Test the mapping from labels/tags to CI commands; a tag should not silently exclude a security or migration regression suite.
- Keep a scheduled full-suite job when pull-request runs are selective. Scheduled execution complements, but does not replace, required merge checks.
- Make the final aggregate job depend on every required shard and matrix leg.

### 64.2. Random order and seed reproduction

```ruby
# spec/spec_helper.rb
RSpec.configure do |config|
  config.order = :random
end
```

Record the seed from a failed run and make it available in the CI log/artifact. A reproduction command should preserve the same lockfile, environment, shard selection, database state assumptions, and seed:

```sh
bundle exec rspec --seed 48123
```

Random order exposes hidden coupling; it does not prove process isolation or parallel safety. Re-run failures with the exact seed before changing order or disabling randomization.

### 64.3. Sharding and parallel workers must not overlap mutable resources

- Give each worker a distinct database/schema, Redis namespace, object-storage prefix, temp directory, and external-service namespace where applicable.
- Do not share mutable fixtures across workers unless they are immutable and explicitly safe.
- Make shard assignment deterministic and inspectable; avoid time-based shard boundaries.
- Ensure a shard failure is not converted into a successful aggregate due to missing result files.
- Test the aggregator with one intentionally failed shard in a controlled pipeline validation.

### 64.4. Keep CI services hermetic and readiness-aware

- Pin service versions and configure health/readiness checks rather than relying on startup delay sleeps.
- Verify the test process connects to the service endpoint provided by the CI job, not a developer host or production endpoint.
- Use unique credentials and disposable datasets; never import production secrets or customer records into CI.
- Test both successful service startup and clear failure when a required service is unavailable.
- Keep external network calls blocked or stubbed except in explicit provider-contract jobs.

### 64.5. Retries are diagnostic, not a pass condition

Retries can reveal intermittent failure frequency, but a retried test that eventually passes is still evidence of instability. Preserve the first failure, retry count, seed, worker, and timing. Do not allow a retry plugin to turn a flaky required test into an unqualified green result. Quarantine only with an owner, issue, expiry, and separate visibility.

### 64.6. Preserve failure evidence

Always retain logs, test reports, screenshots, browser console output, SQL diagnostics, and crash traces for failed jobs, subject to secret/PII redaction. Verify that artifacts are uploaded on failure as well as success when they are needed for trend analysis. Avoid printing secrets in workflow debug output.

### 64.7. Example CI matrix contract

The following is a pattern, not a complete workflow. Keep the required matrix explicit and let only clearly marked experimental legs use `continue-on-error`.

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

Validate the matrix against supported Ruby/Rails/RSpec Rails combinations before enabling it. A Cartesian product may include unsupported combinations; use `include`/`exclude` deliberately.

### 64.8. Pipeline reliability checklist

- Do all required tests run in at least one required job?
- Does each shard have unique mutable resources?
- Are random seeds and shard identities recorded?
- Are services pinned and readiness-checked?
- Are failures preserved even when a retry later passes?
- Does the aggregator fail when a shard report is missing?
- Are artifacts available on failure and redacted?
- Are experimental matrix failures visible but correctly classified?
- Is there a scheduled full-suite run to catch selection gaps?

### 64.9. Sources and version-sensitive boundaries

- [Rails Testing Guide — CI and parallel testing](https://guides.rubyonrails.org/testing.html) — Rails test commands and parallel test execution.
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — matrix, `fail-fast`, `continue-on-error`, and concurrency semantics.
- [GitHub Actions job matrix guide](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/run-job-variations) — matrix expansion and failure handling.
- [RSpec Core documentation](https://rspec.info/documentation/) — random order and seed-based test reproduction; confirm syntax against the installed version.

CI syntax and artifact APIs are provider/version-specific. Validate the actual workflow with the provider's parser and a controlled failure job.

## 65. Advanced mutation testing, assertion effectiveness, and test-suite adequacy

Coverage answers whether code executed; mutation testing asks whether tests detect plausible defects. Treat mutation scores as diagnostic evidence, not as a universal quality number. A high score can still coexist with missing authorization, transaction, or integration contracts.

### 65.1. Select mutation targets by risk

Prioritize code where a small change can cause a serious behavior regression: authorization predicates, money/quantity calculations, state transitions, tenant scopes, retry conditions, time boundaries, and serialization rules. Start with a bounded set of critical files rather than mutating the entire repository on every pull request.

### 65.2. Test behavior, not implementation spelling

Given a small domain function:

```ruby
class Discount
  def self.apply(total_cents, percentage)
    raise ArgumentError unless total_cents >= 0
    raise ArgumentError unless percentage.between?(0, 100)

    (total_cents * (100 - percentage) / 100.0).round
  end
end
```

A behavior-focused spec should kill mutations to comparison operators, boundary values, rounding, and arithmetic:

```ruby
RSpec.describe Discount do
  describe '.apply' do
    it 'applies the percentage and rounds to whole cents' do
      expect(described_class.apply(1_999, 15)).to eq(1_699)
    end

    it 'accepts the zero and full-discount boundaries' do
      expect(described_class.apply(500, 0)).to eq(500)
      expect(described_class.apply(500, 100)).to eq(0)
    end

    it 'rejects values outside the domain' do
      expect { described_class.apply(-1, 10) }.to raise_error(ArgumentError)
      expect { described_class.apply(100, 101) }.to raise_error(ArgumentError)
    end
  end
end
```

Avoid brittle tests that mirror the implementation line-by-line. Assert meaningful outputs, state changes, emitted events, and failure contracts.

### 65.3. Classify surviving mutants before adding tests

For each survivor ask:

- Is the changed behavior reachable through a supported public path?
- Is the mutant equivalent under the domain contract, or does it expose a missing assertion?
- Is a required boundary case missing?
- Does the test assert only that a method was called rather than checking the resulting state/output?
- Is the mutation in dead code or an unsupported compatibility branch?

Record rationale for excluded/equivalent mutants. Do not inflate scores by excluding difficult survivors without review.

### 65.4. Use mutation testing to inspect negative paths

Mutate authorization checks, validation guards, idempotency conditions, retry limits, transaction rollbacks, and feature-flag defaults. Verify the test fails for the unsafe mutation and passes for the intended implementation. For security-sensitive code, make a small explicit table of allowed and denied cases and ensure mutations that invert a predicate are detected.

### 65.5. Keep mutation runs bounded and reproducible

- Run a focused mutation set locally and in pull requests; run broader sets on a schedule or before releases.
- Pin tool versions and record source revision, mutation configuration, timeout, and test command.
- Preserve mutant identifiers and failure output so a survivor can be reproduced.
- Use timeouts to stop infinite-loop mutants, but distinguish timeout from a killed mutant.
- Avoid parallel mutation workers that share a database, filesystem, or other mutable resource.

### 65.6. RSpec-specific tooling boundary

Mutation tools differ in which test frameworks and Ruby syntax they support. Confirm the selected tool explicitly supports the installed RSpec version and the relevant Rails integration. Do not assume a mutation tool designed around one adapter runs Minitest tests correctly. Run a known-mutation smoke test before adopting it as a quality gate.

### 65.7. Review checklist

- Are critical domain predicates and invariants prioritized?
- Do examples test boundary values and negative paths?
- Are survivors classified and reproducible?
- Are equivalent mutants documented instead of silently ignored?
- Are timeouts distinguished from killed mutants?
- Is the mutation scope bounded for CI?
- Has the tool been proven to execute the repository's actual RSpec adapter?
- Are mutation scores interpreted alongside coverage, integration, security, and production incidents?

### 65.8. Sources and tool-version boundaries

- [Mutation Testing — Martin Fowler](https://martinfowler.com/articles/micro-mutations.html) — practical interpretation of mutation testing and test effectiveness.
- [Mutant](https://github.com/mbj/mutant) — Ruby mutation testing tool; confirm current supported test adapter and Ruby versions before adoption.
- [RSpec Core documentation](https://rspec.info/documentation/) — RSpec behavior and matcher APIs used by the examples.

A mutation score is not a substitute for review of domain requirements, authorization matrices, integration contracts, or tests for external side effects.

## 66. Advanced accessibility regression testing for Rails browser and system tests

Accessibility tests should verify the user-facing contract, not only the presence of ARIA attributes. Combine semantic DOM assertions, keyboard interaction tests, automated accessibility rules, and manual assistive-technology review. Automated scans catch only a subset of WCAG issues.

### 66.1. Prefer native semantics and accessible names

Use native buttons, links, labels, form controls, headings, and landmarks where possible. Test the control a user can identify and operate, not a brittle CSS class or framework-generated wrapper.

```ruby
require "rails_helper"

RSpec.describe 'sign-in page', type: :system do
  it 'exposes labeled controls and a clear page structure' do
    visit new_session_path

    expect(page).to have_css('main')
    expect(page).to have_css('h1', text: 'Sign in')
    # have_field locates each input by its associated visible label.
    expect(page).to have_field('Email')
    expect(page).to have_field('Password')
    expect(page).to have_button('Sign in')
  end
end
```

Exact Capybara selector support depends on the installed version and driver. Prefer accessible role/name selectors only when the installed Capybara version supports them; otherwise combine labels, native elements, and a browser accessibility scanner.

### 66.2. Exercise keyboard-only paths

- Reach every interactive control with the keyboard.
- Confirm visible focus is not removed or obscured.
- Verify dialogs trap focus only while modal, close by the expected keyboard interaction, and return focus to the invoking control.
- Ensure custom widgets implement the expected keyboard interaction model rather than using clickable non-semantic `div` elements.
- Test logical tab order after validation errors and dynamic updates.

### 66.3. Forms, errors, and status announcements

Test label association, required-field instructions, error association, summary navigation, and focus behavior after invalid submission. Verify success/error status is programmatically exposed without relying only on color or transient visual placement. Avoid asserting a specific screen-reader speech string unless it is part of a supported product requirement.

### 66.4. Dynamic content and asynchronous updates

For Turbo/Stimulus/AJAX updates, verify the updated region is discoverable, relevant status changes are announced where required, focus remains predictable, and hidden stale content is not still exposed. Test loading, empty, success, and error states.

### 66.5. Automated scanner checks are a layer, not certification

Integrate a maintained accessibility scanner in system/browser tests where possible. Pin the scanner and rule-set version, keep a reviewed baseline for legacy violations, and fail on new serious violations. Avoid suppressing an entire page or rule to silence one known issue. Manual keyboard and screen-reader checks remain necessary for interaction, meaning, and context.

### 66.6. Visual accessibility and responsive presentation

Test text zoom/reflow, high-contrast/forced-color behavior where supported, non-color cues, minimum target sizing, and meaningful contrast for text and controls. Screenshot snapshots alone do not prove contrast, semantics, or keyboard usability.

### 66.7. Accessible component contract

For shared components, create reusable examples for buttons, dialogs, menus, tabs, forms, alerts, and navigation. Run the same contract against each theme/layout variant and host application. Ensure disabled, busy, invalid, expanded, and selected states are reflected with appropriate semantics.

### 66.8. Accessibility review checklist

- Are native semantics used before custom ARIA?
- Does every input have a usable accessible name and instructions?
- Can all workflows be completed by keyboard?
- Is focus visible, predictable, and restored after dialogs?
- Are errors and asynchronous status updates programmatically available?
- Are hidden and expanded states accurate?
- Are automated violations triaged with owners rather than broadly suppressed?
- Are zoom/reflow, contrast, and non-color cues considered?
- Is there a manual assistive-technology review for critical flows?

### 66.9. Sources and version-sensitive boundaries

- [W3C WCAG 2.2 Quick Reference](https://www.w3.org/WAI/WCAG22/quickref/) — success criteria and techniques; use the conformance level promised by the product.
- [WAI-ARIA Authoring Practices Guide](https://www.w3.org/WAI/ARIA/apg/) — interaction patterns for widgets such as dialogs, tabs, and menus.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — browser/system test integration; use the guide matching the Rails version.
- [Capybara documentation](https://github.com/teamcapybara/capybara) — browser interaction and selector APIs; verify driver-specific behavior.

Automated scans are not a WCAG conformance certificate. Critical workflows still require manual keyboard, screen-reader, zoom, and context review.

## 67. Advanced feature-flag, configuration-rollout, and progressive-delivery testing

Feature flags create runtime behavior branches that must be tested as explicit contracts. Keep domain decisions behind an application-owned wrapper so tests do not depend on a vendor SDK's global singleton or network service. The examples use an illustrative `FeatureFlags` wrapper; adapt names and arguments to the application's actual interface.

### 67.1. Test both flag states and the default

```ruby
RSpec.describe CheckoutFlow do
  let(:actor) { instance_double(User) }
  let(:feature_flags) { instance_double(FeatureFlagReader) }
  subject(:flow) { described_class.new(feature_flags: feature_flags) }

  it 'selects the new flow when the flag is enabled for the actor' do
    allow(feature_flags).to receive(:enabled?)
      .with(:new_checkout, actor: actor)
      .and_return(true)

    expect(flow.mode_for(actor)).to eq(:new)
  end

  it 'preserves the legacy flow when the flag is disabled' do
    allow(feature_flags).to receive(:enabled?)
      .with(:new_checkout, actor: actor)
      .and_return(false)

    expect(flow.mode_for(actor)).to eq(:legacy)
  end
end
```

Avoid tests that only assert the flag SDK method was called. Verify the resulting user-visible behavior, persisted state, and side effects.

### 67.2. Validate targeting context and isolation

- Test the targeting key, tenant, role, plan, locale, and other approved context fields that affect evaluation.
- Ensure context from one request/job/user cannot leak into another evaluation.
- Test missing, malformed, and conflicting context explicitly.
- Do not pass unnecessary personal data to flag providers; verify that PII is minimized or pseudonymized.
- Check that administrative overrides are authorized and audited.

### 67.3. Percentage rollout must be stable for the intended subject

A user included in a percentage cohort should not randomly flip on every request. Test the provider's documented deterministic bucketing contract with stable subject identifiers, but do not hard-code vendor hash outputs unless they are a published API guarantee. Test cohort behavior with representative subjects and record the targeting key used.

### 67.4. Define provider failure and safe fallback behavior

For every critical flag, decide whether provider failure means fail-open, fail-closed, or use a local default. Test timeout, unavailable provider, malformed response, missing flag, type mismatch, and stale cached value. The safe fallback is domain-specific: a payment/authorization/security decision must not inherit the same policy as a cosmetic UI experiment.

### 67.5. Test kill switches and operational controls

Verify the kill switch changes behavior at the supported consistency boundary, that emergency overrides are access-controlled, and that disabling a feature does not leave incompatible persisted state or background jobs. Test propagation delay honestly; do not assert instantaneous global consistency unless the provider guarantees it.

### 67.6. Cache, jobs, and long-lived process boundaries

- Test cache invalidation or bounded staleness when a flag changes.
- Ensure background jobs evaluate flags with the intended actor/context at execution time or capture a documented snapshot at enqueue time.
- Test thread/fiber/request isolation when context is ambient.
- Ensure long-lived workers refresh provider state and do not retain stale targeting context across jobs.
- Test behavior during deploy overlap when old and new code may both encounter the same flag or stored data.

### 67.7. Remove obsolete flags safely

Track flag owner, purpose, creation date, expected removal condition, and dependent code paths. Before deletion, test that the chosen permanent branch is covered and remove stale tests for the retired branch only after rollout completion. Do not let a temporary flag become an undocumented permanent configuration surface.

### 67.8. Feature-flag review checklist

- Is every flag behind a narrow application-owned interface?
- Are enabled, disabled, missing, invalid, and provider-failure states covered?
- Is targeting context explicit, isolated, and minimized for PII?
- Is cohort assignment stable for the same subject?
- Is each flag's fallback policy appropriate to the risk?
- Are kill-switch authorization and propagation boundaries tested?
- Are caches, jobs, workers, and deploy overlap covered?
- Is every temporary flag owned and scheduled for removal?

### 67.9. Sources and version-sensitive boundaries

- [OpenFeature Evaluation Context specification](https://openfeature.dev/specification/sections/evaluation-context/) — targeting keys and contextual evaluation data.
- [OpenFeature concepts: Evaluation Context](https://openfeature.dev/docs/reference/concepts/evaluation-context/) — context propagation and privacy considerations.
- [W3C Evaluating Web Accessibility Overview](https://www.w3.org/WAI/test-evaluate/) — explains why automated tools cannot alone determine accessibility.
- [Rails testing guide](https://guides.rubyonrails.org/testing.html) — integration/system test boundaries for exercising the user-visible result.

Provider semantics differ. Verify caching, fractional rollout, hooks, context propagation, and failure behavior in the exact SDK/provider version used by the application.

## 68. Documentation correctness, executable examples, and API-version audit

A handbook is useful only when its examples are accurate for a stated dependency set and its limitations are visible. This section defines how to review the reference itself. It is a documentation-quality process, not a claim that every illustrative snippet has been run inside every possible Rails application.

### 68.1. Use an evidence hierarchy for version-sensitive behavior

Resolve disagreements in this order:

1. The consuming repository's `Gemfile.lock`, `.ruby-version`, CI matrix, and application configuration establish the versions actually in use.
2. Public API documentation for those exact versions establishes supported method signatures and semantics.
3. Official upgrade guides, release notes, and deprecation notices explain behavioral transitions.
4. Maintained upstream examples can clarify intended use, but must be reconciled with the installed release.
5. Blog posts, older books, forum answers, and memory are leads—not authority for version-sensitive APIs.

RSpec Core, Expectations, Mocks, and RSpec Rails are separately released components. Do not infer the compatible RSpec Rails major from the RSpec Core version alone. Rails helpers and adapters must also match the application's Rails version. This handbook's RSpec Core 3.13 examples are not a promise that every RSpec Rails release or every Rails release exposes the same integration metadata.

### 68.2. Classify each example by its verification status

Use explicit review labels in authoring notes or pull requests:

- **Syntax-checked:** the fenced Ruby parses with the selected Ruby interpreter.
- **Isolated-executed:** the example ran in a minimal harness with declared dependencies.
- **Application-executed:** the example ran in a consuming Rails application's configured test environment.
- **Adapter-verified:** the behavior was checked against the named database, queue, cache, storage, or browser adapter.
- **Illustrative:** the code demonstrates a pattern but intentionally omits application-specific setup.

Never report a syntax check as runtime verification. Never imply that an in-memory test adapter proves a production adapter's semantics. If an example depends on host helpers such as `sign_in`, `create`, `users(:member)`, or a project-specific factory, state that assumption beside the example.

### 68.3. Make examples reviewable and safely adaptable

A useful example identifies its test boundary, relevant setup, action, observable outcome, and cleanup responsibility. Prefer a small complete example over a long fragment that silently relies on global state. When a snippet is intentionally partial, say what the host application must provide.

Review for hidden environmental assumptions: default time zone, locale, database adapter, transactional fixtures, queue adapter, storage service, browser driver, environment variables, current directory, filesystem permissions, and process state. Use temporary directories and test-owned resources. Never include real credentials, production identifiers, or destructive commands without a disposable-target guard.

### 68.4. Prefer public contracts over private test-framework internals

Examples should use documented public APIs. Avoid reaching into private RSpec internals, Rails loader internals, adapter implementation state, or undocumented Minitest runner methods. A private API may be useful for framework development, but it is not a stable application-testing recommendation.

Use semantic assertions and public observable outcomes. If a test must observe an instrumentation event or framework callback, link the public event/API contract and verify the event payload for the installed version. Do not assert incidental object IDs, unordered hash output, internal SQL formatting, or exact exception wording unless that detail is itself a supported contract.

### 68.5. Preserve the RSpec/Minitest boundary in reviews

RSpec-owned examples use RSpec groups, hooks, matchers, metadata, shared contexts, and doubles. Minitest-owned examples use `Minitest::Test` or the corresponding Rails test case, setup/teardown, assertions, and Minitest mocks/stubs. Shared concepts may be explained once in neutral prose, but code should not mix test runners or assume their lifecycle semantics are interchangeable.

### 68.6. Validate syntax, execution, and integration as separate gates

For every Ruby fence, run the syntax check with the Ruby version intended by the document. Then execute selected examples in a minimal test harness. For Rails examples, run them in a disposable application configured with the relevant Rails/RSpec Rails versions. For adapter-dependent examples, name the adapter and run the focused integration check. Record skipped checks rather than silently treating them as passed.

### 68.7. Check links, anchors, and source traceability

Every internal Markdown link must point to an existing file and a real heading anchor. External links should point to official versioned documentation where available. Source notes should explain which claim a reference supports; a long undifferentiated link list is not sufficient provenance. Recheck links after renaming headings or moving sections.

### 68.8. Control duplication and cross-reference drift

Before adding a topic, search both handbooks and the README index. Extend the canonical section when possible. When a topic genuinely spans multiple boundaries, keep one canonical explanation and use a short cross-reference rather than copying the same checklist or example into several places. Re-run the README coverage-index check after every section-number change.

### 68.9. Documentation release review checklist

- [ ] Ruby, Rails, RSpec, RSpec Rails, Minitest, and adapter versions are identified or clearly marked as examples.
- [ ] Version-sensitive signatures were checked against public documentation for the target release.
- [ ] Every code example is labeled implicitly or explicitly as illustrative, syntax-checked, executed, or adapter-verified.
- [ ] Host-specific helpers and configuration assumptions are stated.
- [ ] No snippet leaks credentials, depends on production resources, or performs unguarded destructive work.
- [ ] RSpec and Minitest examples remain framework-specific.
- [ ] Markdown fences, section numbering, local anchors, source links, README index, and release metadata pass validation.
- [ ] The release summary distinguishes static checks from runtime and integration checks.


### 68.10. Recorded Rails/RSpec application-execution evidence

A separate integration record in the companion `agentic-rails-pack` documents a Rails 8.0 application using `rspec-rails` 8.0. Its Iteration 135 changelog states that six RSpec testing patterns—request specs, job/mail enqueueing, mailer specs, FactoryBot traits, shared examples, and verifying doubles—were exercised together as **15 examples with 0 failures**. The same record describes three deliberate mutations that each caused the suite to fail: dropping a job enqueue, making the job ignore order status, and renaming a gateway keyword.

The same iteration records a separate `rspec-request-contract` reference that ran as **4 examples** in the Rails 8.0 application. Four mutations of the executed request spec each caused a failure. The companion patterns themselves identify their example environment as `rspec-rails` 8.0 on Rails 8.0.

Treat these as **application-executed evidence for those named examples and that specific dependency/application combination**. The source is the companion pack's [Iteration 135 changelog record](https://github.com/shubhamtaywade82/agentic-rails-pack/blob/773c5168dcd3f0c3d74de5e7fa6e037937d6d324/CHANGELOG.md) and the corresponding [RSpec request-spec pattern](https://github.com/shubhamtaywade82/agentic-rails-pack/blob/773c5168dcd3f0c3d74de5e7fa6e037937d6d324/patterns/testing/rspec-request-spec.md).

This evidence does **not** mean that all 161 Ruby fences in this handbook were executed, that the pack's RSpec 3.13 lockfile contains `rspec-rails`, or that every Rails/database/queue/storage/browser adapter is certified. The separate 12-example Rails-fixture control gate is a different check whose Rails fixture source files are classified as static-only. The current documentation-validation container still has no Rails/RSpec Rails bundle or consuming application lockfile, so these app-level examples cannot be reproduced locally in this iteration.

### 68.11. Handbook-fence dependency triage — 2.61.0

The current handbook contains **161 fenced Ruby blocks**. A first-pass lexical dependency scan was used to route each block to a suitable execution lane. The scan does not infer that a block is independently runnable: many snippets intentionally omit the application classes, fixtures, factories, routes, schema, credentials, or setup needed by a consuming project.

The following primary buckets are mutually exclusive. The classification precedence is browser/system, persistence/factory, Rails integration, external test tooling/Appraisal, process/filesystem/CLI, then RSpec Core/pure-Ruby candidate.

| Primary execution lane | Blocks | Classification rule |
|---|---:|---|
| RSpec Core / pure-Ruby candidate | 50 | No explicit Rails, persistence/factory, browser, external-tool, or process/CLI marker was found. These are candidates for a minimal RSpec harness, not proof of self-contained execution. |
| Rails integration | 22 | Rails API, helper, or test-type markers are present without a higher-priority persistence/factory or browser marker. |
| Persistence / factory-backed | 76 | FactoryBot/factory calls or database/persistence lifecycle markers are present; some also require Rails. |
| Browser / system | 5 | Capybara/browser navigation or page API markers are present. |
| External test tooling / Appraisal | 4 | WebMock, SimpleCov, PropCheck, or Appraisal DSL markers are present. |
| Process / filesystem / CLI | 4 | Open3, Rake, StringIO, temporary-file, or related process/filesystem markers are present without a higher-priority category. |
| **Total** | **161** | Every fenced Ruby block assigned exactly one primary lane. |

Additional lexical markers overlap those primary lanes and therefore must not be added to the totals: 79 blocks mention Rails-specific APIs/helpers/test types; 63 contain factory APIs; 32 contain database/persistence operators; 7 contain job/mail/async markers; 9 contain upload/storage markers; 5 contain browser markers; 4 contain explicit external test-tool/Appraisal markers; 8 contain process/filesystem/CLI markers; and 6 contain I18n markers. These counts describe text markers, not the number of successful integration tests or exact transitive dependencies.

All **161/161** Ruby fences passed `ruby -c` under Ruby 3.3.8. The exact local attempt to install `rspec` 3.13.2 failed because DNS could not resolve `rubygems.org`; no RSpec gem or cached gem package is available in this container. Consequently, none of the current 161 fences was runtime-executed in this iteration.

The companion pack's successful [Validate skills run #2476](https://github.com/shubhamtaywade82/agentic-rails-pack/actions/runs/51576252383) provides separate runtime evidence: its full pack RSpec suite reported **1,105 examples, 0 failures, 6 pending** on each Ruby 3.2, 3.3, and 3.4 matrix job. Its separate curated handbook runner reported **3 examples, 0 failures** per matrix job. The runner executes one fixed slug-normalizer spec; it does not extract this handbook's fenced examples. The same CI validator reported its embedded v2.47.0 handbook snapshot (152 RSpec / 148 Minitest blocks), not this v2.61.0 handbook (161 RSpec blocks).

Treat these results separately:

- **Syntax-checked:** current handbook Ruby fences, 161/161.
- **Pack suite runtime:** the companion repository's own RSpec suite, 1,105 examples with 6 pending per Ruby matrix job.
- **Curated handbook runtime:** the fixed slug-normalizer example, 3 examples per Ruby matrix job.
- **Current handbook runtime:** still pending; no current handbook fence has been represented as runtime-executed by the evidence above.
- **Rails/adapter runtime:** remains dependent on a consuming application's exact lockfile, schema, test helpers, database, queue, cache, storage, mail, and browser configuration.

The v2.61.0 next-step recommendation to execute 50 core/pure-Ruby candidates is superseded by the corrected v2.62.0 triage in §68.12: 17 of those candidates were re-routed, leaving 33 candidates that still need per-fence readiness checks. Preserve each source fence's intent; do not silently rewrite an illustrative fragment into a different test merely to make it run.

### 68.12. Refined dependency triage and standalone Ruby subject probes — 2.62.0

The v2.61.0 "RSpec Core / pure-Ruby candidate" bucket was intentionally a first-pass lexical route, not proof of purity. A second scan recognized additional Rails/Active Support, Active Record, browser, and WebMock markers that the initial patterns did not capture. Seventeen of the original 50 candidates therefore move to a more appropriate dependency lane. The revised mutually exclusive primary counts still account for every one of the 161 Ruby fences:

| Refined primary execution lane | Blocks | Interpretation |
|---|---:|---|
| RSpec Core / Ruby-only candidate | 33 | No marker for Rails/Active Support, persistence/factories, browser, external tooling, or process/CLI was found. This is still only a candidate lane; some blocks require application-defined constants or test setup. |
| Rails / Active Support | 37 | Rails APIs, Active Support, I18n, Rails test helpers, GraphQL/Rails integration markers, or enqueue matchers are present. |
| Persistence / factory | 73 | Active Record, database operations, connection routing, persistence lifecycle, or factory APIs are present. |
| Browser / system | 10 | Capybara and browser/page interaction markers are present. |
| External tooling / Appraisal | 4 | WebMock, VCR, PropCheck, SimpleCov, Appraisal, or mutation-tool markers are present. |
| Process / filesystem / CLI | 4 | Open3, StringIO, temporary-file/directory, Rake, or process/filesystem markers are present. |
| **Total** | **161** | Each Ruby fence is assigned one primary lane by the documented rule order. |

The 17 fence ordinals moved out of the first-pass candidate bucket are **22, 36, 42, 50, 67, 85, 97, 104, 122, 123, 124, 125, 127, 128, 141, 142, and 146**. The missed markers included `insert_all`, `have_enqueued_mail`, `create_list`, `file_fixture`, `stub_request`, `travel_to`, `Time.zone`, GraphQL schema APIs, I18n, `ActiveRecord`, `ApplicationRecord`, and `connected_to`. This correction is important: absence of a few obvious tokens such as `rails` or `factory_bot` does not establish a pure-Ruby dependency set.

The remaining 33 candidates break down as follows. Fence ordinals refer to their order among the Ruby fences in this version of `RSPEC.md`, not section numbers.

| Candidate shape | Count | Fence ordinals |
|---|---:|---|
| RSpec spec blocks | 18 | 1, 2, 11, 44, 46, 49, 71, 72, 74, 77, 83, 89, 138, 139, 140, 154, 157, 159 |
| RSpec configuration / DSL fragments | 8 | 3, 4, 13, 15, 16, 17, 87, 155 |
| RSpec expectation fragments | 4 | 5, 7, 12, 76 |
| Ruby helper / class / matcher fragments | 3 | 10, 80, 156 |

These are not 33 interchangeable executable specs. Configuration snippets need a real RSpec configuration context; expectation fragments need their containing example and values; many spec groups reference application-owned classes or collaborators; fences 44 and 154 explicitly require local libraries (`my_gem` and `my_library`). Fence 10 defines a custom RSpec matcher and still requires RSpec. The two standalone Ruby subjects below were suitable for plain-Ruby behavior probes without changing their source:

- Fence **80**, `wait_until`: verified successful polling, the observation count, and the deadline-exhaustion error.
- Fence **156**, `Discount`: verified rounding, zero/full discount boundaries, and invalid total/percentage inputs.

A reproducible standard-library-only probe loaded those two exact source fences and passed **8 behavior checks, 0 failures**. It does not load RSpec and is not counted as execution of an RSpec example. The companion probe is kept outside the three-file reading archive at `source-audit/rspec-pure-ruby-subject-probe.rb`; the fence classifier and its JSON result are `source-audit/classify-rspec-fences.py` and `source-audit/rspec-fence-triage-v2.62.0.json`.

The RSpec runtime gate was retried with an isolated gem path using `gem install rspec -v 3.13.2 --no-document`. RubyGems DNS resolution again failed for `rubygems.org`, and `require "rspec/core"` still raises `LoadError`. Accordingly, **0 of the 161 current handbook fences has been executed by RSpec**. The 161 Ruby fences and 148 Minitest Ruby fences both continue to pass `ruby -c` under Ruby 3.3.8. Do not convert the two plain-Ruby subject probes, syntax checks, or companion-pack CI results into an RSpec runtime claim.

At v2.62.0, the next step was to run 18 candidate spec blocks and the configuration/expectation fragments. That recommendation is superseded by this section’s corrected v2.63.0 routing: 17 Core/Ruby-only spec blocks remain, while fences 70 and 71 belong to the Rails/Active Support lane. Resolve each block's host-class and local-gem setup from its own documented assumptions; do not invent substitute domain implementations. Rails/Active Support, persistence/factory, browser, external-tool, and process lanes remain separate execution jobs with their own dependency bundles.

### 68.13. Spec-block readiness audit and corrected Rails marker routing — 2.63.0

A further review of the 32 remaining Core/Ruby-only candidate fences checked for CamelCase framework constants as well as underscored gem names. It found two remaining routing misses: fence **70** uses `ActiveSupport::Logger` and `StringIO`, while fence **71** uses `ActiveSupport::Notifications`. The earlier lexical rule recognized `active_support` but not the CamelCase constant `ActiveSupport`; fence 70 had consequently been routed to Process/CLI and fence 71 to Core/Ruby-only. Both now belong to the Rails/Active Support lane. The updated classifier matches either `ActiveSupport` or `active_support`.

The corrected primary-lane counts are now:

| Refined primary execution lane | Blocks | Interpretation |
|---|---:|---|
| RSpec Core / Ruby-only candidate | 32 | No known Rails/Active Support, persistence/factory, browser, external-tool, or process/CLI marker was found in the reviewed fences. This remains lexical triage, not dependency proof. |
| Rails / Active Support | 39 | Includes both underscored and CamelCase framework constants, Rails APIs, Active Support, I18n, Rails helpers, and Rails integration markers. |
| Persistence / factory | 73 | Active Record, database, persistence lifecycle, and factory markers. |
| Browser / system | 10 | Capybara and browser/page interaction markers. |
| External tooling / Appraisal | 4 | WebMock, VCR, PropCheck, SimpleCov, Appraisal, or mutation-tool markers. |
| Process / filesystem / CLI | 3 | Open3, StringIO, temporary-file/directory, Rake, or process/filesystem markers not already routed to a higher-priority lane. |
| **Total** | **161** | Every current Ruby fence is assigned one primary lane. |

The 32 Core/Ruby-only candidates now comprise **17 RSpec spec blocks**, 8 configuration/DSL fragments, 4 expectation fragments, and 3 Ruby helper/class/matcher fragments. Their fence ordinals are recorded in `source-audit/rspec-fence-triage-v2.63.0.json`. The 17 Core spec-block candidates are fences **1, 2, 11, 44, 46, 49, 72, 74, 77, 83, 89, 138, 139, 140, 154, 157, and 159**. Fences **70 and 71** are additional Rails/Active Support spec blocks, bringing this focused dependency review to **19 spec blocks**.

A manual dependency audit extracted those 19 source fences without changing their behavior, checked each with Ruby 3.3.8 `ruby -c`, searched the entire handbook for matching class/module definitions, and recorded its external requirements. Results: **19/19 syntax checks passed; 0 RSpec examples runtime-executed**. The dependency findings are:

| Runtime-ready candidate | Source dependency and required setup | Fence |
|---|---|---:|
| Self-contained RSpec example | The temporary `ENV` around-hook example needs RSpec Core only. | 83 |
| Standard-library-assisted RSpec example | The thread/queue example also needs `require "timeout"`; Ruby 3.3.8 does not load `Timeout` by default. | 77 |
| Companion-helper-assisted RSpec example | The `Discount` class from fence 156 must be loaded before the spec in fence 157. The audit uses that exact source, not a replacement implementation. | 157 |

The other **14 Core spec blocks** need consumer-owned classes, collaborators, local gems, or adapter implementations. Fences 44 and 154 explicitly require local libraries (`my_gem` and `my_library`); fence 46 requires the consumer's `MyGem::MemoryAdapter` implementation. Fences 70 and 71 require Active Support and the host `PaymentLogger` / `InvoiceIssuer` classes. These implementations are deliberately not fabricated in the handbook audit.

Three execution-ready candidate files were prepared in `source-audit/rspec-core-ready-v2.63.0/`. Each is syntax-checked; none was run because `rspec` 3.13.2 and its component gems are absent. The installation attempt in this iteration again failed because DNS could not resolve `rubygems.org`. The prepared files are a queued execution set, not runtime evidence. `source-audit/audit-rspec-spec-blocks.py`, `source-audit/rspec-spec-block-dependency-audit-v2.63.0.md`, and its JSON manifest provide the reproducible audit.

This supersedes the v2.62.0 primary-lane counts and its recommendation to run 18 Core spec blocks: the corrected Core count is **17**, with the two newly recognized Rails examples assigned to the Rails lane. Syntax checks still do not prove RSpec matcher, hook, verifying-double, or behavioral correctness.

### 68.14. Core DSL/expectation API review and dependency corrections — 2.64.0

The next execution batch was prepared from the remaining Core/Ruby-only fragments after the v2.63 dependency audit. A repeat attempt to install the pinned `rspec` 3.13.2 meta-gem failed because this environment cannot resolve `rubygems.org`; no RSpec runtime result is claimed. The absence was checked against the local gem paths, system package database, apt cache, and gem archives: no RSpec Core/Expectations/Mocks packages or cached archives are available.

A source/API review checked the eight configuration/DSL fragments against the RSpec 3.13 public configuration and hook APIs:

- Fence 3: configuration-level `around(:example, :external_resource)` hook and `ensure` cleanup.
- Fence 4: group metadata and metadata-filtered `before(:example, :external_resource)` hook.
- Fence 13: mock configuration for `verify_partial_doubles` and `verify_doubled_constant_names`.
- Fence 15: conditional focus filtering with `filter_run_when_matching :focus`.
- Fence 16: `example_status_persistence_file_path` for the `--only-failures` / `--next-failure` runner options.
- Fence 17: baseline `expect_with` and `mock_with` configuration, including `:expect` syntax.
- Fence 87: `around`-hook cleanup after partial setup; the adjacent prose correctly warns that cleanup which can raise needs nested `ensure` handling.
- Fence 155: `config.order = :random` for randomized example ordering.

No unsupported public RSpec Core/Mocks configuration call was found in this pass. This is source/API review only; none of these fragments was loaded by an RSpec runtime. The `TestResource` API in fence 3 and resource creation/removal methods in fence 87 remain illustrative host placeholders.

The ordered classifier was also checked for Rails-only matchers. Fence **5** uses `have_http_status`, which is supplied by RSpec Rails and is documented for request/controller/feature specs. It was incorrectly retained in the Core/Ruby-only bucket by the previous marker set. The v2.64 classifier recognizes `have_http_status` and routes that fence to Rails/Active Support. The corrected mutually exclusive lanes now total:

| Primary execution lane | Fences |
|---|---:|
| RSpec Core / Ruby-only candidates | 31 |
| Rails / Active Support (including fence 5) | 40 |
| Persistence / factory | 73 |
| Browser / system | 10 |
| External tooling / Appraisal | 4 |
| Process / filesystem / CLI | 3 |
| **Total** | **161** |

The 31 Core/Ruby-only candidates contain 17 spec blocks, 8 configuration/DSL fragments, 3 expectation fragments, and 3 Ruby helper/class/matcher fragments. Fence 5 is no longer counted among the expectation fragments because its matcher is RSpec Rails-specific.

A second dependency defect was found in fence **12**: the example references `Timeout::Error`, but Ruby 3.3.8 does not define `Timeout` until `timeout` is required. A direct runtime probe raised `NameError: uninitialized constant Timeout` without the require. The example now begins with `require "timeout"`; `ruby -rtimeout -e 'p Timeout::Error'` confirms the constant is then available. This fixes the snippet's missing standard-library load; it does not execute its RSpec mock expectations.

The 14 remaining Core configuration/expectation/helper fragments (8 + 3 + 3) passed independent `ruby -c` checks. Syntax checks do not verify matcher availability, hook ordering, mock verification, or framework behavior. RSpec examples actually runtime-executed from the current handbook remain **0 / 161**.

Source references reviewed:

- [RSpec Core 3.13 Hooks](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Hooks) — `around`, metadata conditions, and hook execution semantics.
- [RSpec Core 3.13 Configuration](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Configuration) — conditional filtering, persistence path, ordering, and core configuration.
- [RSpec Mocks 3.13 Configuration](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/Configuration) — verifying partial doubles and doubled constant names.
- [RSpec Core 3.13 command-line ordering](https://rspec.info/features/3-13/rspec-core/command-line/order/) — random ordering and seed reproduction.
- [RSpec Rails supported versions and matcher list](https://github.com/rspec/rspec-rails) — `have_http_status` is an RSpec Rails matcher available to request/controller/feature specs; choose the Rails-compatible RSpec Rails release line.

### 68.15. Rails / Active Support dependency audit and example corrections — 2.65.0

The v2.64 primary-lane scan assigned 40 of the 161 Ruby fences to Rails / Active Support / I18n. A further API-shaped scan corrected three lexical false positives: fence **48** is Appraisal dependency-set DSL (external tooling), fence **97** uses GraphQL-Ruby schema APIs (external tooling), and fence **160** contains the literal input string `"Rails Testing"` but no Rails API (RSpec Core). The revised classifier uses API-shaped markers rather than treating every occurrence of the word `Rails` as a Rails dependency.

The v2.65 mutually exclusive routing now assigns all 161 fences as follows:

| Primary execution lane | Fences | Interpretation |
|---|---:|---|
| RSpec Core / Ruby-only candidate | 32 | No higher-priority framework, persistence, browser, tooling, or process marker. Still requires per-example setup review. |
| Rails / Active Support / I18n | 37 | Rails, Active Support, Rails test helper, I18n, Active Storage, request/engine, or Rails application API markers. |
| Persistence / factory | 73 | Persistence, Active Record, database lifecycle, or factory APIs. |
| Browser / system | 10 | Capybara and browser/page APIs. |
| External tooling / Appraisal | 6 | WebMock/VCR/PropCheck/SimpleCov/Appraisal/GraphQL-Ruby markers. |
| Process / filesystem / CLI | 3 | Open3, StringIO, temporary files/directories, or process/filesystem operations. |
| **Total** | **161** | Every Ruby fence is assigned exactly one primary lane. |

The 38 Rails-lane fences are **5, 14, 19, 31, 32, 36, 39, 43, 47, 50, 51, 57, 65, 68, 70, 71, 85, 90, 91, 95, 104, 108, 110, 120, 121, 122, 123, 124, 125, 127, 128, 131, 132, 147, 149, 151, and 153**. This is a routing inventory, not proof that Active Support alone is enough for every example. Several blocks need a Rails application, RSpec Rails, Active Record, Active Storage, application routes/models, locales, credentials, queue adapters, or test-specific service configuration.

#### Findings from the Rails-lane review

- **Explicit standard-library dependencies:** added `require "json"` to fences 43 and 50, `require "stringio"` to fence 70, `require "base64"` and `require "digest"` to fence 108, `require "stringio"` to fence 110, and `require "digest"` to fence 132. These examples still require their documented Rails/application context.
- **Time helper setup:** fence 85 now explicitly includes `ActiveSupport::Testing::TimeHelpers`, matching the self-contained setup shown in §36.1.
- **Real commit semantics:** fence 51 tests an `after_commit` side effect. Rails' default transactional tests roll back their outer test transaction; this does not prove a completed outer commit. The example now states that it must run in a dedicated commit-capable lane with the transactional wrapper disabled for that group and with explicit cleanup. The sample deletes its created row in `ensure`.
- **RSpec spy lifecycle:** fence 104 previously stubbed `ProductSummary.load_from_database` only in the first example, then used `have_received` in a second example. RSpec resets stubs between examples, and `have_received` requires the method to have been stubbed beforehand on a non-spy object. The second example now defines its own stub. The cache-clear call is explicitly conditional on a per-example isolated cache store/namespace; it must not clear shared cache state.
- **Secret-safe matcher output:** fence 132 previously compared raw test and production key strings with `not_to eq`, which could render secret values in a failure diff. It now compares a SHA-256 digest against a protected `PRODUCTION_ENCRYPTION_PRIMARY_KEY_SHA256` CI variable and asserts the boolean result, so raw key values are not passed to RSpec's matcher diff.
- **Unicode coverage scope:** fence 95 demonstrates a successful supported-Unicode round trip only. It does not itself cover malformed byte sequences described in §46.5; consuming applications should add a malformed-input example with their documented error/replacement contract.
- **Active Storage execution boundary:** fences 91, 108, and 110 require an isolated test storage service and application-specific attachment/authentication setup. Fence 110 also requires Active Job's `:test` adapter. These are not verified by syntax checks or an in-memory substitute alone.
- **I18n examples:** fences 121–128 rely on the consuming application's route policy, locale dictionaries, fallback configuration, pluralization data, time-zone formats, and Active Model translation entries. Replace illustration values with the application's own locale contracts before using them as regression tests.

#### Runtime and verification boundary

Ruby 3.3.8 is available, but this container has no Rails, Active Support, Active Record, I18n, RSpec, or RSpec Rails gems installed. The attempt to install RSpec 3.13.2 remains blocked because DNS cannot resolve `rubygems.org`; therefore **none of these 38 Rails-lane fences was executed** in this iteration. The corrected full classifier self-tests passed **7/7**, and the complete handbook remains syntax-checked separately (see the release review). API behavior was reviewed against the official Rails 8.1 testing guide, Active Record transaction API, RSpec Mocks 3.13, and Active Storage guide; source review is not runtime certification.

Relevant version-sensitive references:

- [Rails 8.1 Testing Guide — transactional tests](https://guides.rubyonrails.org/v8.1/testing.html) — default test transactions are rolled back; tests that disable transactional wrapping must clean up their own data.
- [ActiveRecord::Transaction API](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Transaction.html) — `after_commit` runs after the transaction is fully committed.
- [RSpec Mocks 3.13 `have_received`](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/ExampleMethods.html) — on ordinary objects the method must have been stubbed before received-message verification.
- [Active Storage Overview](https://guides.rubyonrails.org/active_storage_overview.html) — test storage configuration and cleanup of test-created files.

This supersedes the v2.64.0 lane table. The next dependency lane is Persistence / factory (73 fences), after which browser/system (10), external tooling (6), and process/filesystem/CLI (3) remain. No RSpec runtime claim is made for the current 161-fence corpus.

### 68.16. Persistence and factory dependency audit — 2.66.0

The v2.65 classifier assigned 73 of the 161 RSpec Ruby fences to the Persistence/factory lane. This review examined all 73 original candidates, then corrected one lane assignment: fence **152** tests the already-booted Rails application lifecycle (`Rails.application.initialized?` and `eager_load!`), so it belongs in Rails / Active Support rather than Persistence/factory. The v2.66 mutually exclusive primary lanes therefore contain **32 Core/Ruby-only, 38 Rails/Active Support/I18n, 72 Persistence/factory, 10 Browser/system, 6 External tooling/Appraisal, and 3 Process/filesystem/CLI** fences (161 total). This is dependency routing, not runtime execution.

#### Findings and corrections

- **Fence 41 — request setup:** the project audit example used `project_member_path(project, target)` without defining `project`. It now creates a project owned by the actor. Replace this with the application's actual authorized membership setup and route helper; the factory association is a host-application assumption.
- **Fence 78 — outbox setup:** the transfer example referenced `source` and `destination` without definitions. It now supplies explicit account factories. The rollback example still requires the service's real persistence boundary and event-write behavior; its stub is illustrative and must match the implementation.
- **Fence 84 — after-commit publisher:** the example used `have_received(:publish)` without stubbing the method in that example. It now creates an explicit spy, verifies no publication inside the transaction, verifies one publication after the outer commit, and deletes its row in `ensure`. The `:real_commit` metadata is an application-owned strategy, not a built-in RSpec or Rails tag. RSpec clears mocks/stubs between examples, and `have_received` requires a stubbed method on an ordinary object.
- **Fence 105 — cache invalidation:** the `after_commit` example now uses the documented `:real_commit` strategy and explicitly deletes both the product and its cache key. The rollback assertion checks that a commit-driven invalidation does not occur for a rolled-back write. The cache store/key namespace must be isolated from other examples and parallel workers.
- **Fence 94 — decimal API response:** added explicit `require "bigdecimal"` and `require "json"`; the example uses both standard libraries and should not depend on incidental Rails autoloading.
- **Fences 107 and 136 — StringIO:** added explicit `require "stringio"` before constructing in-memory upload/log streams.
- **Fence 141 — migrations:** the code previously ran a migration using the current connection despite the surrounding guidance requiring a disposable target. It now uses `with_disposable_migration_database`; this is an app-owned helper, not a Rails API. The helper must switch Active Record to a temporary database/schema, restore the original connection in `ensure`, and remove the temporary resource even when migration execution fails. Never point this example at the shared test database.
- **Fence 152 — Rails boot lifecycle:** calling `Rails.application.initialize!` from an RSpec process that already loaded `rails_helper` attempts to initialize the app twice. It now asserts that the current application is initialized and that `eager_load!` succeeds. Test fresh boot and initializer ordering in a clean subprocess instead.

#### Reviewed examples retained without modification

- Fence **73** is an intentional test-smell example: its surrounding prose explicitly demonstrates why unrelated behaviors should be split into focused examples. It is not treated as a production recommendation.
- Fence **78** raises `ActiveRecord::RecordInvalid` without an argument. This is supported by the current Rails API because the exception initializer accepts an optional record; it is not a defect by itself.
- Fence **114** uses `attachable_sgid`, which is part of the Action Text attachable interface; it is not an invented helper.
- Most remaining fences are valid illustrative patterns but require actual model classes, associations, factories, schema, transaction strategy, database adapter, or application-specific setup. A syntax pass cannot validate those contracts.

#### Runtime boundary

The environment has Ruby **3.3.8** and the default `bigdecimal` / `stringio` standard-library gems, but it has no RSpec, Rails, Active Support, Active Record, or RSpec Rails installation. An adjacent scan also found and corrected the missing `require "stringio"` in process-lane fence 148; that lane is not yet fully audited. A fresh `gem install rspec -v 3.13.2 --no-document` attempt failed because DNS could not resolve `rubygems.org`. Accordingly, no persistence/factory fence is claimed as RSpec-executed, no Active Record behavior is runtime-certified, and the disposable migration helper remains a documented host prerequisite.

Source references reviewed:

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — default test transactions, test cleanup, and parallel test isolation.
- [Active Record Transaction API](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Transaction.html) — transaction lifecycle and after-commit callbacks.
- [Active Record RecordInvalid API](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/RecordInvalid.html) — optional record argument for the exception initializer.
- [Rails Application initialization guide](https://guides.rubyonrails.org/v8.1/initialization.html) — an application is initialized once; fresh boot checks belong in a separate process.
- [Rails Application API](https://api.rubyonrails.org/v8.1/classes/Rails/Application.html) — public `initialized?` state.
- [Action Text Attachable API](https://api.rubyonrails.org/v8.1/classes/ActionText/Attachable.html) — signed global ID behavior for attachable records.
- [RSpec Mocks 3.13 API](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks.html) — per-example setup/teardown of mock state; [have_received](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/ExampleMethods.html) requires the method to be stubbed on ordinary objects.

This supersedes the v2.65 persistence-lane count. The next remaining primary lane is Browser/system (10 fences), followed by external tooling/Appraisal (6) and process/filesystem/CLI (3).


### 68.17. Browser/system, external-tooling, and process/CLI dependency audit — 2.67.0

This audit reviews the v2.66 dependency-routing lanes for browser/system, external gems/tooling/Appraisal, and process/filesystem/CLI examples. It also corrects two matcher-composition false positives in the classifier. The review is source/API analysis plus syntax validation; it does not execute Capybara, Rails, WebMock, SimpleCov, PropCheck, GraphQL, Appraisal, or the current handbook's RSpec examples. A separate plain-Ruby Rake 13.2.1 probe is recorded distinctly and does not count as an RSpec runtime result.

#### Updated primary dependency lanes

The 161 Ruby fences now route to mutually exclusive primary lanes as follows:

| Primary lane | Fences |
|---|---:|
| RSpec Core / Ruby-only candidate | 34 |
| Rails / Active Support / I18n | 38 |
| Persistence / factory | 72 |
| Browser / system | 8 |
| External gems / tooling / Appraisal | 6 |
| Process / filesystem / CLI | 3 |
| **Total** | **161** |

Fences 8 and 9 use RSpec's `be_within` and `a_value_within` matchers. The v2.66 classifier matched the substring `within(` inside those matcher names and incorrectly routed both examples to Browser/system. Its regex now requires `within(` to be a standalone method token. Two regression cases were added; the classifier now passes 11/11 self-tests.

#### Browser/system findings

The eight genuine Browser/system examples are fences **58–64 and 158**. Fences 8 and 9 are no longer included in this lane.

- **Fence 58 — checkout journey:** retained as an application-owned system spec. Its `create` factories, `sign_in` helper, route helpers, labels, and persisted order association must exist in the consuming application. RSpec Rails system specs are the end-to-end/browser boundary; request specs remain preferable for HTTP-only contracts.
- **Fence 59 — driver selection:** the Capybara `:rack_test` default is appropriate only for non-JavaScript scenarios. The named `:selenium_chrome_headless` driver is pre-registered by Capybara when Selenium support is installed; CI still needs compatible browser/driver binaries. `js: true` must be mapped to the JavaScript driver by the suite configuration.
- **Fence 60 — asynchronous synchronization:** retained. Capybara finders and matchers wait for observable page conditions; fixed sleeps are not required for ordinary AJAX synchronization.
- **Fence 61 — accessible alert:** `have_role` is not part of Capybara's documented built-in RSpec matcher surface. Replaced it with `have_css('[role="alert"]', text: ...)`, a built-in CSS matcher. Projects that deliberately install an accessible-selector extension may use that extension's role/alert selectors instead.
- **Fence 62 — multi-user sessions:** promoted the earlier fragment into a complete RSpec system spec with `rails_helper`, explicit `buyer`, `admin`, and `order` setup, and one example switching between named sessions using `Capybara.using_session`. The `:admin` FactoryBot trait, `sign_in` helper, route helpers, and committed cross-session state are host-application contracts; the host must ensure approval persists before the buyer reloads the page.
- **Fence 63 — upload:** promoted the earlier fragment into a complete RSpec system spec with `rails_helper`, explicit user setup, authentication, navigation, and one upload example. The fixture path, `avatar` attachment, form label/button, and profile route are application-specific; the example checks that the fixture file exists, and test storage must be isolated and cleaned.
- **Fence 158 — accessible sign-in form:** added `require "rails_helper"` so the route, Capybara DSL, Rails integration, and system-spec metadata are loaded through the consumer's test bootstrap. Replaced the unsupported `have_label` matcher in the same example with the documented `have_field` matcher.
- **Fence 64 — screenshots:** added `require "fileutils"` and creation of the screenshot directory before saving. Keep the hook only when the suite does not already use Rails/RSpec Rails failure screenshot support, and do not publish screenshots containing secrets or personal data.
Capybara's RSpec matcher API lists `have_css`, `have_field`, `have_button`, and `have_current_path`; `have_field` accepts the label, name, or id of a form field. The examples continue to assert native landmarks, headings, and the submit button.

Capybara documents the built-in `have_css`, `have_field`, `have_button`, and `have_current_path` matchers, named sessions, file uploads, synchronization, and the `:selenium_chrome_headless` driver. RSpec Rails system specs wrap Rails system tests and run through Capybara; the consuming application's Rails/RSpec Rails compatibility remains authoritative.

#### External dependency and tool findings

The six examples in this lane are fences **21, 24, 25, 48, 67, and 97**.

- **Fence 21 — WebMock adapter test:** `require "webmock/rspec"` is explicit and the request/response stub is structurally consistent with WebMock's RSpec integration. The `TaxServiceClient` is a host-library dependency and must be a real client adapter under test, not a second test double.
- **Fence 24 — SimpleCov branch coverage:** `SimpleCov.start` with `enable_coverage :branch` is supported. Keep it in the early, centralized test bootstrap before application files load; coverage configuration is process/test-suite setup, not an ordinary example-level hook.
- **Fence 25 — PropCheck:** `PropCheck.forall` works inside RSpec examples, `PropCheck::Generators` exposes `printable_string`, and generated string properties shrink failures. The `Slugger` class is host code and the property should remain bounded by PropCheck's configured run count/seed policy.
- **Fence 48 — Appraisal:** replaced angle-bracket placeholder strings (not valid Gem version requirements) with syntactically valid example constraints `~> 7.2` and `~> 8.1`. These are illustrative version lines only; replace them with exact supported versions from the library's compatibility policy. Appraisal definitions belong in the root `Appraisals` file and generated appraisals require separate dependency installation/lockfiles.
- **Fence 67 — external HTTP contract:** added `require "webmock/rspec"` and `require "json"` for `stub_request`, `a_request`, and `to_json`. Keep external network access disabled except for explicitly permitted local test servers; verify the request count and response mapping against the actual client.
- **Fence 97 — GraphQL schema contract:** added `require "rails_helper"` and `require "graphql"` directly to the matching fence. `ApiSchema` is a host application's schema; this is a GraphQL-Ruby integration example, not an RSpec-only test. The `GraphQL::Schema::NonNull` contract is version-specific and must be checked against the Gemfile.lock.

#### Process/filesystem/CLI findings

The four examples in this lane are fences **45, 148, 150, and 154**.

- **Fence 45 — clean-process gem entry point:** added explicit `require "open3"` and `require "rbconfig"`. The child process must run with a test-owned installed gem artifact via an isolated `GEM_HOME`/`GEM_PATH`; otherwise the spec may load an unrelated globally installed copy or fail because the gem is not installed.
- **Fence 148 — OptionParser command:** retains explicit `require "stringio"` from v2.66. The injected streams and exporter spy keep the test at the command-object boundary. The command and exporter remain application-owned classes.
- **Fence 150 — Rake argument lifecycle:** added explicit `require "rake"`. A fresh `Rake::Application`, explicit `Rake::DSL`, argument invocation, and `ensure` restoration are appropriate for an isolated task-definition test. A separate plain-Ruby probe against installed Rake 13.2.1 executed the same DSL/invocation sequence and received `"2026-12"` as the task argument. This proves the Rake API sequence only, not the RSpec wrapper or a real Rails application's `.rake` loading; retain a host boot/task-registration smoke test.
- **Fence 154 — optional dependency absence:** moved into this lane because it launches a second Ruby process under a different Gemfile. It now calls `Bundler.with_unbundled_env` before `Open3.capture3` so the parent bundle's `BUNDLE_*` variables and `RUBYOPT` do not leak into the child. The test-owned `CORE_ONLY_GEMFILE` must include the library but exclude the optional adapter; replace `MyLibrary::OptionalAdapter` with the actual public constant.

#### Runtime and verification boundary

The local runtime has Ruby 3.3.8, Minitest 5.20.0, Rake 13.2.1, and Bundler 2.5.22 as a gem, but the `bundle` executable is absent. No RSpec, Rails/RSpec Rails, Capybara, Selenium WebDriver, WebMock, SimpleCov, PropCheck, Appraisal, or GraphQL-Ruby gems are installed. The RSpec 3.13.2 installation remains blocked because DNS cannot resolve `rubygems.org`. The current handbook's RSpec runtime count remains **0/161**. All browser/system and external-tool examples are source-reviewed and syntax-checked only; the Rake task body received a separate plain-Ruby/Rake API probe, which is not an RSpec execution result.

References reviewed:

- [Capybara README](https://github.com/teamcapybara/capybara/blob/master/README.md) — driver registration, named sessions, synchronization, upload interaction, screenshots, and driver-specific limitations.
- [RSpec Rails system example group](https://github.com/rspec/rspec-rails/blob/main/lib/rspec/rails/example/system_example_group.rb) and [Rails screenshot helper](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/system_testing/test_helpers/screenshot_helper.rb) — verify whether the installed integration already captures failure screenshots before adding custom hooks.
- [Rails Testing Guide — Active Storage test files](https://guides.rubyonrails.org/testing.html#testing-file-uploads) — test-owned Disk service roots and explicit cleanup; match the guide to the application's Rails release.
- [Capybara RSpec matchers API](https://rubydoc.info/github/teamcapybara/capybara/master/Capybara/RSpecMatchers) — public matcher inventory including `have_css`, `have_field`, `have_button`, and `have_current_path`.
- [RSpec Rails system specs](https://rspec.info/features/6-0/rspec-rails/system-specs/system-specs/) — Rails system-spec wrapper and `driven_by` configuration.
- [RSpec Rails supported versions](https://github.com/rspec/rspec-rails#supported-versions) — Rails/RSpec Rails compatibility policy.
- [WebMock README](https://github.com/bblimke/webmock) — RSpec integration, request stubs, and network controls.
- [SimpleCov configuration](https://github.com/simplecov-ruby/simplecov/blob/main/docs/Configuration.md) — branch coverage enablement and bootstrap configuration.
- [PropCheck README](https://github.com/Qqwy/ruby-prop_check) — RSpec `forall` usage and built-in generators.
- [Appraisal README](https://github.com/thoughtbot/appraisal) — `Appraisals` file syntax and dependency-set generation.
- [Rake::DSL API](https://ruby.github.io/rake/Rake/DSL.html) and [Rake::Application API](https://ruby.github.io/rake/Rake/Application.html) — task DSL and application lifecycle.


### 68.18. Supplementary behavior probes are not RSpec execution — 2.69.0

When the RSpec runtime cannot be installed, a plain-Ruby or alternate-framework probe MAY check the underlying domain operation, synchronization primitive, or cleanup body. Record it as a **supplementary behavior probe**, with the interpreter, alternate framework, test count, and assertions. It MUST NOT be counted as an RSpec example, an RSpec hook/metadata/matcher verification, or a pass in the RSpec handbook's execution total.

The v2.69.0 source audit ran a separate Minitest 5.20.0 probe under Ruby 3.3.8 for the behavior illustrated by fences 77, 83, and 156/157: Discount rounding/domain boundaries, deterministic queue/thread coordination (with an explicit `require "timeout"`), propagation of worker exceptions through `Thread#value`, and restoration of both unset and pre-existing environment values. Result: 7 Minitest runs, 14 assertions, 0 failures/errors/skips. This validates only the Ruby behavior in the probe; it does not load RSpec, run RSpec's `around` hook, or exercise RSpec matchers.

The RSpec 3.13.2 installation was retried for this release and again failed because DNS resolution for `rubygems.org` was unavailable. Accordingly, current-handbook RSpec runtime remains **0/161**. Keep that result separate from the supplementary probe.

### 68.19. Verify optional-dependency absence in a clean process — 2.70.0

An in-process `require` assertion cannot prove an optional adapter is absent if another spec, helper, or Rails initializer already loaded it. Run the core library load check in a child Ruby process with a test-owned bundle that excludes the optional integration. Check both successful core loading and the absence of the project's actual optional-adapter constant. Do not use the developer's global gem path as evidence of an optional dependency being absent.

The fence in §63.4 now uses `Open3.capture3` and `RbConfig.ruby` to launch this isolated check. It requires `CORE_ONLY_GEMFILE` to point at the project's minimal test bundle and uses `MyLibrary::OptionalAdapter` as a placeholder that must be replaced with the real public constant. This is a consumer contract template, not a self-contained runnable test until those project-specific values are supplied.

The [Bundler `bundle exec` documentation](https://bundler.io/man/bundle-exec.1.html) recommends `Bundler.with_unbundled_env` when launching a command for a different Gemfile, because subprocesses inherit the current bundle environment.


### 68.20. Current RSpec fence inventory and Core execution readiness — 2.72.0

This section is the current snapshot of the dependency-routing and execution-preparation work. Earlier sections 68.11–68.19 are retained as dated audit history; their lane tables and next-step counts are historical and are superseded by the latest classifier and this section.

#### Current mutually exclusive primary execution lanes

The v2.72.0 classifier assigns every current Ruby fence to exactly one primary lane. The rule order is browser/system, persistence/factory, external tooling/Appraisal, Rails/Active Support/I18n, process/filesystem/CLI, then RSpec Core/Ruby-only candidate. API-shaped markers are used to avoid false positives from literal input strings and matcher names.

| Primary execution lane | Fences | Runtime meaning |
|---|---:|---|
| RSpec Core / Ruby-only candidates | 33 | No higher-priority marker found. Still requires individual setup/dependency review. |
| Rails / Active Support / I18n | 38 | Requires Rails framework APIs, Active Support, I18n, Rails helpers, or corresponding host setup. |
| Persistence / factory | 72 | Requires Active Record, database lifecycle, persistence, or factory behavior. |
| Browser / system | 8 | Requires Capybara/browser driver and Rails/system-test setup. |
| External tooling / Appraisal | 6 | Requires WebMock, VCR, PropCheck, SimpleCov, Appraisal, GraphQL-Ruby, or related integrations. |
| Process / filesystem / CLI | 4 | Requires process execution, Rake, temporary files, StringIO, or isolated package/process setup. |
| **Total** | **161** | Every current Ruby fence is assigned once. |

The classifier passes **12/12 self-tests**. It is an auditable routing aid, not a dependency resolver and not evidence that a snippet has run.

#### Core-lane composition

The 33 Core candidates are divided into:

| Candidate type | Count | Fence ordinals |
|---|---:|---|
| RSpec spec blocks | 17 | 1, 2, 11, 44, 46, 49, 72, 74, 77, 83, 89, 138, 139, 140, 157, 159, 160 |
| RSpec configuration / DSL fragments | 8 | 3, 4, 13, 15, 16, 17, 87, 155 |
| RSpec expectation fragments | 5 | 7, 8, 9, 12, 76 |
| Ruby helper / class / matcher fragments | 3 | 10, 80, 156 |
| **Total** | **33** | |

The prepared first batch uses four source fences: **77, 83, 156, and 157**. Fence 156 supplies the exact `Discount` class loaded by fence 157. The three RSpec spec blocks contain **5 examples total**: one in fence 77, one in fence 83, and three in fence 157.

After excluding those four source fences, **29 Core candidates remain**: 14 spec blocks, 8 configuration/DSL fragments, 5 expectation fragments, and 2 helper/class/matcher fragments (fences 10 and 80). The count is 29—not 30—because the prepared batch includes the helper source fence 156 as well as the three spec fences.

#### Remaining 14 Core spec blocks: host contracts required

| Fence | Subject / contract | Required consumer-owned dependency |
|---:|---|---|
| 1 | `PriceCalculator#total` | `PriceCalculator` constructor and tax/rounding contract. |
| 2 | `Account#withdraw` | `Account` state model and `Account::InsufficientFunds` exception contract. |
| 11 | `ReceiptSender` | `ReceiptSender` and the real `ReceiptMailer` interface used by the verifying double. |
| 44 | `MyGem::Parser` | Installed local gem/package, parser behavior, and `MyGem::ParseError`. |
| 46 | `MyGem::MemoryAdapter` | Consumer adapter implementing the shared `write`, `read`, and optional `close` contract. |
| 49 | `JsonDocumentAdapter` | JSON document adapter and `DocumentAdapter::ParseError`; shared example setup. |
| 72 | `ErrorSubscriber` | Subscriber implementation and `ErrorBackend#report` keyword contract. |
| 74 | `Price` | Domain value object and its half-up decimal rounding contract. |
| 89 | `Api::Authentication` | Authentication result contract, malformed-token policy, and application JWT parser/error mapping. |
| 138 | `Payments::GatewayConfiguration` | Configuration object and `Payments::ConfigurationError` validation contract. |
| 139 | `Payments::CredentialResolver` | Credential precedence policy and environment-variable contract. |
| 140 | `Payments::GatewayClient` | Gateway client, `Payments::GatewayUnavailable`, and a test-owned `failing_transport` implementing the actual injected transport interface. |
| 159 | `CheckoutFlow` | Flow implementation, `User` interface, and `FeatureFlagReader#enabled?` keyword contract. |
| 160 | `FastSlugNormalizer` | Normalizer implementation and documented whitespace/normalization/idempotence contract. |

These examples are not standalone merely because their syntax is valid. Do not invent these domain classes or interfaces to make the examples green. Execute each against the corresponding real library/application contract, or label it illustrative until a consumer fixture exists.

#### Prepared RSpec Core batch and result contract

The isolated Core bundle is defined in `source-audit/rspec-core-candidates-v2.71.0/Gemfile` and `Gemfile.lock`. It pins `rspec` 3.13.2, `rspec-core` 3.13.7, `rspec-expectations` 3.13.6, `rspec-mocks` 3.13.9, `rspec-support` 3.13.8, and `diff-lcs` 1.6.2. The set matches the RSpec component versions resolved by the companion `agentic-rails-pack` lockfile. The first batch does not require Rails or a consuming Rails Gemfile.

The runner loads the original helper from fence 156, then runs fences 77, 83, and 157. It verifies exact dependency versions before execution, writes RSpec JSON output, and requires exactly **5 examples, 0 failures, 0 pending, and 0 errors outside examples**. A process exit code alone is not treated as the result contract. The JSON verifier was tested with synthetic fixtures: it accepts the expected summary and rejects a summary with one pending example.

#### Current environment and blocked runtime gate

The local environment has Ruby **3.3.8** and the Bundler **2.5.22 library**, but no `bundle` executable and no installed or cached RSpec packages. The isolated Gemfile/lockfile metadata verifier passes. The runner reaches `bundle check` and reports all six pinned packages missing, then exits before invoking RSpec. Direct gem installation cannot resolve `rubygems.org`; `bundle install` cannot resolve `index.rubygems.org`. Alternate direct checks against GitHub/codeload package endpoints also fail DNS resolution. No matching RSpec gem archives or installed `rspec/core.rb` were found in the searched local gem/cache/system paths, and the local apt package index exposes no RSpec packages.

Therefore, current handbook RSpec runtime remains **0/161**. The prepared five-example batch is ready but not executed. Syntax, Bundler metadata parsing, synthetic JSON verifier tests, plain-Ruby probes, Minitest probes, and companion-pack CI are separate evidence categories; none is represented as execution of the current handbook by RSpec.

The current run inventory and dependency matrix are reproducible in `source-audit/rspec-core-readiness-audit-v2.72.0.md`, `source-audit/rspec-core-readiness-v2.72.0.json`, and `source-audit/audit-rspec-core-readiness-v2.72.0.py`.

### 68.21. RSpec Core configuration, expectation-fragment, and polling-helper audit — 2.73.0

A focused source review covered the eight remaining Core configuration/DSL fences (3, 4, 13, 15, 16, 17, 87, 155), five expectation fragments (7, 8, 9, 12, 76), and two helper/matcher fragments (10, 80). All 15 source fences parse under Ruby 3.3.8. The RSpec APIs were checked against the RSpec 3.13 public Core, Expectations, Mocks, and hook documentation; this review is not an RSpec runtime claim.

Configuration and lifecycle notes:

- Fence 3 uses a metadata-filtered `around(:example)` hook. If the resource's `close` can raise while the example has already failed, preserve both errors rather than silently replacing the primary failure; the same issue is covered in §42.9.
- Fence 4 demonstrates inherited group metadata and a metadata-filtered `before` hook. Its hook body is intentionally a placeholder; a real resource setup must define ownership and corresponding cleanup.
- Fence 13 enables partial-double verification and doubled-constant-name verification. The latter should be enabled in a full application suite after production constants are loaded; enabling it in a deliberately isolated spec can reject an otherwise legitimate constant-name double.
- Fence 15 defines an `:external_service` group tag. Select it with `--tag external_service`; it is distinct from the temporary `:focus` filtering configured in fence 17.
- Fence 16 configures the state file needed by `--only-failures` and `--next-failure`. Keep the file generated and ignored (for example under `tmp/`); do not commit local run state.
- Fence 17 uses the public `expect` syntax for both Expectations and Mocks, enables partial-double verification, and configures conditional focus filtering. The CI/review policy must still reject committed focus markers.
- Fence 87's nested `ensure` guarantees that `remove` is attempted when `close` raises. Nested `ensure` alone does not aggregate a setup/example exception with a teardown exception; preserve both when the host cleanup contract can fail.
- Fence 155 enables randomized example ordering. Capture and replay the reported seed when diagnosing order-dependent failures; random ordering does not establish process/parallel isolation.

Expectation and matcher notes:

- Fence 7 uses `raise_error(ParseError, /unsupported format/)` to constrain both exception class and message pattern; `ParseError` and `parser` are consumer-owned values.
- Fence 8 uses the public `be_within(delta).of(expected)` numeric tolerance matcher and an inclusive `be_between` boundary. Choose the tolerance from the domain contract.
- Fence 9 composes `a_value_within` inside `include` for a hash value. RSpec 3.13 explicitly supports composed matchers as hash-value expectations; `a_value_within` is the noun-form alias for `be_within`.
- Fence 12 declares the fallback stub before the argument-specific `fetch("item-42")` stub, so the later, more specific stub is found first. The iterator yields twice, and the publisher expectation requires one call.
- Fence 76 is an expectation fragment rather than a complete example; `calculator`, `items`, and `expected_total` must be defined by its containing example.
- Fence 10's custom matcher uses the supported `RSpec::Matchers.define`, `match`, and `failure_message` DSL. Fence 80 is a plain-Ruby polling helper and does not require RSpec to exercise its polling semantics.

Fence 80 was tightened after a behavior-focused RED/GREEN probe exposed that its original `Thread.pass` loop could spin continuously, accepted invalid timeout values, and did not provide a typed timeout. The updated helper validates a finite non-negative timeout and finite positive interval, uses a monotonic deadline, sleeps only for the smaller of the poll interval and remaining time, and raises `Timeout::Error` when the condition is not reached. The regression suite used Minitest 5.20.0 solely to test this plain-Ruby helper: the old implementation failed (4 runs, 2 assertions, 2 failures, 2 errors); the updated helper passed (4 runs, 12 assertions, 0 failures, 0 errors, 0 skips). This is isolated Ruby behavior evidence—not execution of an RSpec example or proof of RSpec hook/matcher behavior.

This completes the source/API review of all **15 non-spec fragments** remaining after the prepared batch: eight configuration/DSL, five expectation, and two helper/matcher fences. Of the 29 Core source fences left after the prepared four-fence batch, only the **14 application-owned spec blocks** listed in §68.20 remain to be supplied with real consumer implementations and executed. The prepared three-spec/five-example batch also remains unexecuted until the pinned RSpec bundle is installable.


## 69. Test architecture and reusable testing-pattern design

A maintainable test suite needs deliberate boundaries and a small amount of reusable structure. Reuse should make contracts clearer, not hide setup or turn tests into a second application framework.

### 69.1. Choose the test boundary from the risk

Use a plain unit spec for deterministic object behavior; a collaboration spec when interaction semantics matter; a request/job/mailer spec for Rails boundary behavior; and a system test when browser-visible behavior is material. Add a slower integration test only when the boundary cannot be established by a narrower test. Do not equate test quality with the number of integration tests.

### 69.2. Use shared examples for genuinely shared contracts

Shared examples are appropriate when independent implementations must satisfy the same externally observable behavior. Keep the contract small, parameterize only meaningful differences, and make each including group's setup obvious.

```ruby
RSpec.shared_examples "a slug normalizer" do
  it "trims surrounding whitespace" do
    expect(normalizer.call("  Rails Testing  ")).to eq("rails-testing")
  end

  it "is stable when normalized twice" do
    value = normalizer.call("Rails Testing")
    expect(normalizer.call(value)).to eq(value)
  end
end

RSpec.describe FastSlugNormalizer do
  let(:normalizer) { described_class.new }

  it_behaves_like "a slug normalizer"
end
```

Load shared examples before the specs that include them. Avoid shared groups whose hidden `let` values, hooks, or metadata requirements are not documented.

`FastSlugNormalizer` is a consumer-owned implementation in this example. Load it through the gem's documented entry point or the application's normal `spec_helper`/`rails_helper` boot path; the shared example defines the behavioral contract, not the normalizer implementation.

### 69.3. Keep support code narrow and explicit

Put reusable support in a small number of cohesive files. A helper should remove repeated mechanics while leaving the behavior under test visible. Prefer a domain-specific helper such as `sign_in_as(user)` over a generic helper with many optional flags. Avoid adding custom DSLs for one or two call sites.

### 69.4. Design test doubles around ports and observable contracts

Use a real collaborator when it is deterministic and inexpensive. Use a verifying double for a narrow external boundary, or a small fake when stateful behavior matters. Test the fake against the same shared contract where possible. Do not mock Rails internals, Active Record implementation details, or every method called by the subject.

### 69.5. Avoid DRY abstractions that obscure failure location

A small amount of repeated setup is often clearer than a shared context with many parameters. Keep shared examples focused on one contract. Do not create global `before` hooks that silently alter database records, time, feature flags, or credentials for unrelated examples. Prefer local context setup for behavior that differs.

### 69.6. Make lifecycle and cleanup part of the helper contract

If a helper opens files, starts threads, changes environment variables, stubs global methods, or allocates external resources, define how it restores them even when an example fails. Do not hide nonlocal state changes in `let` evaluation or load-time code. Keep each example independently runnable.

### 69.7. Reuse consumer contracts across implementations

For interchangeable adapters, define a shared behavioral contract for operations such as serialization, error mapping, retry classification, or pagination. Keep adapter-specific tests for capabilities that genuinely differ. A shared contract must not force an adapter to mimic an unsupported feature.

### 69.8. Keep the suite's architecture observable

A reviewer should be able to identify the subject, test boundary, collaborators, and assertion from a spec without tracing several layers of helper indirection. Use metadata for classification and filtering, not as a hidden dependency injection system. Measure suite performance before introducing broad shared state or complicated factories.

### 69.9. Test architecture review checklist

- [ ] The test boundary matches the behavior and failure risk.
- [ ] Shared examples express a real common contract, not incidental implementation similarity.
- [ ] Support helpers have narrow names, inputs, and cleanup responsibilities.
- [ ] Doubles are verifying or contract-tested where appropriate.
- [ ] Helpers do not hide global state changes or order dependencies.
- [ ] Adapter-specific differences remain explicit.
- [ ] A failed example points to the responsible behavior without debugging a large DSL.


## 70. Advanced test-data reliability, reproducibility, and reference-dataset lifecycle

Test data is part of the test's input contract. Reliable suites make data ownership, persistence, identity, time assumptions, and cleanup explicit. This section extends the earlier fixture/factory and test-data engineering guidance with reproducible dataset and reference-data lifecycle checks.

### 70.1. Prefer the smallest dataset that proves the rule

Create only the records needed to exercise the behavior. Avoid factories that automatically build large association graphs or callbacks with network, filesystem, or queue side effects. Use traits for meaningful domain states, not as a collection of arbitrary attribute toggles.

### 70.2. Separate reference data from scenario data

Reference data such as plan types, permission names, country codes, or workflow states should have a documented lifecycle. Decide whether each item is a schema-level constant, a versioned fixture, or data seeded by an idempotent task. Test the lifecycle independently from ordinary user-created scenario records.

### 70.3. Make factory output deterministic and intentional

Use explicit values for attributes relevant to the assertion. Sequences should satisfy uniqueness constraints but should not become the source of business meaning. Do not let test outcomes depend on factory creation order or on a sequence counter that persists across examples.

```ruby
RSpec.describe Subscription do
  it "keeps the requested plan when created" do
    account = create(:account)
    plan = create(:plan, code: "team-monthly")

    subscription = create(:subscription, account: account, plan: plan)

    expect(subscription.reload.plan).to eq(plan)
  end
end
```

This example assumes the host suite has configured FactoryBot and the named factories. Keep that assumption visible; the handbook does not prescribe a project's factory definitions.

### 70.4. Distinguish built, stubbed, and persisted records

Use `build` for validation and object behavior that does not require persistence; `build_stubbed` only when its stubbed persistence semantics are suitable; and `create` when database behavior is part of the contract. Avoid calling `reload`, relying on callbacks, or testing database constraints against an unsaved record.

### 70.5. Make timestamps, locales, and identity explicit

Use fixed instants and explicit time zones for temporal datasets. Make locale and currency assumptions explicit when they affect formatting or selection. Avoid tests that assume auto-increment IDs, implicit ordering, or the current date. Assert stable natural keys where those are the actual contract.

### 70.6. Isolate tenants, shards, and parallel workers

Every tenant-owned record should be associated with the tenant under test. Verify both positive and cross-tenant negative behavior. Parallel workers need independent database, file, cache, and object-storage namespaces. Do not rely on a global sequence or shared mutable reference record to isolate workers.

### 70.7. Use production-shaped data without production identity

When edge cases require realistic volume or shape, use synthetic or properly anonymized datasets. Remove direct identifiers and review quasi-identifiers, free-text fields, timestamps, tokens, and embedded metadata. Restrict the dataset to the minimum columns and rows needed. Never copy production secrets or customer data into a test fixture.

### 70.8. Make cleanup and failure recovery deterministic

A test must own the records and external resources it creates. Use transactional cleanup where it matches the behavior under test; use explicit cleanup for tests involving commits, separate connections, or external services. Cleanup should be safe to run after partial setup and should not erase shared reference data.

### 70.9. Reproduce data-dependent failures from evidence

When a test fails only for a certain dataset, record the seed, factory traits, fixture keys, locale, time zone, tenant, shard, and relevant adapter. Reduce the failing dataset to the smallest counterexample without removing the condition that caused the failure. A random seed alone is insufficient if external records or reference-data versions changed.

### 70.10. Test-data reliability review checklist

- [ ] Each example creates the smallest useful data graph.
- [ ] Factory callbacks and traits have no hidden external side effects.
- [ ] Reference data has a clear owner, version, and idempotent lifecycle.
- [ ] Persistence strategy matches the asserted behavior.
- [ ] Timestamps, locale, time zone, ordering, and identity are explicit.
- [ ] Tenant/shard/worker datasets are isolated.
- [ ] Production-shaped data is synthetic or safely anonymized.
- [ ] Cleanup survives partial setup and does not delete shared data.
- [ ] Failure evidence records the dataset inputs needed for reproduction.


## 71. Final testing coverage assessment, release gates, and maintenance governance

This section closes the current consolidation cycle. It is a review framework for deciding whether a change has adequate tests; it is not a promise that every application needs every test category or that a numeric coverage percentage proves correctness.

### 71.1. Start from behavior and risk, not a test-count target

Inventory externally observable behavior, state transitions, trust boundaries, failure modes, and operational consequences. Prioritize money movement, authorization, tenant isolation, data loss, irreversible side effects, privacy, and recovery paths. Record explicitly accepted risks and untested boundaries.

### 71.2. Map each critical behavior to a test layer

Use the narrowest reliable test for the behavior and add higher-level tests for integration risks:

| Behavior | Primary test boundary | Additional evidence when needed |
|---|---|---|
| Pure transformation or policy | Plain RSpec example | Property/mutation tests for complex invariants |
| Database constraint/transaction | Model or database integration spec | Adapter-specific test on the production database engine |
| HTTP authorization and serialization | Request spec | System spec for browser-visible consequences |
| Job retry/idempotency | Job spec | Queue-adapter integration and duplicate-delivery test |
| External provider contract | Client/adapter spec with controlled transport | Contract test or sandbox integration |
| Critical user workflow | Request/system spec | Accessibility and failure-recovery coverage |

Do not add a system spec merely to duplicate a fully covered unit contract. Do add an integration test when wiring, serialization, adapter semantics, or transaction boundaries create a distinct failure mode.

### 71.3. Review positive, negative, and boundary paths

For each critical operation, inspect success, invalid input, unauthorized actor, wrong tenant, missing resource, duplicate request, timeout, partial failure, retry, and recovery. Include boundary values such as empty/null input, lower/upper limits, time transitions, and concurrent attempts where relevant. Avoid a checklist that mechanically tests impossible combinations.

### 71.4. Treat asynchronous and distributed work as separate contracts

Verify enqueueing separately from execution, delivery separately from provider acceptance, and database commit separately from external side effects. Cover duplicate delivery, ordering assumptions, retry exhaustion, idempotency, eventual consistency, and ambiguous outcomes where they matter. Do not replace synchronization with sleeps.

### 71.5. Verify security and privacy across output channels

Review response bodies, logs, traces, audit events, exception messages, exports, attachments, caches, and background-job arguments for sensitive values. Test authorization at every externally reachable entry point, not only at the controller or UI layer. Verify tenant isolation on cache and job boundaries as well as database queries.

### 71.6. Use coverage and mutation results as diagnostic signals

Line/branch coverage identifies execution gaps; mutation testing probes whether selected behavior changes are detected. Neither provides a complete measure of correctness. Investigate surviving meaningful mutations and untested high-risk branches. Do not inflate test counts or exclude difficult code merely to improve a metric.

### 71.7. Keep CI evidence reproducible and release-relevant

A trustworthy release gate records Ruby/Rails/dependency matrix, database and adapter versions, test seed, shard/worker, retry history, failure artifacts, and test selection. A flaky test that passes on retry remains a reliability defect until diagnosed or explicitly quarantined with an owner and expiry. Do not silently convert failures into green builds.

### 71.8. Maintain an explicit unresolved-gap register

Classify gaps as: **not applicable**, **covered elsewhere**, **deferred with owner/date**, **blocked by unavailable infrastructure**, or **known risk accepted by the team**. Link each gap to the relevant feature or test inventory. Avoid vague statements such as “covered by integration tests” without naming the suite and evidence.

### 71.9. RSpec release-readiness checklist

- [ ] Critical behavior inventory and risk ranking are current.
- [ ] Every high-risk behavior maps to an identifiable spec and test boundary.
- [ ] Positive, negative, boundary, authorization, and recovery paths are covered where applicable.
- [ ] Adapter-sensitive behavior is verified against the required adapter.
- [ ] Async workflows include enqueue/execute and duplicate/retry semantics.
- [ ] Security and privacy checks include logs, caches, jobs, and exports.
- [ ] Coverage and mutation results have been reviewed as signals, not targets.
- [ ] CI failures are reproducible and retry history remains visible.
- [ ] Every deferred gap has a classification, owner, and review date.


## 72. Sources and provenance

### RSpec 3.13 fragment-review references — 2.73.0

- [RSpec Core 3.13 filtering hooks](https://rspec.info/features/3-13/rspec-core/hooks/filtering/) — metadata-scoped `before`, `after`, and `around` hooks.
- [RSpec Mocks 3.13 message expectations](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/MessageExpectation.html) — `with`, `and_yield`, repeated yields, and `.once` constraints.
- [RSpec Expectations 3.13 composing matchers](https://rspec.info/features/3-13/rspec-expectations/composing-matchers/) — matcher composition inside `include` hash values and the `a_value_within` alias.
- [RSpec Expectations 3.13 custom matchers](https://rspec.info/features/3-13/rspec-expectations/custom-matchers/define-matcher/) — `RSpec::Matchers.define`, `match`, and custom failure-message callbacks.

### Framework/API version verification references

- [RSpec Core 3.13 filtering documentation](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Configuration) — metadata filters, conditional focus filtering, and configuration behavior.
- [RSpec Core 3.13 metadata API](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Metadata.html) — group/example metadata and metadata-driven selection.
- [RSpec Core 3.13 hook filtering](https://rspec.info/features/3-13/rspec-core/hooks/filtering/) — metadata-scoped `before`, `after`, and `around` hooks.
- [RSpec Mocks 3.13 configuration API](https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/Configuration.html) — verifying partial doubles and doubled-constant-name checks.
- [RSpec Core 3.13 `--only-failures` and `--next-failure`](https://rspec.info/features/3-13/rspec-core/command-line/only-failures/) — persisted example status and failure rerun semantics.
- [RSpec Mocks 3.13: verifying doubles](https://rspec.info/features/3-13/rspec-mocks/verifying-doubles/) — method/argument verification and the requirement that the underlying constant be available.
- [RSpec Mocks 3.13: calling the original implementation](https://rspec.info/features/3-13/rspec-mocks/configuring-responses/calling-the-original-implementation/) — partial-double response semantics.
- [RSpec Expectations 3.13: built-in matchers](https://rspec.info/features/3-13/rspec-expectations/built-in-matchers/) and [composing matchers](https://rspec.info/features/3-13/rspec-expectations/composing-matchers/) — tolerance-aware and composable expectations.
- [RSpec Mocks 3.13: matching arguments](https://rspec.info/features/3-13/rspec-mocks/setting-constraints/matching-arguments/) — positional/keyword argument matching and precedence when combining a default stub with argument-specific responses; define the fallback first, then the constrained response.
- [RSpec Mocks 3.13: spies](https://rspec.info/features/3-13/rspec-mocks/basics/spies/) — `have_received` behavior, method-stub prerequisites, and the same argument constraints as message expectations.
- [RSpec Core 3.13: around hooks](https://rspec.info/features/3-13/rspec-core/hooks/around-hooks/) — setup/teardown wrapping, `example.run`, and exception-path behavior.
- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — current Rails test lifecycle, fixtures, integration/system testing, jobs, mailers, and test configuration; use the guide matching the application Rails version rather than assuming 8.1 APIs apply everywhere.
- [Rails 8.1 API documentation](https://api.rubyonrails.org/v8.1/) — authoritative public API reference for the matching Rails release; confirm exact method availability and behavior against the target application.
- [RSpec Core 3.13 documentation](https://rspec.info/documentation/3.13/) — the pack lockfile resolves `rspec-core` 3.13.7; the `rspec` meta-gem itself is 3.13.2, and Expectations, Mocks, and Support have their own patch versions.
- [RSpec Rails supported-version matrix and README](https://github.com/rspec/rspec-rails) — verify the `rspec-rails` major against the Rails release; the RSpec Core version alone does not establish Rails adapter compatibility.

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
- [RSpec Rails Request Specs](https://rspec.info/features/6-0/rspec-rails/request-specs/request-spec/) — request-spec approach for asserting locale behavior through the Rails HTTP stack; check docs compatible with the installed RSpec Rails release.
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
- [RSpec Rails — System Specs](https://rspec.info/features/7-1/rspec-rails/system-specs/system-spec/) — RSpec system-spec conventions; verify compatibility with the installed RSpec Rails version.
- [Capybara README](https://github.com/teamcapybara/capybara) — drivers, sessions, selectors, synchronization, uploads, and troubleshooting.



### Source books used for this consolidated guide

- *Ruby - Code Reasoning & Benchmark* — *Job Description of Ruby - Code Reasoning & Benchmark for Turing - USA* (2-page role description). Directly reviewed both pages. It calls for robust, comprehensive test suites with edge-case coverage, clear and unambiguous technical problem statements, test automation/benchmarking experience, correctness and performance evaluation, and structured task metadata. It supplies no test cases, benchmark harness, measurement protocol, RSpec/Minitest API, or concrete framework practice. These broad competency statements are already reflected in the handbooks' edge-case/regression guidance and in the separate benchmark-discipline sections; no duplicate rule or example was added.

- Refactoring.Guru, *Design Patterns in Ruby* catalogue (the supplied three-page PDF). Reviewed the catalogue entries for creational, structural, and behavioral patterns. The extracted source contains pattern descriptions and links to pattern articles/code examples, but no RSpec or Minitest APIs, test examples, or testing-specific practices. No testing rule was added from this source; it is retained here as an audited non-contributing source boundary.

- Myron Marston and Ian Dees, *Effective Testing with RSpec 3* (2017), Chapters 1–15. Directly reviewed RSpec setup and execution, test-design trade-offs, example groups/hooks, metadata and configuration, expectations/matchers, and test-double semantics and APIs. The book targets the RSpec 3.6/3.7 era; examples are treated as historical source evidence and the added API guidance was checked against RSpec Core/Expectations/Mocks 3.13 documentation. Its Rails appendix was not used to expand Rails guidance in this pass.
- David Chelimsky, Dave Astels, Bryan Helmkamp, Dan North et al., *The RSpec Book: Behaviour Driven Development with RSpec, Cucumber, and Friends* (2009, B4.0 beta printing). Directly reviewed Chapter 10, “Code Examples” (pp. 107–125); Chapter 11, “Expectations” (pp. 126–150); Chapter 12, “Mocking in RSpec” (p. 151); Chapter 13, “RSpec and Test::Unit” (pp. 152–162); Chapter 14, “Tools and Integration” (pp. 163–176); Chapter 15, “Extending RSpec” (pp. 177–194); and the historical Rails controller material in Chapter 23 (pp. 269–295). The source supports readable example descriptions, pending examples, hook isolation, shared examples, cautious nesting, helper modules, matcher diagnostics, and RSpec extension points. The book's Chapter 12 is only a “Coming soon” placeholder, so it is not treated as a complete RSpec Mocks reference. Its APIs are RSpec 1-era (`Spec::Runner`, `should`, `should_receive`, `stub!`, `mock_model`, and the old `spec` runner) and must not be copied into RSpec 3 code. Its Rails controller/view examples are historical and do not override the request/system-spec guidance above. The new additions from this audit are the explicit `config.include` versus `config.extend` distinction, nested-group setup visibility, and built-in-first formatter guidance; other principles were already covered.
- Adam Notodikromo, *Learn Rails 6: Accelerated Web Development with Ruby on Rails* (2021), relevant testing material in Chapters 4, 6–8, and 10. Used for RSpec Rails setup, model/request/view/system specs, FactoryBot, Capybara, Active Job helpers, VCR, and the Rails test command. RSpec examples are historical Rails 6/RSpec 3.9-era material; APIs and dependency versions are not treated as current defaults.
- Carleton DiLeo, *Clean Ruby: A Guide to Crafting Better Code for Rubyists* (2019), Chapter 7 (printed pp. 101–108). Used for Red–Green–Refactor, readable RSpec descriptions/contexts, explicit expectations, and refactoring tests; its homemade assertion runner is not treated as a framework recommendation.
- Sandi Metz, *Practical Object-Oriented Design: An Agile Primer Using Ruby*, Second Edition (2019), Chapter 9, “Designing Cost-Effective Tests” (printed pp. 193–244; PDF pp. 216–267). Directly reviewed the chapter’s testing principles, incoming/outgoing message ownership, private-method guidance, dependency injection, role contracts, validating doubles, and inherited-interface tests. Its examples use Minitest-style syntax; this RSpec handbook translates the framework-neutral test-design principles into RSpec shared examples and verifying-double guidance rather than copying the source syntax.
- Akshat Paul, Peter Philips, Dániel Szabó, and Cheyne Wallace, *The Ruby Workshop* (2019), testing-oriented exercises in Chapters 6–7. The reviewed examples use Minitest; no distinct RSpec technique was identified, so this source is mapped to the Minitest handbook rather than copied into this guide.
- Noel Rappin and Dave Thomas, *Programming Ruby 3.3* (2024), Chapter 13, “Testing Ruby Code” (PDF pp. 95–102). Directly reviewed the unit-test rationale and RSpec comparison. The book’s emphasis on isolating units, finding defects while code is fresh, and choosing the framework already established by a project is represented in the core principles and framework-selection guidance; no additional RSpec rules were needed.


### Action Mailer and outbound email references

- [Action Mailer Basics — Rails Guide](https://guides.rubyonrails.org/action_mailer_basics.html) — mailer actions, templates, multipart messages, attachments, callbacks, previews, interceptors, observers, and configuration. Match the Rails guide to the application's Rails version.
- [Rails Testing Guide — Action Mailer](https://guides.rubyonrails.org/testing.html#testing-action-mailer) — test delivery adapter, `ActionMailer::Base.deliveries`, and enqueued-email testing.
- [ActionMailer::TestHelper API](https://api.rubyonrails.org/classes/ActionMailer/TestHelper.html) — `assert_emails`, `assert_enqueued_email_with`, `assert_enqueued_emails`, and `deliver_enqueued_emails`; verify signatures against the locked Rails release.
- [ActionMailer::Base API](https://api.rubyonrails.org/classes/ActionMailer/Base.html) — mailer actions, callbacks, message creation, and delivery configuration.
- [ActionMailer::MessageDelivery API](https://api.rubyonrails.org/classes/ActionMailer/MessageDelivery.html) — `deliver_now`, `deliver_later`, and bang delivery semantics.
- [RSpec Rails Mailer Specs](https://relishapp.com/rspec/rspec-rails/docs/mailer-specs) — mailer spec behavior and message assertions.
- [RSpec Rails `have_enqueued_mail` matcher](https://relishapp.com/rspec/rspec-rails/docs/matchers/have-enqueued-mail-matcher) — assert asynchronous mail enqueueing; verify support in the locked RSpec Rails version.
- [Rails Configuration Guide — Action Mailer](https://guides.rubyonrails.org/configuring.html) — delivery method, delivery errors, interceptors, observers, and preview configuration.

### Official framework and tool references

- [RSpec Core 3.13 documentation](https://rspec.info/documentation/3.13/rspec-core/) — runner, ordering, seeds, and diagnostic commands.
- [RSpec Core configuration API](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Configuration) — random seed, bisect-related configuration, and the `include`/`extend` helper-module distinction.
- [RSpec Core 3.13 formatter API](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Formatters.html) — built-in formatters, public notifications, and custom formatter registration.
- [RSpec Rails: supported versions](https://github.com/rspec/rspec-rails#supported-versions) — check the compatibility matrix before adopting RSpec Rails APIs.
- [RSpec Rails: request specs](https://rspec.info/features/7-1/rspec-rails/request-specs/request-spec/) — request specs exercise Rails integration behavior.
- [RSpec Rails: Active Job matchers](https://rspec.info/features/6-0/rspec-rails/matchers/have-enqueued-job-matcher/) — `have_enqueued_job` usage; confirm version compatibility.
- [RSpec Rails matcher implementation](https://github.com/rspec/rspec-rails/blob/main/lib/rspec/rails/matchers/active_job.rb) — current matcher behavior and supported chaining.
- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Active Job tests, transactions, parallel tests, and time-dependent tests.
- [ActiveJob::TestHelper API](https://api.rubyonrails.org/classes/ActiveJob/TestHelper.html) — enqueue/performance helpers.
- [Active Job `retry_on` API](https://api.rubyonrails.org/classes/ActiveJob/Exceptions/ClassMethods.html) — retry policy options; verify against the app's Rails version.
- [WebMock README](https://github.com/bblimke/webmock) — HTTP request stubbing and network access controls.
- [Mutant](https://github.com/mbj/mutant) — Ruby mutation testing, RSpec integration, reports, and incremental execution; follow the docs for the locked Mutant version.
- [PropCheck](https://github.com/Qqwy/ruby-prop_check) — property-based testing, generators, shrinking, and test-framework integration.
- [SimpleCov](https://github.com/simplecov-ruby/simplecov) and [coverage configuration](https://github.com/simplecov-ruby/simplecov/blob/main/docs/Configuration.md) — line/branch/method coverage configuration and reporting.

- [Rails Security Guide](https://guides.rubyonrails.org/security.html) — CSRF, session security, uploads, logging, SQL injection, security headers, and credentials.
- [Action Controller Parameters API](https://api.rubyonrails.org/classes/ActionController/Parameters.html) — permitted parameter behavior; confirm `expect` availability in the target Rails version.
- [OWASP Authorization Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) — deny-by-default and permission validation on every request.
- [OWASP Multi-Tenant Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Multi_Tenant_Security_Cheat_Sheet.html) — tenant isolation, cross-tenant access, and IDOR risks.
- [OWASP File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) — extension, MIME/content, signature, filename, size, and authorization checks.
- [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html) — sensitive values that should not be logged directly.

- [Rails Testing Guide](https://guides.rubyonrails.org/testing.html) — Rails test boundaries, Action Cable testing, fixtures, transactions, and system-test execution.
- [Action Cable TestHelper API](https://api.rubyonrails.org/classes/ActionCable/TestHelper.html) — assertions for broadcasts from Rails components.
- [Active Storage Overview — Testing](https://guides.rubyonrails.org/active_storage_overview.html#testing) — fixture uploads and cleanup for integration/system tests.
- [ActionMailer::TestHelper API](https://api.rubyonrails.org/classes/ActionMailer/TestHelper.html) — delivery and enqueued-email assertions.
- [RSpec Rails matchers](https://rspec.info/documentation/6.1/rspec-rails/RSpec/Rails/Matchers.html) — Action Cable and Active Job/mail matchers; confirm exact support in the locked RSpec Rails version.
- [Turbo Streams Handbook](https://turbo.hotwired.dev/handbook/streams) — stream actions, targets, and delivery behavior.
- [GraphQL-Ruby Integration Testing](https://graphql-ruby.org/guides/testing/integration_tests_md.html) and [Testing Helpers](https://graphql-ruby.org/testing/helpers.html) — schema behavior, transport tests, and field helpers.
- [Caching with Rails](https://guides.rubyonrails.org/caching_with_rails.html) — cache keys, dependencies, expiration, and invalidation.
- [OWASP Webhook Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Webhook_Security_Cheat_Sheet.html) and [OWASP Inbound Webhooks Testing Guide](https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/12-API_Testing/09-Inbound_Webhooks) — signature, replay, tenant binding, duplicate delivery, and lifecycle test cases.

- [RSpec Core 3.13 Configuration](https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Configuration) — configuration, profiling, randomized ordering, and `--bisect` runner behavior.
- [RSpec Core README](https://github.com/rspec/rspec-core) — shared examples/contexts and explicit support-file loading conventions.
- [Rails Testing Guide — Parallel Testing](https://guides.rubyonrails.org/testing.html#parallel-testing) — process/thread workers, per-worker databases, worker hooks, deterministic seed/worker reproduction, and transactional test caveats.
- [parallel_tests](https://github.com/grosser/parallel_tests) — process-level partitioning for RSpec and Minitest with separate Rails test databases.
- [DatabaseCleaner](https://github.com/DatabaseCleaner/database_cleaner) — adapter-specific cleanup strategies; use only where Rails transactional testing is insufficient.
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) — matrix jobs, parallel job execution, and failure behavior.
- [RSpec Rails compatibility policy](https://github.com/rspec/rspec-rails) — choose the RSpec Rails release line compatible with the application's Rails version.

- [RubyGems Guide — Creating a Gem](https://guides.rubygems.org/creating_gem/) — gem structure, gemspec metadata, and testing a distributable gem.
- [Bundler — Using Bundler with Gems](https://bundler.io/guides/rubygems.html) — development dependency setup and gemspec integration.
- [Rails Guides — Getting Started with Engines](https://guides.rubyonrails.org/engines.html) — dummy applications, engine mounting, isolation, and host application integration.
- [Appraisal](https://github.com/thoughtbot/appraisal) — named dependency sets and testing Ruby libraries across dependency versions.
- [RSpec — Shared Examples](https://rspec.info/features/3-13/rspec-core/example-groups/shared-examples/) — reusable behavior contracts and loading considerations.
- [RSpec Rails](https://github.com/rspec/rspec-rails) — Rails-version compatibility policy; select the RSpec Rails line supported by the target Rails version.

- [Rails Active Model Basics — Serialization](https://guides.rubyonrails.org/active_model_basics.html#serialization) — `serializable_hash`, included attributes, nested serialization, and JSON serialization behavior.
- [ActiveModel::Serialization API](https://api.rubyonrails.org/classes/ActiveModel/Serialization.html) — `serializable_hash`, attribute names, and `only`/`except`/`methods`/`include` options.
- [ActiveModel::Serializers::JSON API](https://api.rubyonrails.org/classes/ActiveModel/Serializers/JSON.html) — `as_json`, `from_json`, and root behavior; verify against the target Rails version.
- [Ruby JSON standard library](https://docs.ruby-lang.org/en/master/JSON.html) — JSON parsing/generation APIs and parser behavior; verify against the installed Ruby version.
- [RFC 8259 — The JSON Data Interchange Format](https://www.rfc-editor.org/rfc/rfc8259) — JSON value types, object/array semantics, Unicode interoperability, and object-member ordering considerations.
- [Ruby String API — Unicode normalization](https://docs.ruby-lang.org/en/master/String.html#method-i-unicode_normalize) — NFC/NFD/NFKC/NFKD normalization APIs; use only when the application contract calls for normalization.

### Maintenance rule

When updating this document, record the date and version in the header and append a short entry to the change log. For API-sensitive updates, cite the exact official documentation/version consulted. Do not silently remove existing guidance; explain material changes in the log. The official references above were checked on 2026-12-23; always prefer documentation for the dependency version resolved by the target application's lockfile.


Action Cable and Rails testing references:
- Rails Testing Guide — Action Cable connection, channel, and broadcast testing: https://guides.rubyonrails.org/testing.html
- Rails Action Cable test guide source: https://github.com/rails/rails/blob/main/guides/source/testing.md
- Action Cable Channel::TestCase API: https://api.rubyonrails.org/classes/ActionCable/Channel/TestCase.html
- Turbo Streams handbook: https://turbo.hotwired.dev/handbook/streams



### Active Storage and external file-service references

- [Active Storage Overview](https://guides.rubyonrails.org/active_storage_overview.html) — attachment lifecycle, storage services, mirror behavior, direct uploads, CORS, analysis, variants/previews, testing, and unattached-blob cleanup.
- [Rails Testing Guide — Active Storage](https://guides.rubyonrails.org/testing.html#testing-active-storage) — fixture uploads, cleanup of files outside database transactions, fixture attachment setup, and test-specific service configuration.
- [ActiveStorage::Blob API](https://api.rubyonrails.org/classes/ActiveStorage/Blob.html) — server-side and direct-upload blob creation, signed IDs, download integrity, and purge behavior.
- [ActiveStorage::FixtureSet API](https://api.rubyonrails.org/classes/ActiveStorage/FixtureSet.html) — fixture-backed blob setup and upload to a named test service.
- [ActiveStorage::Service API](https://api.rubyonrails.org/classes/ActiveStorage/Service.html) — service adapter contract for uploads, downloads, deletes, URLs, and existence checks.
- [ActiveStorage::Variant API](https://api.rubyonrails.org/classes/ActiveStorage/Variant.html) — processing and persistence of image variants; processor dependencies must match the application.
- [OWASP File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) — file validation, content inspection, filename safety, storage isolation, and download controls.

### Action Mailbox and Action Text references

- [Action Mailbox Basics — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/action_mailbox_basics.html) — inbound routing, mailbox processing, lifecycle states, testing helpers, and incineration.
- [ActionMailbox::TestHelper API](https://api.rubyonrails.org/classes/ActionMailbox/TestHelper.html) — inbound email construction helpers; verify exact methods against the target Rails version.
- [ActionMailbox::TestCase API](https://api.rubyonrails.org/classes/ActionMailbox/TestCase.html) — Rails mailbox test case support.
- [Action Text Overview — Rails Guide](https://guides.rubyonrails.org/action_text_overview.html) — rich-text persistence/rendering, sanitization, Active Storage attachments, Signed GlobalID attachables, and preload scopes.
- [ActionText::RichText API](https://api.rubyonrails.org/classes/ActionText/RichText.html) — rich-text rendering and plain-text behavior.
- [ActionText::Content API](https://api.rubyonrails.org/classes/ActionText/Content.html) — content parsing and attachable resolution.
- [Rails Security Guide](https://guides.rubyonrails.org/security.html) — XSS, sanitization, and safe handling of untrusted input.



### CLI, Rake, and Rails command references

- [Rake::Task API](https://ruby.github.io/rake/Rake/Task.html) — task invocation, prerequisites, task state, and `reenable`.
- [Rakefile documentation](https://github.com/ruby/rake/blob/master/doc/rakefile.rdoc) — task DSL, namespaces, arguments, and file tasks.
- [Rails Command Line Guide — Rails 8.1](https://guides.rubyonrails.org/v8.1/command_line.html) — `bin/rails`, task commands, and `runner` application context.
- [Ruby OptionParser tutorial](https://docs.ruby-lang.org/en/master/optparse/tutorial_rdoc.html) — option parsing, `parse!`, help, and invalid options.
- [Ruby Open3 API](https://docs.ruby-lang.org/en/master/Open3.html) — subprocess streams, argument forms, environment, and status.

Verify APIs against the installed Ruby, Rake, and Rails versions. The linked Rails command guide is versioned; use the matching major/minor documentation for the consuming application.
### Boot, autoloading, and reload lifecycle references

- [Autoloading and Reloading Constants — Rails Guide](https://guides.rubyonrails.org/autoloading_and_reloading_constants.html) — Zeitwerk paths, constant naming, eager loading, reloading, stale objects, and initialization restrictions.
- [Testing Rails Applications — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/testing.html) — eager-load verification in CI and with `Rails.application.eager_load!`.
- [Configuring Rails Applications — Rails Guide](https://guides.rubyonrails.org/configuring.html) — initializer locations, initialization events, `to_prepare`, and environment configuration.
- [The Rails Initialization Process — Rails 8.1 Guide](https://guides.rubyonrails.org/v8.1/initialization.html) — application boot stages and initialization lifecycle.

Check the Rails version in the consuming application's lockfile. Configuration helpers and reload behavior differ across Rails versions.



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

- [RSpec official documentation](https://rspec.info/documentation/) — versioned Core, Expectations, Mocks, and RSpec Rails API documentation; select the release matching the lockfile.
- [RSpec Rails supported-version guidance](https://github.com/rspec/rspec-rails) — separate compatibility policy for RSpec Rails and Rails; do not infer it from RSpec Core alone.
- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — versioned Rails test framework behavior; use the Rails guide matching the consuming app.

### 2.40.0 references

- [RSpec Core — shared examples](https://rspec.info/features/3-13/rspec-core/example-groups/shared-examples/) — shared behavior inclusion and load-order considerations; verify syntax against the installed Core release.
- [RSpec official documentation](https://rspec.info/documentation/) — public APIs for groups, hooks, expectations, and mocks.
- [GitLab testing best practices](https://docs.gitlab.com/development/testing_guide/best_practices/) — large Rails application examples for factories, traits, and practical test readability; treat these as project practices, not Rails requirements.

### 2.41.0 references

- [FactoryBot repository and documentation](https://github.com/thoughtbot/factory_bot) — build strategies, traits, associations, and factory behavior; confirm APIs against the locked gem version.
- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — fixture setup, transactional tests, parallel testing, and test database lifecycle; use the target Rails version.
- [OWASP Testing Guide](https://owasp.org/www-project-web-security-testing-guide/) — test-data privacy and security context; do not use production personal data as routine fixtures.

### 2.42.0 references

- [Rails 8.1 Testing Guide](https://guides.rubyonrails.org/v8.1/testing.html) — Rails test boundary and test execution reference; version-match to the application.
- [RSpec official documentation](https://rspec.info/documentation/) — public runner, example-group, expectation, and mock APIs.
- [Mutant](https://github.com/mbj/mutant) — mutation testing as a diagnostic for test effectiveness; review equivalent and surviving mutants rather than optimizing a score.
- [W3C accessibility evaluation overview](https://www.w3.org/WAI/test-evaluate/) — accessibility evaluation requires knowledgeable human review in addition to automated tools.


### 68.22. Rails / Active Support lane follow-up and example hardening — 2.75.0

The current mutually exclusive routing snapshot assigns **38 of 161** Ruby fences to the Rails / Active Support / I18n lane. The established inventory is fences 5, 14, 19, 31, 32, 36, 39, 43, 47, 50, 51, 57, 65, 68, 70, 71, 85, 90, 91, 95, 104, 108, 110, 120, 121, 122, 123, 124, 125, 127, 128, 131, 132, 147, 149, 151, 152, and 153. This routing is not a claim that all 38 can run without the host application's routes, models, configuration, locales, credentials, adapters, or RSpec Rails integration.

#### Corrections from this follow-up

- **Rails test bootstrap:** Rails-dependent specs must load `rails_helper` directly or rely on a clearly documented suite-wide bootstrap that does so. `spec_helper` alone does not establish Rails/RSpec Rails metadata, routes, fixture helpers, or Active Support helpers. Fences 65 and 95 now load `rails_helper` explicitly.
- **Fence 65 — JSON request contract:** added `require "json"` because the example calls `JSON.parse` and should not depend on incidental loading by Rails or another spec.
- **Fence 95 — Unicode response contract:** added `require "json"` for the same reason. Its scope remains a supported-Unicode round trip; malformed-byte handling remains a separate application contract.
- **Fence 149 — executable contract:** added explicit `rails_helper`, `json`, `open3`, and `rbconfig` requirements. The example uses `Open3.capture3` and `RbConfig.ruby`; those standard-library namespaces must not depend on another test file having loaded them first.
- **Fence 110 — Active Storage upload cleanup:** wrapped creation/assertion in `begin`/`ensure`, deletes only this blob's uploaded bytes with `blob.delete`, and then calls `blob.destroy!` in a nested `ensure` so the metadata row is also removed even if service deletion raises. The example requires an isolated local Disk test service and Active Job's `:test` adapter. It deliberately does not call `purge` within the open test transaction; the Active Storage Blob API warns that synchronous service deletion should not be performed inside a transaction. The queued `purge_later` assertion remains an enqueue assertion, not proof that the purge job executed.
- **Fence 108 — direct-upload boundary:** clarified that `create_before_direct_upload!` creates metadata and a signed ID, not the uploaded bytes. A separate browser/service upload test owns cleanup of the stored object if it uploads one.
- **Historical count correction:** the v2.65 report's final routing was later updated in v2.66 when fence 152 moved from persistence/factory to Rails/Active Support. The current total is 38 Rails fences, not 37; the earlier execution-status sentence is corrected accordingly.

#### Verification and remaining boundary

- The 38 Rails-lane fences were individually syntax-checked as part of the full 161-fence sweep; the four changed snippets were syntax-checked again after edits.
- Ruby 3.3.8 confirms the explicit `json`, `open3`, and `rbconfig` standard-library loads work, and `Open3.capture3(RbConfig.ruby, ...)` returns stdout, stderr, and process status as documented.
- Rails, Active Support, Active Record, Active Storage, I18n, RSpec, and RSpec Rails are not installed in this container. The pinned RSpec bundle still stops at `bundle check` because its six gems are absent and package-source DNS is unavailable. No Rails-lane example has been runtime-executed here.
- Rails 8.1 documentation confirms that test transactions roll back database rows by default, while Active Storage files created during integration/system tests are not automatically removed. Its Blob API recommends `purge`/`purge_later` for lifecycle deletion and cautions against synchronous remote deletion inside transactions. The revised example deletes only its own test-service object and relies on the test transaction for row rollback.

Version-sensitive references:

- [Rails 8.1 Testing Guide — transactions](https://guides.rubyonrails.org/v8.1/testing.html) — default rollback behavior for test transactions.
- [Rails 8.1 Active Storage Overview — testing and cleanup](https://guides.rubyonrails.org/v8.1/active_storage_overview.html#testing) — files uploaded in tests require separate storage cleanup; test services must be configured for service-specific attachments.
- [ActiveStorage::Blob API](https://api.rubyonrails.org/v8.1/classes/ActiveStorage/Blob.html) — `delete`, `purge`, and `purge_later` behavior.
- [Ruby 3.3 Open3 API](https://docs.ruby-lang.org/en/3.3/Open3.html) — `capture3` accepts an executable path plus argument array and returns stdout, stderr, and `Process::Status`.
- [Ruby 3.3 standard library](https://docs.ruby-lang.org/en/3.3/standard_library_rdoc.html) — standard-library modules such as Open3 are loaded through explicit `require`.

This is an API/dependency review and snippet-hardening pass, not Rails or RSpec runtime certification. Current-handbook RSpec execution remains **0/161**.

## 73. Change log

- **2026-12-27 — 2.75.0:** Completed a follow-up audit of the 38 Rails / Active Support / I18n fences. Added explicit Rails/JSON/Open3/RbConfig loads to the affected request and subprocess examples, clarified that Rails specs must load `rails_helper`, distinguished direct-upload metadata from uploaded bytes, and added exception-safe Active Storage service-object cleanup without performing remote purge inside the test transaction. Corrected the historical v2.65 Rails-lane execution count after fence 152 was moved in v2.66. Runtime remains blocked: Rails/RSpec Rails are not installed, package DNS is unavailable, and no Rails-lane execution is claimed.

- **2026-12-27 — 2.74.0:** Completed the dependency-contract audit for the 14 remaining RSpec Core spec blocks. Clarified the shared `DocumentAdapter::ParseError` contract, optional adapter-close cleanup failure behavior, and normal loading requirements for the `FastSlugNormalizer` consumer. Rebuilt the prepared five-example RSpec runner so it extracts fences 77, 83, 156 and 157 directly from the bundled handbook, validates all extracted snippets, and is packaged with executable permissions. RSpec runtime remains blocked by unavailable pinned gems and DNS; no RSpec execution is claimed.

- **2026-12-26 — 2.73.0:** Completed a focused audit of the eight remaining RSpec Core configuration/DSL fragments, five expectation fragments, and two helper/matcher fragments against RSpec 3.13 public APIs. Clarified the application-wide loading requirement for `verify_doubled_constant_names`, metadata-scoped resource cleanup and cleanup-error masking, the generated/ignored example-status file, and the distinction between `:external_service` and temporary `:focus` metadata. Tightened the `wait_until` helper to validate timeout/interval inputs and use bounded monotonic polling instead of a tight `Thread.pass` loop. The helper's RED/GREEN regression probe passed under Ruby 3.3.8 / Minitest 5.20.0 (4 runs, 12 assertions); this is not RSpec runtime execution. RSpec remains 0/161 because pinned gems cannot be obtained while package-source DNS is unavailable.

- **2026-12-26 — 2.72.0:** Added the current 161-fence execution snapshot and corrected the Core-batch arithmetic: the prepared batch uses four source fences (77, 83, 156, 157) and contains five RSpec examples, leaving 29 other Core fences. Audited the 14 remaining Core spec blocks and recorded their actual host-owned class/interface requirements. Re-ran the prepared runner and verified the pinned Gemfile/lockfile; RSpec remains 0/161 because RubyGems, GitHub and codeload DNS resolution fail and the six pinned packages are unavailable locally.

- **2026-12-26 — 2.71.0:** Added a pinned, standalone RSpec Core execution Gemfile/lockfile for the prepared five-example batch. The lock resolves the same RSpec component set as the agentic-rails-pack Gemfile.lock: rspec 3.13.2, Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, Support 3.13.8, and diff-lcs 1.6.2. The prepared runner now defaults to this isolated bundle, supports the Bundler CLI library when the executable is absent, writes a JSON result artifact, and enforces exactly five examples with zero failures, pending examples, and out-of-example errors. Added a reusable result verifier with a regression check proving a pending example is rejected. Clarified the host-owned `failing_transport` fixture in the secret-redaction example. No RSpec runtime pass is claimed; the current environment still cannot resolve RubyGems.

- **2026-12-26 — 2.70.0:** Strengthened the optional-adapter loadability example (fence 154) to launch a fresh Ruby subprocess under an explicit core-only Gemfile using `Bundler.with_unbundled_env`, then assert that the real optional-adapter constant is absent. Added the required `open3` and `rbconfig` loads and documented the two consumer-owned substitutions (`CORE_ONLY_GEMFILE` and `MyLibrary::OptionalAdapter`). Rechecked RSpec installation; RubyGems DNS remains unavailable, so no RSpec runtime result is claimed.
- **2026-12-26 — 2.69.0:** Extended the Core candidate execution audit with a supplementary Minitest probe for the Ruby behavior in fences 77, 83, and 156/157 (7 runs, 14 assertions, 0 failures/errors/skips under Ruby 3.3.8 / Minitest 5.20.0); explicitly marks this as non-RSpec evidence. Corrected fence 77 to require `timeout` and call `workers.each(&:value)` after release/results so exceptions raised inside workers are surfaced rather than only printed or inferred through a timeout. Re-ran the RSpec 3.13.2 installation attempt; RubyGems DNS still fails, so RSpec runtime remains 0/161.

- **2026-12-26 — 2.68.0:** Audited the 34 RSpec Core/Ruby-only candidate fences against RSpec 3.13 public APIs and exact source context. Corrected fence 12 so the default `gateway.fetch` timeout stub is declared before the argument-specific success stub; updated fence 72 to match Ruby 3 keyword arguments in the `have_received` spy assertion; hardened fence 87 with nested `ensure` so removal is attempted after a close failure and documented the cleanup-error aggregation requirement. Syntax/API review only: RSpec runtime remains 0/161 because RSpec gems cannot be installed while RubyGems DNS resolution is unavailable.

- **2026-12-26 — 2.67.0:** Completed source/API review of the eight genuine Browser/system examples (fences 58–64 and 158), six external dependency/tooling examples (21, 24, 25, 48, 67, 97), and three process/filesystem/CLI examples (45, 148, 150). Corrected unsupported Capybara matcher examples (`have_role`, `have_label`), missing browser session/upload setup, screenshot-directory creation, invalid Appraisal placeholder requirements, missing WebMock/JSON/GraphQL/Open3/RbConfig/Rake requires, and isolated-gem subprocess assumptions. Fixed the classifier's `within(` substring false positives in RSpec's `be_within` / `a_value_within` matchers; updated routing to 34 Core, 38 Rails, 72 persistence/factory, 8 browser/system, 6 external dependencies/tooling, and 3 process/CLI fences with 11/11 classifier tests passing. RSpec runtime remains 0/161 because the gems are unavailable and RubyGems DNS fails.

- **2026-12-26 — 2.66.0:** Audited all 73 prior Persistence/factory-lane candidates; moved fence 152 (already-booted Rails application lifecycle) into the Rails lane, leaving 72 persistence/factory fences. Corrected missing project/account setup, after-commit spy/commit behavior, cache invalidation cleanup, decimal/JSON/StringIO standard-library requires, disposable migration database isolation, duplicate Rails initialization, and a missing StringIO load in adjacent process-lane fence 148. Reviewed Rails 8.1 public APIs; Active Record/RSpec runtime remains unavailable because dependencies are not installed and RubyGems DNS fails.

- **2026-12-26 — 2.65.0:** Audited the 37 Rails / Active Support / I18n fences; corrected Appraisal, GraphQL-Ruby, and literal-string classifier false positives; fixed missing standard-library requirements, explicit time-helper setup, `after_commit` transactional-test caveat, RSpec `have_received` stub scope, cache isolation warning, and secret-safe encryption-key comparison. RSpec runtime remains blocked by RubyGems DNS; 0/161 current handbook fences are claimed as executed.

- **2026-12-26 — 2.64.0:** Audited the remaining eight Core configuration/DSL fragments against RSpec 3.13 public APIs and re-routed fence 5 (`have_http_status`) into Rails/Active Support. Corrected fence 12 by adding the missing `require "timeout"`; without it Ruby 3.3.8 raises `NameError` for `Timeout::Error`. The 14 remaining Core configuration/expectation/helper fragments passed syntax checks. RSpec runtime remains blocked by RubyGems DNS; 0/161 current handbook fences are claimed as executed.

- **2026-12-26 — 2.63.0:** Corrected two further lexical routing misses caused by CamelCase `ActiveSupport` constants in fences 70 and 71. The final primary lanes are 32 Core/Ruby-only, 39 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 3 process/filesystem/CLI. Audited 19 RSpec spec blocks across Core and Rails lanes, syntax-checked all 19, identified three candidates ready for RSpec execution once dependencies are available, and recorded 14 Core blocks plus two Rails blocks requiring consumer-owned code/dependencies. RSpec 3.13.2 installation remains blocked by RubyGems DNS; 0 RSpec runtime executions are claimed.

- **2026-12-26 — 2.62.0:** Refined the 161-fence dependency triage after identifying 17 first-pass core candidates that actually use Rails/Active Support, persistence, browser, or WebMock APIs. Reclassified the primary lanes as 33 core/Ruby-only candidates, 37 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 4 process/filesystem/CLI. Audited the remaining 33 candidates by shape and ran two standalone Ruby subjects (`wait_until` and `Discount`) as an 8-check plain-Ruby probe. The RSpec 3.13.2 runtime remains blocked by RubyGems DNS; no current handbook fence is claimed as RSpec-executed.

- **2026-12-26 — 2.61.0:** Added a first-pass dependency triage for all 161 current RSpec Ruby fences and recorded the companion pack CI log distinction: 1,105 pack-suite examples (6 pending) and a separate 3-example curated handbook spec per Ruby 3.2/3.3/3.4 matrix job. Re-ran `ruby -c` on all 161 fences (0 syntax errors). Current handbook-fence runtime remains blocked because RSpec 3.13.2 cannot be installed while RubyGems DNS is unavailable.
- **2026-12-26 — 2.60.0:** Added separately sourced Rails/RSpec application-execution evidence from the companion pack: six Rails 8.0 / rspec-rails 8.0 patterns ran as 15 examples, and a request-contract reference ran as 4 examples; targeted mutations were caught. Explicitly separated this evidence from exhaustive handbook-fence execution, the RSpec 3.13 Core lockfile, and static-only Rails fixture controls. No local RSpec install was possible because RubyGems DNS remained unavailable.
- **2026-12-26 — 2.59.0:** Audited the current agentic-rails-pack CI execution path and exact RSpec 3.13 lockfile. Confirmed successful RSpec execution is limited to a separate three-example slug-normalizer spec across Ruby 3.2/3.3/3.4; the CI handbook validator syntax-checks the pack's v2.47.0 Markdown snapshot rather than executing its code fences. Revalidated all 161 current RSpec fences with `ruby -c` and found no executable RSpec 1-era expectation/mock/runner APIs. Local RSpec runtime remains blocked because no RSpec gems or cache are installed and RubyGems access is unavailable.
- **2026-12-26 — 2.58.0:** Shared release with the Minitest 6.1.0 source-compatibility audit; no RSpec examples or APIs changed. Local RSpec 3.13 runtime execution remains blocked because the gem is not installed and RubyGems DNS/network access is unavailable.
- **2026-12-26 — 2.57.0:** Ran an expanded Minitest 5.20.0 runtime probe (10 tests, 28 assertions, no failures/errors/skips) across contract modules, mock argument/order verification, scoped stub cleanup, lifecycle, exceptions, nil/output assertions, and Spec expectations. RSpec 3.13 and Minitest 6.1 runtime execution remain unavailable in this environment; all current Ruby fences remain syntax-clean.
- **2026-12-26 — 2.56.0:** Re-ran a focused Minitest 5.20.0 runtime compatibility probe covering reusable contract behavior, mock verification, scoped stub restoration on normal and exceptional exits, setup/teardown lifecycle, and Minitest::Spec expectation wrapping (6 tests, 9 assertions, 0 failures/errors). All 148 Minitest Ruby fences and 161 RSpec Ruby fences remain syntax-clean; this does not close the unavailable RSpec 3.13 or Minitest 6.1 runtime gates.
- **2026-12-26 — 2.55.0:** Added independently verified pack-level CI evidence for representative RSpec and Minitest handbook examples on Ruby 3.2, 3.3, and 3.4. The evidence is explicitly scoped to the curated examples and the pack’s v2.47.0 embedded documentation snapshot; it does not claim execution of every example in this v2.55.0 handbook or certify downstream Rails integrations.

- **2026-12-26 — 2.54.0:** Re-attempted RSpec 3.13 runtime setup against the pinned pack toolchain. Confirmed Bundler 2.5.22 is installed as a gem but the `bundle` executable is not on `PATH`; the RSpec gem is absent and installation failed because DNS could not resolve `rubygems.org`. Revalidated all 161 fenced RSpec examples with `ruby -c`; runtime execution remains pending an environment with the locked gems.
- **2026-12-26 — 2.53.0:** Added focused runtime verification reporting: representative RSpec examples remain syntax-checked only because RSpec could not be installed in this offline environment; Rails/RSpec Rails integration requires a consuming application and lockfile.
- **2026-12-26 — 2.52.0:** Completed an API compatibility audit against the current `agentic-rails-pack` lockfile and official RSpec 3.13 documentation. Corrected the distinction between the `rspec` meta-gem 3.13.2 and the component gems (Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, Support 3.13.8); documented that Rails and `rspec-rails` are not pinned by the pack.

- **2026-12-26 — 2.51.0:** Completed a semantic consistency audit across lifecycle hooks, state ownership, mocks/stubs, command/query contracts, retries, transactions/concurrency, flakiness policy, and reusable test contracts. Corrected a redundant stub-plus-expectation arrangement in the verifying-double example; no cross-framework API leakage or material contradictory rules were found.

- **2026-12-26 — 2.50.0:** Reconciled the supplied testing-source corpus to the canonical RSpec/Minitest guide sections. Added source-to-document attribution and explicit framework boundaries; no duplicate or unsupported testing rules were added.

- **2026-12-26 — 2.49.0:** Completed a testing-only audit of *Ruby - Code Reasoning & Benchmark* (Turing senior Ruby engineer role description, 2 pages). It requests edge-case-rich correctness suites, clear problem specifications, test automation/benchmarking, and performance evaluation, but provides no test examples, harness, measurement protocol, or RSpec/Minitest APIs. Those broad themes are already addressed by existing handbook sections; no duplicate testing guidance was added.

- **2026-12-26 — 2.48.0:** Audited the supplied *Design Patterns in Ruby* catalogue for RSpec/Minitest relevance. The three-page source lists pattern descriptions and links but contains no testing-framework APIs, test examples, or testing-specific practices; no new handbook guidance was added. Recorded the source boundary to prevent unrelated pattern material from expanding the testing-only scope.

- **2026-12-26 — 2.47.0:** Completed the RSpec/Minitest-only audit of Sandi Metz, *Practical Object-Oriented Design*, Second Edition, Chapter 9. Added message-boundary ownership (incoming state/results, outgoing commands versus queries), role-contract reuse for collaborators and test doubles, and shared interface/subclass-responsibility testing. Kept Minitest and RSpec examples/framework APIs separate; source examples using historical Minitest capitalization were not copied verbatim.
- **2026-12-26 — 2.46.0:** Completed the direct testing-only audit of *The RSpec Book* (2009 beta printing), including example organization, hooks, pending examples, helpers/shared examples, expectations, Test::Unit migration, runner output, extension points, and historical Rails controller examples. Added nested-group setup visibility, the `config.include` versus `config.extend` distinction, and built-in-first formatter guidance. Explicitly marked the RSpec 1-era APIs and the book's placeholder mocking chapter as historical. Confirmed current helper-module and formatter APIs against RSpec Core 3.13 documentation. Minitest content is unchanged and version-aligned.
- **2026-12-26 — 2.45.0:** Completed the direct source audit of Myron Marston and Ian Dees, *Effective Testing with RSpec 3* (2017), Chapters 1–15. Added around/metadata-scoped hook guidance, numeric tolerance and composed/custom matcher guidance, test-double usage/origin taxonomy, response/argument/call constraints, partial-double original-response caveats, verifying-double constant-name safeguards, metadata/tag selection, failure reruns, and pending-versus-skip semantics. Version-sensitive APIs were checked against RSpec 3.13 documentation.
- **2026-12-26 — 2.43.0:** Completed a direct source audit of *Programming Ruby 3.3*, Chapter 13 (PDF pp. 95–102). Added precise source/page traceability and confirmed that the unit-isolation rationale, framework-selection guidance, Minitest autorun, verified mocks, and test selection/seed behavior were already covered; no duplicate testing rules were added.
- **2026-12-26 — 2.44.0:** Recorded the cross-framework source audit of *The Well-Grounded Rubyist*, 2nd edition, Chapter 15.5 (PDF pp. 689–693) in the companion Minitest guide. The chapter is Minitest-specific and supplied no new RSpec guidance; framework separation is preserved.

- **2026-12-24 — 2.42.0:** Added final completeness and release-governance review: risk-based behavior inventory, test-layer mapping, negative/boundary/recovery paths, async/distributed contracts, security/privacy, coverage/mutation interpretation, CI evidence, and unresolved-gap register.

- **2026-12-24 — 2.41.0:** Added Advanced test-data reliability: minimal datasets, reference-data lifecycle, deterministic factories/fixtures, persistence semantics, time/locale identity, tenant/shard/worker isolation, anonymized production-shaped data, cleanup, and reproducibility.

- **2026-12-24 — 2.40.0:** Added Test architecture and reusable patterns: test-boundary selection, shared examples/contracts, support-helper design, verifying doubles/fakes, lifecycle cleanup, adapter-specific contracts, and anti-overengineering guidance.

- **2026-12-24 — 2.39.0:** Added Documentation correctness and version audit: evidence hierarchy, dependency/adapter version traceability, example verification labels, host assumptions, public APIs, RSpec/Minitest separation, source links, and release checklist.

- **2.38.0:** Added Feature-flag and progressive-delivery testing: targeting context, deterministic cohorts, default/fallback behavior, provider failure, kill switches, cache invalidation, privacy, and rollout transitions. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.37.0:** Added Accessibility regression testing: semantic HTML, accessible names, labels, keyboard/focus behavior, validation announcements, dialogs, dynamic updates, contrast, and audit-tool boundaries. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.36.0:** Added Mutation-based test effectiveness: behavior-sensitive mutations, surviving-mutant triage, equivalent mutants, boundary operators, domain invariants, and mutation-driven test review. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.35.0:** Added CI test-pipeline reliability: runtime matrices, sharding, deterministic seeds, isolated services, artifact evidence, selective execution, retry policy, and trustworthy required checks. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.34.0:** Added Ruby/Rails/framework upgrade compatibility: supported-version matrices, deprecation budgets, framework-default transitions, dependency resolution, API compatibility, and staged upgrade rehearsals. Verified relevant upstream documentation and recorded version-sensitive API boundaries; examples must be checked against the consuming application's locked dependencies.

- **2.33.0:** Added advanced Rails boot, initialization, Zeitwerk autoloading, and reload lifecycle testing: eager-load verification, path/constant/namespace contracts, reloadable versus autoload-once boundaries, initializer dependencies, idempotent `to_prepare`, stale-reference detection, environment-specific boot, custom autoload/eager-load paths, host-loader checks for engines/gems, and concurrency boundaries. Checked official Rails autoloading, testing, configuration, and initialization guides; exact configuration remains Rails-version-specific.

- **2.32.0:** Added advanced CLI, Rake task, and Rails command-entry testing: OptionParser inputs/help/errors, stdin/stdout/stderr and exit-code contracts, safe Open3 subprocess execution, environment and working-directory isolation, Rake invocation/prerequisite/reenable lifecycle, real task registration smoke tests, Rails runner/boot boundaries, dry-run/destructive guards, file-task timestamp determinism, package-installed executables, and command-boundary security. Checked official Ruby, Rake, and Rails references; examples require verification against the consuming application's locked versions.

- **2.31.0:** Completed a documentation quality and consolidation pass: repaired contiguous section numbering and stale Minitest subsection labels; reconciled the README release history and coverage map; added framework-boundary and API-version verification guidance; checked for duplicate substantive paragraphs and identical Ruby examples; and refreshed official Rails/RSpec source references. All fenced Ruby examples passed syntax validation; this is not a runtime test claim.

- **2.30.0:** Added Dummy/host application integration, mount paths and route isolation, namespacing, migrations and task installation, generators, middleware/initializers, assets/locales, optional dependencies, gem packaging, and host compatibility matrices. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.29.0:** Added Stable query budgets, N+1 regressions, SQL instrumentation, eager-loading contracts, allocations and memory, benchmark methodology, pagination scalability, cache effects, and performance CI discipline. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.28.0:** Added Policy decision matrices, collection scopes, object/action/field authorization, tenant isolation, privilege transitions, nested resources, authorization gaps, policy verification hooks, caching, and request-level regression tests. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.27.0:** Added Writer/reader roles, read-after-write consistency, replica lag, shard routing and tenant isolation, connection restoration, read-only enforcement, cross-database transaction limits, and database task coverage. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.26.0:** Added Migration directionality and reversibility, schema drift, lock and statement timeouts, concurrent indexes, expand/contract deploys, backfills, constraints, adapter differences, and production-scale safety checks. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.25.0:** Added Rails encrypted credentials, environment-specific secret resolution, master-key handling, CI/development isolation, secret-provider contracts, rotation overlap, failure modes, and prevention of secret leakage. Checked the current official Rails guides/API and relevant upstream project documentation; exact behavior remains version- and adapter-dependent.

- **2.24.0:** Added Active Record Encryption and sensitive-data persistence testing: encrypted attribute contracts, deterministic versus non-deterministic query behavior, key configuration/isolation, previous-scheme compatibility and rotation, tenant/context isolation, serialization/export/job boundaries, plaintext leakage checks, corrupt ciphertext/key-provider failure handling, and migration/backfill rollout testing.

- **2026-12-24 — 2.23.0:** Added advanced Rails I18n/localization testing for supported-locale policy, request-scoped locale restoration, translation completeness, fallback chains, locale-specific pluralization, interpolation/HTML safety, date/time/number/currency formats, model labels and validation messages, localized routes/views, Unicode/RTL boundaries, background-job and mailer propagation, backend adapters, and release artifact checks. Checked current Rails I18n/configuration guides and RSpec Rails request-spec guidance.


- **2026-12-24 — 2.22.0:** Added advanced Action Mailer/outbound email testing for message contracts, multipart content, parameterized mailers, deterministic URLs/locales/time zones, attachments, enqueue-versus-delivery semantics, scheduling/retries, callbacks, interceptors/observers, provider failures, recipient privacy, previews, and bulk fan-out. Checked current Rails Action Mailer and testing APIs plus RSpec Rails mailer references.

- **2026-12-23 — 2.21.0:** Added Action Mailbox and Action Text testing for inbound routing/MIME/security, authorization, idempotency/retries, outbound notifications, retention/privacy, rich-text persistence/rendering, XSS sanitization, embedded attachments/Signed GlobalIDs, browser integration, and performance.

- **2026-12-23 — 2.20.0:** Added advanced Active Storage and external file-service testing for uploads, attachment lifecycle, metadata/content security, direct uploads and signed IDs, test service configuration, variants/previews, analysis/purge jobs, mirror/migration behavior, provider failures, download authorization, and isolated cleanup.

- **2026-12-23 — 2.17.0:** Added advanced GraphQL testing for schema contracts, resolver and nested-field authorization, null propagation, mutation atomicity/input coercion, pagination/cursors, batching/N+1 and loader isolation, query depth/complexity limits, subscriptions, and schema evolution.

- **2026-12-23 — 2.16.0:** Added advanced API and serialization edge-case testing for wire-level response contracts, absent/null/empty distinctions, decimal precision, dates/times/timezones, Unicode and encoding failures, nested payload limits, pagination/cursor consistency, serializer field allowlists, schema evolution, and bounded property/round-trip tests.
- **2026-12-23 — 2.15.0:** Added file/upload/storage/ingestion testing for multipart validation, content detection, path safety, Active Storage and signed access, provider failures, streaming, malware quarantine, archive limits, CSV/JSON/XML imports, atomicity, retries, idempotency, cleanup, and privacy.
- **2026-12-23 — 2.14.0:** Added advanced authentication, identity, and cryptographic boundary testing for JWT claim/signature validation, refresh-token rotation and replay, OAuth/OIDC state and PKCE, API-key lifecycle, password reset, MFA/recovery, signed webhook freshness/deduplication, key rotation, provider failure, and secret redaction.
- **2026-12-23 — 2.13.0:** Added advanced Rails security and authorization testing for policy matrices, privilege transitions, IDOR/tenant isolation, mass assignment, sensitive-data exposure, session/token lifecycle, rate limits, security headers, and authorization-cache invalidation.
- **2026-12-23 — 2.12.0:** Added Rails test-isolation and lifecycle reliability guidance for `Current` state, exception-safe cleanup, real commit/`after_commit` behavior, time/config restoration, jobs/mail, cache namespaces, process globals, and teardown after partial setup.
- **2026-12-23 — 2.11.0:** Added advanced test-data engineering guidance for fixture/factory strategy, deterministic data, tenant isolation, cleanup and transaction visibility, parallel resource namespaces, reference-data idempotency, migration testing, bounded large datasets, and test-pollution diagnosis.
- **2026-12-23 — 2.10.0:** Added distributed-systems and cross-component integration testing for transactional outboxes, inbox deduplication, at-least-once delivery, eventual consistency, retry/backoff, ambiguous remote outcomes, service contracts, distributed locks/leases, cache and multi-database consistency, and failure-injection matrices.
- **2026-12-23 — 2.9.0:** Added deterministic concurrency and race-condition testing, independent database connections, locking/isolation, parallel worker resource isolation, concurrent request/job idempotency, deadlock/retry policy, stress/soak boundaries, and intermittent-failure diagnostics.
- **2026-12-23 — 2.7.0:** Added observability and operational-behavior testing for structured logs/redaction, Active Support notifications, metrics/tracing contracts, Rails error reporting, durable audit events, health/readiness checks, and observability-backend failure policies. Checked current Rails instrumentation, error reporting, notifications, health-check, and OWASP logging references.

- **2026-12-23 — 2.6.0:** Added deterministic time-dependent testing for clock control, expiry boundaries, time zones/DST/calendar arithmetic, scheduled jobs, cache expiry/invalidation, credential expiry, and database timestamp precision. Checked Rails ActiveSupport time-helper, time-zone, and caching references.


- **2026-12-23 — 2.5.0:** Added advanced API and external-boundary contract testing for JSON representations, compatibility, GraphQL schema/transport, external HTTP clients, consumer/provider contracts, webhook authenticity/replay/deduplication, Action Cable contracts, and deterministic network isolation. Checked current Rails, GraphQL-Ruby, VCR, WebMock, and OWASP references.

- **2026-12-23 — 2.4.0:** Added advanced Rails system/browser testing for driver selection, JavaScript scenarios, Capybara synchronization, accessible selectors, multi-user sessions, uploads/downloads, screenshots and diagnostics, accessibility/responsive behavior, database isolation, and flaky-test remediation. Checked current Rails and Capybara references.

- **2026-12-23 — 2.3.0:** Added advanced controller/request/response testing for strong parameters, callback and middleware behavior, content negotiation, HTTP caching/ETags, streaming, exception mapping, API version compatibility, pagination/sorting/filtering, and idempotency. Checked current Rails Guides and API references.


- **2026-12-23 — 2.2.0:** Added advanced Active Record lifecycle testing for callbacks/transaction timing, validation contexts, dirty tracking, nested attributes/autosave, STI/polymorphic/delegated associations, scopes, enums/custom types, serialization, counter caches/touch, and soft deletion/restoration. Checked current Rails Guides and API references.


- **2026-12-23 — 2.0.0:** Added consumer-facing public API contract testing, semantic-version and deprecation regression checks, historical serialization/schema compatibility fixtures, database adapter contracts, plugin/optional dependency isolation, and release-candidate verification against built artifacts.

- **2026-12-23 — 1.9.0:** Added public-contract testing for distributable Ruby gems, clean-process entry-point checks, adapter contracts, gemspec/package-artifact validation, semantic-version compatibility checks, Rails engine dummy/host application tests, namespace/mount/migration integration tests, and Ruby/Rails/dependency compatibility matrices with Appraisal guidance. Verified RubyGems, Bundler, Rails Engines, RSpec shared examples, RSpec Rails compatibility, and Appraisal references.

- **2026-12-23 — 1.8.0:** Added test-suite architecture guidance for shared contracts and support modules, process-parallel isolation, database cleanup/transactions, profiling, CI selection/sharding/reporting, and dependency-upgrade compatibility. Checked RSpec Core 3.13, Rails parallel testing, parallel_tests, DatabaseCleaner, GitHub Actions, and RSpec Rails compatibility references.

- **2026-12-22 — 1.7.0:** Added advanced Rails feature/integration testing for Action Cable, Active Storage, Action Mailer, Turbo Streams, GraphQL-Ruby, inbound webhooks, cache invalidation, audit records, and cross-feature integration review.

- **2026-12-22 — 1.6.0:** Added advanced browser/API security testing for session lifecycle, token scopes and revocation, OAuth redirect/state/PKCE boundaries, CORS, security headers, and end-to-end browser regression workflows.
- **2026-12-22 — 1.5.0:** Added security-focused RSpec request-testing guidance for authentication/authorization matrices, IDOR and multi-tenant isolation, mass assignment and privilege escalation, sensitive-data exposure, file uploads, CSRF/session/rate-limit/header behavior, and security regression review. Verified Rails and OWASP references.

- **2026-12-22 — 1.4.0:** Added line/branch coverage interpretation, Mutant mutation-testing workflow, PropCheck property-based testing, bounded fuzzing practices, seed/counterexample handling, and guidance for combining the techniques. Checked current Mutant, PropCheck, and SimpleCov references.
- **2026-12-22 — 1.3.0:** Added a risk-based test-review rubric, review anti-patterns, failure classification, seeded reproduction and RSpec bisect guidance, flaky-test remediation, failure-report evidence, and test-suite performance diagnostics.
- **2026-12-22 — 1.2.0:** Integrated this handbook with `agentic-rails-pack` documentation and canonical test-engineering skill references; recorded the pack's locked RSpec toolchain and clarified that Minitest guidance is for Minitest-based consuming applications, not a second framework in the pack.

- **2026-12-22 — 1.1.0:** Added advanced service/collaboration patterns, Active Job enqueue/execution/retry guidance, external HTTP boundary testing, database constraint and concurrency guidance, idempotency, and failure recovery. Added current official API references.
- **2026-12-22 — 1.0.0:** Initial consolidated RSpec reference assembled from the supplied testing books and the established RSpec/Rails quality standard. Includes structure, expectations, doubles, Rails specs, data, reliability, TDD, and review guidance.

- **2026-12-29 — 2.78.0:** Executed five exact Core/Ruby examples from the v2.77.0 source (fences 77, 83, 156 and 157) under RSpec 3.13.2 / Core 3.13.7 on Ruby 3.2, 3.3 and 3.4. Each matrix leg passed 5 examples with zero failures or pending; source SHA-256 provenance passed before execution. This certifies only these five examples; Rails, persistence/factory, browser, external tooling, and the remaining consumer-dependent examples are not runtime-certified.

- **2026-12-28 — 2.77.0:** Audited all eight browser/system fences. Clarified named Capybara sessions as independent, sequential browser identities rather than simultaneous execution; documented commit-visible database cleanup requirements for cross-session assertions; added test-owned Active Storage Disk-root cleanup guidance; replaced the redundant custom failure-screenshot hook with Capybara screenshot-path configuration and the RSpec Rails/Rails teardown integration. These are source/documentation and syntax checks only; browser/RSpec runtime remains blocked by missing gems and browser infrastructure.
- **2026-12-27 — 2.76.0:** Deep-audited all 72 persistence/factory-routed RSpec fences. Corrected database uniqueness fixture setup, strengthened outbox rollback proof, asserted ownership remains unchanged in a strong-parameters request example, scoped time travel and Current attributes, hardened real-commit cleanup, made Active Storage suite cleanup explicit, corrected encrypted logging/tamper examples, added explicit JSON loads, and documented failure-path cleanup for disposable migration helpers. These are source and syntax corrections; RSpec/Rails/database runtime remains blocked by unavailable dependencies and no consuming application.
