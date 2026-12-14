# Rails Benchmark Coverage

## Purpose

Iteration 49 extends the controlled benchmark system from the existing Ruby/design/runtime families into the deep Rails evaluation corpus.

The first campaign is intentionally incremental. It does not claim that every Rails evaluation is already measured.

## Current coverage

The Rails corpus contains **29 public evaluation files** covering **273 cases**.

The public campaign now covers all 29 evaluation files. The benchmark-quality audit requires complete Rails campaign coverage, so no public Rails evaluation is treated as unmeasured.

**Current campaign coverage:** 29 evaluations / 273 cases.

## Execution model

The registered Rails fixtures are 27 plain-Ruby boundary models and two bootable Rails applications. Each plain fixture runs a Minitest contract against a Ruby implementation seam. None boots Rails, Active Record, Active Support or a database, so a passing result shows only that the implementation satisfies the boundary contract. It does not show that the code works inside a Rails application.

`active-record-contract` and `authorization-contract` are declared `execution_model: rails_application`. Each boots Rails 8.1.4.1 with sqlite3 under its own `Gemfile` and `Gemfile.lock`: active-record-contract's five claims run against real Active Record, and authorization-contract's four tenant-isolation claims run against a real `documents` table. Their bundles are installed with `ruby bin/rails-fixtures install`, and their controls run only at the rails gate: `RUBY_AGENT_RAILS_FIXTURES=1 ruby test/benchmark_fixture_controls_system_test.rb`. The default `bin/validate` gate does not boot them.

`benchmarks/rails/fixtures.yml` declares `execution_model` for each entry. `scripts/audit_benchmark_quality.rb` rejects a declaration that disagrees with the fixture files, and it requires every `rails_application` fixture to list its `Gemfile`, `Gemfile.lock` and `config` in `support_paths`. The grader restores those paths from the pristine fixture, so an agent cannot change how the application boots.

## Campaign contract

The Rails campaign uses:

- three repetitions;
- paired skills-disabled and skills-enabled runs;
- fresh workspaces;
- the same fixture and verifier for both sides;
- explicit runtime and hidden-case controls;
- deterministic fixture tests;
- independent scope and contract verification.

The benchmark runner remains provider-neutral. Actual model execution requires an external agent adapter.

## Why coverage is incremental

A public evaluation is useful independently of a measured campaign. The repository therefore keeps evaluation registration separate from benchmark registration.

validate_evals.rb verifies that every campaign references valid public evaluations and that every campaign fixture is registered. audit_benchmark_quality.rb reports public evaluations that do not yet belong to a campaign.

This avoids two incorrect extremes:

1. treating every public evaluation as already benchmarked;
2. requiring every evaluation family to reach full fixture coverage in one change.

## Next coverage batches

The remaining Rails benchmark work should prioritize the highest-risk deep framework boundaries next: Authentication, Authorization, Action Cable, Active Storage, Action Mailer/Mailbox, Action View/Text, Active Support/Model, asset/build infrastructure, initialization, Rack/middleware, engines/Railties, encryption/credentials, serialization/Global IDs, operational maintenance, cross-boundary authorization, staff architecture, and repository completeness.

Do not optimize campaign coverage for raw case count alone. Prefer representative fixtures that expose real implementation tradeoffs and have independent behavioral verification.
