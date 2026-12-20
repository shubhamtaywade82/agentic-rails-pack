# Rails Benchmark Coverage

## Purpose

Iteration 49 extends the controlled benchmark system from the existing Ruby/design/runtime families into the deep Rails evaluation corpus.

The first campaign is intentionally incremental. It does not claim that every Rails evaluation is already measured.

## Current coverage

The Rails corpus contains **30 public evaluation files** covering **280 cases**.

The public campaign now covers all 30 evaluation files. The benchmark-quality audit requires complete Rails campaign coverage, so no public Rails evaluation is treated as unmeasured.

**Current campaign coverage:** 30 evaluations / 280 cases.

## Execution model

The registered Rails fixtures are 5 plain-Ruby boundary models (with required `execution_model_justification` metadata) and 25 bootable Rails applications. Each plain fixture runs a Minitest contract against a Ruby implementation seam that intentionally stays decoupled from a running Rails application (`rails-repository-completeness-contract`, `rails-staff-principal-architecture-contract`, `rails-node-backend-seam`, `rails-asset-build-contract`, `rails-application-bootstrap-contract`).

The 25 bootable fixtures — including the 7 Wave 1/foundation contracts (`active-record-contract`, `authorization-contract`, `action-controller-contract`, `associations-contract`, `authentication-contract`, `validations-contract`, `rails-cross-boundary-authorization-security-contract`), the 17 Wave 2 Rails subsystem contracts (`rails-routing-contract`, `rails-encryption-credentials-contract`, `rails-serialization-globalid-contract`, `action-cable-contract`, `action-mailbox-contract`, `action-mailer-contract`, `action-text-contract`, `action-view-contract`, `active-model-contract`, `active-storage-contract`, `active-support-contract`, `rails-engines-railties-contract`, `hotwire-contract`, `i18n-contract`, `rails-initialization-configuration-contract`, `rails-operational-tasks-maintenance-contract`, `rails-rack-middleware-contract`), and the composed multi-domain `production-readiness-contract` — are declared `execution_model: rails_application`. Each boots Rails 8.1.4.1 with sqlite3 under its own `Gemfile` and `Gemfile.lock`. Their bundles are installed with `ruby bin/rails-fixtures install`, and their controls run at the rails gate: `RUBY_AGENT_RAILS_FIXTURES=1 bundle exec rspec spec/benchmark_fixture_controls_system_spec.rb`. The default `bin/validate` gate does not boot them.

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
