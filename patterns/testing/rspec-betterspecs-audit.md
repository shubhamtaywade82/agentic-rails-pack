---
name: rspec-betterspecs-audit
description: "Audit an RSpec suite against the betterspecs.org guideline set and route each rule to the existing rubocop-rspec cop, pattern, or skill reference that enforces it."
family: testing
---

# RSpec betterspecs.org Audit

## Problem
[betterspecs.org](https://www.betterspecs.org/) is a widely-cited Rails testing guidelines list, but it is prose-only. An agent reviewing an RSpec suite needs an executable mapping: for each betterspecs rule, which `rubocop-rspec` cop, which pattern in `patterns/testing/`, and which `rails-test-engineering` reference already enforces it, and which rules are out of scope for this pack.

## Use when
- A review or PR touches an RSpec suite and the team references betterspecs.org as the spec-quality bar.
- An agent needs to translate a betterspecs prose rule into an executable check.
- You are adopting this skill pack in a repo that already cites betterspecs.org in its `CONTRIBUTING.md`, `.github/PULL_REQUEST_TEMPLATE.md`, or style guide and need to reconcile the two authorities.

## Do not use when
- The repository uses Minitest (`Test::Unit` / `ActiveSupport::TestCase`); the audit pattern is RSpec-only.
- The repository already pins to `rspec.rubystyle.guide` (the source this pack canonically uses); use the existing `rspec-*` patterns directly.
- A betterspecs rule conflicts with an explicit repository convention. Repository conventions take precedence over external guidelines.

## Repository inspection
Before applying this audit:

1. Detect RSpec: `spec/`, `.rspec`, `spec/rails_helper.rb`, `rspec-rails` in `Gemfile.lock`.
2. Read `.rubocop.yml` for enabled `RSpec/*` cops and their configuration.
3. Read `spec/spec_helper.rb` and `spec/rails_helper.rb` for `expect_with`, `mock_with`, `filter_rails_from_backtrace`, and support-file loading.
4. Inspect `spec/support/` for shared examples, shared contexts, and helpers.
5. Identify the factory backend: `factory_bot_rails` vs hand-rolled fixtures vs no persistence layer.
6. Inspect test-data volume: how many records are created per example, in which contexts.
7. Inspect HTTP-boundary stubbing: `webmock`, `vcr`, `stub_request` usage.
8. Inspect CI test runner: the pack test command (`agentic-rails-pack#commands.test`), Guard, or single-shot.

## Upstream coverage (Iteration 153)

`skills/rails-test-engineering/references/rspec.md` already covers three betterspecs rules added in Iteration 153:

- **#1 Describe methods** — `describe "#instance_method"` and `describe ".class_method"` naming, with `RSpec/DescribeMethod` enforcement scope noted (top-level `describe` second arg only).
- **#4 Single expectation / aggregate_failures** — `:aggregate_failures` for expensive multi-assertion specs, with `RSpec/MultipleExpectations` skipping that metadata.
- **#18 HTTP stubbing** — WebMock `stub_request` and VCR cassettes with `WebMock.disable_net_connect!(allow_localhost: true)` and `filter_sensitive_data` for cassette credentials.

This audit pattern is the cross-reference layer that maps all 19 betterspecs.org rules to their existing enforcement points. Iteration 153 deliberately did not adopt #11 (factories-over-fixtures — already covered by `rspec-factory-traits.md` pattern) and #16 / #19 (Guard and formatter — workflow concerns, not spec-correctness).

## Implementation procedure

1. Inspect the consuming repository's locked `rubocop-rspec` version, root config, inherited configs, and todo exclusions. Use `rubocop --show-cops` to confirm effective cop settings.
2. Run the consuming repository's configured RuboCop command against the affected spec files; when narrowing the run, use actual `RSpec/CopName` identifiers supported by that installed version.
3. Cross-reference each offense against the mapping table below.
4. For rules marked **pattern**, load the named pattern in `patterns/testing/` and apply its procedure.
5. For rules marked **reference**, load the named file in `skills/rails-test-engineering/references/`.
6. For rules marked **out of scope**, decide explicitly whether to adopt the rule at the repository level (e.g. add a `Guardfile`); do not silently enforce or silently ignore.
7. Re-run the repository's configured lint command and focused spec file until clean.

## Mapping table: betterspecs.org → existing enforcement

The 19 guidelines at betterspecs.org map onto this pack as follows. Coverage labels distinguish **lint-enforced** (a RuboCop cop applies, subject to recorded exclusions), **contract-tested** (a dedicated evaluation checks a specific fixture when its runner executes), **procedural** (a skill or pattern gives review/implementation guidance but is not a live lint rule), **partial**, and **out of scope**. A benchmark evaluation is not a substitute for a consuming application's own CI checks.

The cop names and their default states below are pinned to the repository's locked `rubocop-rspec` 3.10.2. Most listed cops are enabled by the extension's defaults; `.rubocop.yml` explicitly overrides only a subset. The inventory below separates upstream default state, explicit pack configuration, and per-file exclusions in `.rubocop_todo.yml`. A cop that is merely present in the gem is not necessarily active: `Enabled: pending` is not active until explicitly enabled. `RSpecRails/HaveHttpStatus` belongs to the separate `rubocop-rspec_rails` extension, which is catalogued for downstream use but is not installed or loaded by this pack.

| # | betterspecs.org rule | Coverage | Existing enforcement | Notes |
|---|---|---|---|---|
| 1 | **Describe methods** — use `.method` for class methods, `#method` for instance methods | lint-enforced | `RSpec/DescribeMethod` checks the second string argument of a top-level `describe` and requires a `.` or `#` prefix; `RSpec/DescribeClass` requires the first top-level target to be a class/module constant or a well-formed constant-name string; `RSpec/DescribedClass` prefers `described_class` over repeating a constant. All three are enabled by the pinned extension defaults. | Scope matters: `DescribeMethod` is not a universal check on every nested description, and `DescribeClass` explicitly permits constant-name strings. |
| 2 | **Use contexts** — start `context` with `when` / `with` / `without` | lint-enforced | `RSpec/ContextWording`, explicitly configured in `.rubocop.yml` with `Prefixes: [when, with, without]`. | This is directly configured in the pack, not merely an upstream default. |
| 3 | **Short description** — under 40 chars; split with `context` | partial | `RSpec/ExampleWording` catches leading `should`, `will`, and repeated `it` wording (plus configured insufficient descriptions). `RSpec/ExampleLength` measures the example body line count; it does **not** enforce a 40-character description limit. | No built-in cop in the pinned extension enforces the 40-character docstring limit. The pack's `RSpec/ExampleLength` cop also has per-file exclusions in `.rubocop_todo.yml`; use review guidance or a separately maintained custom rule for the character limit. |
| 4 | **Single expectation test** — one expectation per isolated example | partial | `RSpec/MultipleExpectations` has `Max: 1` explicitly set in `.rubocop.yml` and ignores examples/groups using `:aggregate_failures` by default. | `.rubocop_todo.yml` excludes many existing spec files from this cop. Do not describe the rule as uniformly enforced across every existing spec until those exclusions are removed. Aggregate failures are the supported exception for multiple assertions proving one outcome; unrelated behaviors should still be split. |
| 5 | **Test all possible cases** — valid, edge, invalid | contract-tested (specific evaluation) | `evals/test-engineering/rspec-request-contract.yml` and `scripts/verify_test_engineering_eval.rb` require both the created and rejected order paths for that evaluation fixture. | This is a concrete request-contract evaluation, not a general proof that every consuming suite covers every edge case. |
| 6 | **Expect vs should syntax** — use `expect`, not `should` | partial | `RSpec/ImplicitExpect` (enabled by default, `EnforcedStyle: is_expected`) aligns the one-line implicit form `should` with `is_expected`; it does not by itself forbid every legacy `object.should` expectation. To forbid the should-based expectation API in a consuming suite, configure RSpec Expectations runtime syntax with `expectations.syntax = :expect`. | The pinned extension has no dedicated cop that disables the entire should-based expectation API. Its implicit-expectation cop covers only the one-line `should` versus `is_expected` form. The not_to/to_not naming choice is a separate matcher-style concern. The pack's own `spec/spec_helper.rb` does not configure the runtime syntax restriction. |
| 7 | **Use subject** — DRY up with `subject` / named `subject(:name)` | lint-enforced | `RSpec/LeadingSubject` and `RSpec/NamedSubject` are enabled in the pack's `.rubocop.yml`; `NamedSubject` uses `EnforcedStyle: always`. | Named subjects improve readability when the subject is referenced; do not use subject to hide unrelated setup. |
| 8 | **Use `let` and `let!`** — avoid `before { @var = ... }`; `let` is lazy+memoized, `let!` forces evaluation | partial | `RSpec/InstanceVariable` (explicitly enabled) rejects instance variables in specs; `RSpec/LetBeforeExamples` only checks that `let` declarations appear before examples; `RSpec/LetSetup` detects unused `let!`; `RSpec/MultipleMemoizedHelpers` limits the number of memoized helpers (default `Max: 5`). `RSpec/LeakyLocalVariable` specifically catches outer local variables captured by examples, but is `pending` in 3.10.2 and is not enabled by this pack. | No active cop decides that an arbitrary `before` hook should become a `let`; that is a behavior/readability decision. The reference explains lazy versus eager evaluation and when `let!` is justified. |
| 9 | **Mock or not to mock** — prefer real behavior; mock at boundaries you own | lint-enforced + pattern | `RSpec/AnyInstance` rejects global any-instance stubbing; `RSpec/VerifiedDoubles` flags named ordinary doubles/spies; `RSpec/MessageSpies` defaults to `have_received`; `RSpec/SubjectStub` rejects stubbing the subject. | `VerifiedDoubles` defaults to `IgnoreNameless: true`, so anonymous doubles are not all rejected. The verifying-doubles pattern supplies the boundary and injection procedure that cops cannot determine. |
| 10 | **Create only the data you need** — minimal `FactoryBot.create_list` size | partial | `RSpec/MultipleMemoizedHelpers` caps the number of `let`/`subject` helpers (default `Max: 5`); `patterns/testing/rspec-factory-traits.md` recommends minimal base factories and persistence only when needed. | No listed cop checks whether a `create_list` size of 3 versus 10 is appropriate. That requires workload and scenario context. |
| 11 | **Use factories, not fixtures** — `FactoryBot.create :user` over `User.create(name: ...)` | procedural | `patterns/testing/rspec-factory-traits.md` documents minimal base factories, named traits, and `build`/`build_stubbed`/ `create` selection. `data/rubocop/plugins.yml` lists `rubocop-factory_bot` as an optional downstream plugin. | The pack does not load `rubocop-factory_bot`, and a pattern is guidance rather than an automatically running cop. Do not impose FactoryBot on a Rails suite that intentionally uses fixtures. |
| 12 | **Easy to read matchers** — use clear matchers and block expectations for side effects | partial | `RSpec/BeEq`, `RSpec/BeNil`, and `RSpec/ExpectActual` are enabled by the pinned extension defaults. `RSpec/ImplicitBlockExpectation` is narrower than its name suggests: it detects implicit block expectations backed by a lambda/Proc subject. `patterns/testing/rspec-job-and-mail-enqueue.md` and the `rspec-request-contract` verifier require block-form job/mail enqueue matchers. | `ImplicitBlockExpectation` does not generally detect every `lambda { ... }` versus `expect { ... }` choice. The evaluation's matcher checks are specific to the enqueue contract. |
| 13 | **Shared examples** — DRY repeated contracts with `it_behaves_like` | procedural + contract-tested | `RSpec/SharedExamples` enforces string-versus-symbol naming style; `patterns/testing/rspec-shared-examples-contract.md` defines when a shared contract is justified; `rspec-request-contract` requires shared examples for its repeated 422 response contract. | The cop does not decide whether sharing is semantically appropriate. The pattern forbids abstraction of unrelated assertions; the evaluation tests one concrete reuse case. |
| 14 | **Test what you see** — request/integration specs over controller specs | procedural + contract-tested | `patterns/testing/rspec-request-spec.md` and `skills/rails-test-engineering/references/rspec.md` prefer request specs for HTTP contracts; the `rspec-request-contract` verifier rejects controller metadata and `assigns(`. Optional `RSpecRails/HaveHttpStatus` can replace direct status comparisons when a consumer loads `rubocop-rspec_rails`. | `rubocop-rspec_rails` is a separate extension; it is not installed or loaded in this pack. A request spec is not automatically the right boundary for every Rails concern. |
| 15 | **Don't use `should`** — present tense, not "should" | lint-enforced (description wording only) | `RSpec/ExampleWording` rejects example descriptions beginning with `should` (and also handles leading `will` and repeated `it`). | This row is about example description wording, not the matcher API. The matcher API's `should` syntax is covered separately by rule #6 and RSpec runtime syntax configuration. |
| 16 | **Automatic tests with guard** — `bundle exec guard` watches files and runs affected specs | out of scope | No pattern, no cop. The pack does not own developer-workflow tooling. | Adopt at the project level if wanted; add a `Guardfile` and document in `README.md`. The pack's `data/test-engineering/tools.yml` documents the canonical runner. |
| 17 | **Faster tests (preloading Rails)** — Zeus / Spin / Spork preload Rails to keep single-spec runs fast | out of scope | No pattern, no cop. The referenced tools (Zeus, Spork) are abandoned; Spring (Rails' default preloader) is the modern equivalent. | Spring is the modern Rails preloader; if your repo has `spring-commands-rspec` in the `Gemfile` `:development` group, you have this. The pack does not own preloader choice. |
| 18 | **Stubbing HTTP requests** — use `webmock` / `vcr` for external HTTP | procedural + optional tools | `skills/rails-test-engineering/references/rspec.md` documents request-boundary stubbing, localhost allowance for system tests, and cassette credential filtering. `data/test-engineering/tools.yml` lists optional `webmock` and `vcr`; `patterns/testing/rspec-verifying-doubles.md` recommends fake transports/recorded responses where those provide a clearer contract. | These strategies are compatible: isolate HTTP at the transport boundary; do not stub an application client when a fake transport or recorded response gives stronger protocol coverage. The pack does not add either dependency to a consumer automatically. |
| 19 | **Useful formatter** — `fuubar` for readable progress output | out of scope | No pattern, no cop. Formatter choice is a developer-experience concern. | Add `gem "fuubar"` to `:development, :test` group and `--format Fuubar` to `.rspec`. The pack does not own formatter choice. |


## Pinned cop status — rubocop-rspec 3.10.2

This matrix is generated as a contract against the installed extension's `config/default.yml`, the pack's `.rubocop.yml`, and `.rubocop_todo.yml`. "Inherited" means the cop is enabled (or pending) by the locked extension default and is not overridden in the pack's root config. "File exclusions" means the cop still exists and is configured, but the todo file exempts listed spec files.

| Cop | Extension default | Pack `.rubocop.yml` | Pack `.rubocop_todo.yml` |
|---|---|---|---|
| `RSpec/AnyInstance` | enabled | explicit | none |
| `RSpec/BeEq` | enabled | inherited | none |
| `RSpec/BeNil` | enabled | inherited | none |
| `RSpec/ContextWording` | enabled | explicit | none |
| `RSpec/DescribeClass` | enabled | inherited | none |
| `RSpec/DescribeMethod` | enabled | inherited | none |
| `RSpec/DescribedClass` | enabled | inherited | none |
| `RSpec/ExampleLength` | enabled | inherited | file exclusions |
| `RSpec/ExampleWording` | enabled | explicit | none |
| `RSpec/ExpectActual` | enabled | inherited | none |
| `RSpec/ImplicitBlockExpectation` | enabled | explicit | none |
| `RSpec/ImplicitExpect` | enabled | inherited | none |
| `RSpec/InstanceVariable` | enabled | explicit | none |
| `RSpec/LeadingSubject` | enabled | explicit | none |
| `RSpec/LeakyLocalVariable` | pending | inherited | none |
| `RSpec/LetBeforeExamples` | enabled | inherited | none |
| `RSpec/LetSetup` | enabled | inherited | none |
| `RSpec/MessageSpies` | enabled | inherited | none |
| `RSpec/MultipleExpectations` | enabled | explicit | file exclusions |
| `RSpec/MultipleMemoizedHelpers` | enabled | inherited | none |
| `RSpec/NamedSubject` | enabled | explicit | none |
| `RSpec/SharedExamples` | enabled | inherited | none |
| `RSpec/SubjectStub` | enabled | inherited | none |
| `RSpec/VerifiedDoubles` | enabled | inherited | none |

The pack's root config explicitly enables/configures the cops marked "explicit"; the other non-pending cops inherit the extension default. The two todo entries are material: `RSpec/ExampleLength` and `RSpec/MultipleExpectations` have per-file exclusions covering many existing specs. The pack therefore does **not** claim those rules are active for every file today.

For consumers who choose to prohibit the legacy should-based expectation API at runtime, use RSpec's supported syntax configuration in the consuming project's RSpec helper:

```ruby
RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
  end
end
```

The pack does not impose that runtime setting on consuming repositories.

`RSpecRails/HaveHttpStatus` is deliberately outside this base-cop matrix. It belongs to `rubocop-rspec_rails`, which appears in `data/rubocop/plugins.yml` as an optional downstream plugin but is not present in this pack's `Gemfile.lock` or `.rubocop.yml`.




## Example

Auditing an RSpec suite against this mapping:

```ruby
# spec/requests/orders_spec.rb — before the audit (betterspecs violations)
require "rails_helper"

RSpec.describe OrdersController, type: :controller do   # bad: controller spec, betterspecs #14
  it "should create an order and return 200" do         # bad: 'should' wording, betterspecs #15
    @order = FactoryBot.create :order                    # bad: @var in spec, betterspecs #8
    allow_any_instance_of(Order).to receive(:save).and_return(true)  # bad: any_instance, betterspecs #9
    post :create, params: { order: { sku: "SKU-1", quantity: 1 } }
    expect(assigns(:order).sku).to eq("SKU-1")           # bad: assigns(), betterspecs #14
    response.should respond_with 200                     # bad: .should, betterspecs #6
  end
end

# --- After audit + applying patterns #14, #6, #8, #9 ---
# (see benchmarks/test-engineering/references/rspec-request-contract/spec/requests/orders_spec.rb
# for the full reference solution)

require "rails_helper"

RSpec.describe "POST /orders", type: :request do        # betterspecs #14: request spec
  let(:headers) { { "ACCEPT" => "application/json" } }  # betterspecs #8: let, not @var

  context "with valid params" do                         # betterspecs #2: 'with' prefix
    let(:params) { { order: { sku: "BOOK-1", quantity: 2 } } }

    it "creates the order" do                             # betterspecs #15: no 'should'
      expect { post orders_path, params: params, headers: headers }
        .to change(Order, :count).by(1)                  # betterspecs #12: block-form matcher
      expect(response).to have_http_status(:created)    # betterspecs #4: one expectation per isolated example
    end
  end
end
```

Runs green with rspec-rails 8.0 on Rails 8.0. After the audit, the pack lint command (`agentic-rails-pack#commands.lint`) with `--only RSpec` should be clean and the eval `rspec-request-contract` should pass all four checks (`functional`, `contract`, `tests`, `scope_control`).

## Failure modes

- Treating betterspecs.org as the canonical source when the repository already follows `rspec.rubystyle.guide`; the two authorities differ on minor points (e.g. shared-examples usage). Pick one canonical source and document it.
- Forcing a cop (e.g. `RSpec/MultipleExpectations: Max: 1`) onto integration specs where betterspecs itself allows multiple expectations; use `rubocop-rspec`'s `RSpec/MultipleExpectations` per-`context` override.
- Loading all 9 RSpec-related plugins (rubocop-rspec, rubocop-rspec_rails, rubocop-capybara, rubocop-factory_bot, rubocop-rspec_screenshot, etc.) without inspecting their `lint_roller` plugin metadata; some don't load cleanly together. See `.rubocop.yml` header comment for the pack's documented reasons.
- Reading betterspecs.org rules out of order — rule #1 (Describe methods) is structural; rule #4 (Single expectation) is behavioral. Fix structural issues before behavioral ones; a refactor that touches both will be hard to review.
- Silently ignoring rules marked **out of scope** (Guard, Spring, fuubar). The audit reports them but doesn't enforce; teams adopting betterspecs.org should make an explicit project-level decision.

## Testing

The registered `rspec-request-contract` evaluation exercises one concrete request-spec contract. Its baseline fixture is intentionally a controller spec with any-instance stubbing and no shared rejection contract; the reference solution uses a request spec, block-form enqueue matchers, and shared 422 examples.

The evaluation verifier checks four dimensions: `functional`, `contract`, `tests`, and `scope_control`. The benchmark campaign runs the fixture and reference in isolated workspaces. The reference must pass all four checks; the starting fixture should fail the request-boundary, response-contract, and scope checks. This is a fixture-specific evaluation, not a claim that the pack continuously lints every consuming repository.

For a consuming repository, inspect the locked `rubocop-rspec` version and effective `RSpec/*` configuration, run the repository's configured RuboCop command on the affected specs, and run the affected RSpec examples. Use `rubocop --show-cops` to distinguish enabled defaults, pending cops, project overrides, and exclusions before treating a mapping as an enforced rule.

## Review checklist

- [ ] The target repository's locked `rubocop-rspec` version is known.
- [ ] Effective `RSpec/*` settings are inspected, including extension defaults and inherited configuration.
- [ ] Per-file and per-cop exclusions are reviewed; do not claim an excluded cop checks those files.
- [ ] `RSpec/ContextWording` prefixes match the repository's chosen wording.
- [ ] The repository explicitly configures expect-only syntax at runtime when that is its policy.
- [ ] Example descriptions avoid leading `should`, future tense, and repeated `it` wording.
- [ ] Instance variables and unnecessary shared state are absent from examples.
- [ ] Let/subject declarations are grouped and their eager/lazy semantics are deliberate.
- [ ] Verifying doubles and any-instance restrictions are applied at the intended boundaries.
- [ ] Shared examples express one repeated contract and expose their inputs explicitly.
- [ ] HTTP contracts use request/integration specs where that is the correct boundary.
- [ ] Enqueue matchers use block form when the assertion is about scheduling side effects.
- [ ] The optional `rubocop-rspec_rails` extension is not assumed to be installed unless it is in the target lockfile and config.
- [ ] Decisions for out-of-scope rules (#16 Guard, #17 Spring, #19 formatter) are documented.

## Related skills

rails-test-engineering,ruby-tdd-refactoring,rubocop
