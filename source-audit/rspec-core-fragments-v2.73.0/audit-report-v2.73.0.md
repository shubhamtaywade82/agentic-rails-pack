# RSpec Core configuration, expectation and helper audit — v2.73.0

## Scope and outcome

This iteration completed a focused review of all 15 non-spec fragments left in the RSpec Core/Ruby-only lane after the prepared four-source-fence run:

| Fragment class | Count | Ruby fence ordinals |
|---|---:|---|
| Configuration / DSL | 8 | 3, 4, 13, 15, 16, 17, 87, 155 |
| Expectations | 5 | 7, 8, 9, 12, 76 |
| Helpers / matcher | 2 | 10, 80 |
| **Total** | **15** | |

All 15 exact source fences were extracted from the current `RSPEC.md` and passed `ruby -c` under Ruby 3.3.8. Their public RSpec APIs were checked against the RSpec 3.13 Core, Expectations and Mocks references linked in the handbook. This is a source/API review and syntax validation, not execution by RSpec.

## Configuration / DSL findings

- **Fence 3:** metadata-filtered `around(:example)` hook is a supported Core API. Resource cleanup in `ensure` is appropriate, but a cleanup exception may replace the original example failure; the handbook now cross-references §42.9, which covers preserving both errors.
- **Fence 4:** group metadata is inherited by its examples, so the metadata-filtered `before(:example, :external_resource)` scope is valid. The hook body is explicitly a placeholder; consumers must provide setup and cleanup.
- **Fence 13:** `verify_partial_doubles` and `verify_doubled_constant_names` are public RSpec Mocks configuration options. The example now notes that doubled-constant-name verification is intended for a full application suite after production constants have loaded; it can interfere with deliberately isolated specs.
- **Fence 15:** `:external_service` is arbitrary group metadata for selection with `--tag external_service`. It is distinct from the temporary `:focus` metadata used by `filter_run_when_matching`.
- **Fence 16:** `example_status_persistence_file_path` is the documented setting used by `--only-failures` and `--next-failure`. The example now says to keep the generated state file under an ignored `tmp/` path.
- **Fence 17:** the `expect` syntax settings for Expectations and Mocks, partial-double verification and conditional focus filtering are supported. A separate CI/review rule is still needed to reject committed focus markers.
- **Fence 87:** nested `ensure` guarantees `remove` is attempted even when `close` raises. It does not aggregate a setup/example exception with a teardown exception; consumers with failing cleanup APIs must preserve both failures.
- **Fence 155:** `config.order = :random` is a supported setting. Seeds should be recorded for reproduction; random ordering does not prove process or parallel isolation.

## Expectation / matcher findings

- **Fence 7:** `raise_error(ParseError, /unsupported format/)` constrains both exception class and message pattern. `parser` and `ParseError` belong to the host example.
- **Fence 8:** `be_within(delta).of(expected)` is the documented tolerance matcher; `be_between(...).inclusive` is valid and makes inclusive endpoints explicit. Tolerance belongs to the domain contract.
- **Fence 9:** `include` accepts matcher arguments as hash values, and `a_value_within` is the noun-form alias for `be_within`.
- **Fence 12:** the fallback `fetch` stub is declared before the argument-specific `with("item-42")` stub, matching RSpec Mocks guidance. Chained `and_yield` calls yield multiple times; `.once` constrains the publisher expectation to exactly one call.
- **Fence 76:** valid expectation fragment, not a self-contained example; the containing example must define `calculator`, `items`, and `expected_total`.
- **Fence 10:** `RSpec::Matchers.define`, `match`, and `failure_message` are supported custom-matcher DSL calls. The matcher body depends on the host policy object's `accepts?` contract.

## Helper update: fence 80

The previous `wait_until(timeout: 2)` helper used `Thread.pass` in a tight polling loop, accepted invalid timeout values, and raised an untyped `RuntimeError`. The updated snippet:

1. Requires the standard-library `timeout` component explicitly.
2. Accepts a finite, non-negative timeout and finite, positive polling interval; invalid values raise `ArgumentError`.
3. Uses `Process::CLOCK_MONOTONIC` for the deadline.
4. Sleeps for the smaller of the configured poll interval and remaining time instead of busy-yielding continuously.
5. Raises `Timeout::Error` when the condition is still false at the deadline.

### RED/GREEN evidence

The probe was written against the new contract before replacing the old helper.

- **RED, old helper:** 4 runs, 2 assertions, 2 failures, 2 errors. The old keyword signature rejected `interval`; invalid interval/timeout inputs also did not satisfy the required argument contract.
- **GREEN, updated helper:** 4 runs, 12 assertions, 0 failures, 0 errors, 0 skips.
- The GREEN suite passed three consecutive runs with Ruby 3.3.8 and Minitest 5.20.0.

This probe validates the plain-Ruby helper only. It does not run RSpec or verify RSpec hooks/matchers.

## RSpec runtime gate

The pinned standalone Core bundle was checked again:

- `verify-rspec-core-bundle.rb` passes and confirms `rspec` 3.13.2, Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, Support 3.13.8 and `diff-lcs` 1.6.2.
- The prepared runner reaches `bundle check` and reports all six packages missing; it exits with code 2 before invoking RSpec.
- The runner's recorded attempt is `rspec-runtime-attempt.txt`.
- DNS lookups for `rubygems.org`, `index.rubygems.org`, `github.com` and `codeload.github.com` return no addresses in the current environment.

Current handbook RSpec runtime remains **0/161**. Do not count the Minitest helper probe, syntax checks, source/API review, or synthetic result-verifier tests as RSpec execution.

## Remaining Core work

The RSpec Core/Ruby-only lane still contains 33 fences in total. The prepared first batch uses source fences 77, 83, 156 and 157 and represents five expected RSpec examples, but remains unexecuted. This review completes all 15 non-spec fragments (8 configuration/DSL, 5 expectations, 2 helpers) outside that prepared batch. The only remaining Core source candidates are 14 spec blocks that depend on actual consuming application/package classes, interfaces, fixtures or local gems:

`1, 2, 11, 44, 46, 49, 72, 74, 89, 138, 139, 140, 159, 160`.

Do not invent replacement domain objects. Execute these specs against their actual consumers when a dependency-enabled runtime and source package/application are available.

## Official API references checked

- RSpec Core 3.13 Configuration API: https://rspec.info/documentation/3.13/rspec-core/RSpec/Core/Configuration
- RSpec Core 3.13 hook filtering: https://rspec.info/features/3-13/rspec-core/hooks/filtering/
- RSpec Core 3.13 only-failures: https://rspec.info/features/3-13/rspec-core/command-line/only-failures/
- RSpec Mocks 3.13 Configuration API: https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/Configuration.html
- RSpec Mocks 3.13 MessageExpectation API: https://rspec.info/documentation/3.13/rspec-mocks/RSpec/Mocks/MessageExpectation.html
- RSpec Expectations 3.13 built-in matchers: https://rspec.info/features/3-13/rspec-expectations/built-in-matchers/
- RSpec Expectations 3.13 composing matchers: https://rspec.info/features/3-13/rspec-expectations/composing-matchers/
- RSpec Expectations 3.13 custom matchers: https://rspec.info/features/3-13/rspec-expectations/custom-matchers/define-matcher/
