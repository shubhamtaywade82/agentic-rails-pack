# RuboCop Plugin Catalog

This repository incorporates the current plugin taxonomy published by RuboCop.

Source:
https://docs.rubocop.org/rubocop/latest/plugins.html

The documentation page cited here lists 11 official plugins and 10 third-party plugins (this repository's Gemfile.lock pins RuboCop 1.91); the live latest page may catalogue newer extensions.

## Loading model

RuboCop 1.72 introduced the plugin system based on lint_roller. RuboCop recommends the plugin API for extensions that support it. Older extensions may still use the legacy require mechanism.

Preferred:

```yaml
plugins:
  - rubocop-performance
  - rubocop-rails
```

Legacy compatibility:

```yaml
require:
  - rubocop-extension
```

The AI agent must inspect the installed extension version before changing require to plugins.

## Core

| Gem | Role |
|---|---|
| rubocop | Ruby language style, linting, metrics, and static analysis |

## Official plugins

| Plugin | Scope | Activate when |
|---|---|---|
| rubocop-performance | Performance optimization | performance-sensitive Ruby or optimization review |
| rubocop-rails | Rails-specific analysis | Rails application |
| rubocop-rspec | RSpec-specific analysis | RSpec |
| rubocop-minitest | Minitest-specific analysis | Minitest/Test::Unit |
| rubocop-rake | Rake-specific analysis | Rake tasks/Rakefiles |
| rubocop-sequel | Sequel-specific analysis | Sequel |
| rubocop-thread_safety | Thread-safety analysis | threaded/concurrent Ruby |
| rubocop-capybara | Capybara-specific analysis | Capybara |
| rubocop-factory_bot | factory_bot-specific analysis | factory_bot |
| rubocop-rspec_rails | RSpec Rails-specific analysis | Rails + RSpec |
| rubocop-i18n | i18n wrapper-function analysis | i18n/gettext/rails-i18n usage |

## Third-party plugins

| Plugin | Scope | Activate when |
|---|---|---|
| rubocop-require_tools | Missing require dynamic analysis | require/load/autoload boundary review |
| cookstyle | Chef Infra Cookbook cops/config | Chef Infra cookbooks |
| rubocop-packaging | Packaging/downstream compatibility | distributable packages/downstream compatibility |
| rubocop-sorbet | Sorbet-specific analysis | Sorbet/typed Ruby |
| rubocop-graphql | GraphQL-specific analysis | GraphQL |
| rubocop-changed | Changed-files-only analysis | CI optimization for diffs |
| rubocop-sketchup | SketchUp Ruby API analysis | SketchUp extension code |
| rubocop-exception_messages | Exception message style (casing, punctuation) | projects enforcing raised exception-message conventions (conditional) |
| rubocop-spellcheck | Offline spell-checking for comments, strings, docs | projects wanting Ruby/doc spell-checking without system dictionaries (conditional) |
| rubocop-guardrails | Opinionated Rails golden-path cops | Rails projects explicitly adopting its convention set (conditional) |

## Selection rules

The plugin catalog is not an installation list.

The agent should:
1. inspect Gemfile, Gemfile.lock, source files, and existing RuboCop configuration;
2. identify frameworks/libraries actually present;
3. select only applicable plugins;
4. verify plugin/version compatibility;
5. load compatible extensions using the modern plugin API;
6. use legacy require only where necessary;
7. run focused checks before broad linting;
8. interpret findings against repository conventions and runtime contracts.

### Common stacks

```text
Ruby                         -> rubocop + rubocop-performance
Rails                        -> + rubocop-rails
Rails + RSpec                -> + rubocop-rspec + rubocop-rspec_rails
Rails + Minitest             -> + rubocop-minitest
Rails + factory_bot          -> + rubocop-factory_bot
Rails + Capybara             -> + rubocop-capybara
Rake-heavy project           -> + rubocop-rake
Sequel project               -> + rubocop-sequel
Concurrent/threaded project  -> + rubocop-thread_safety
GraphQL project              -> + rubocop-graphql
Sorbet project               -> + rubocop-sorbet
Chef cookbook                -> cookstyle
```

Do not enable all plugins simply because they are catalogued.

## Pack-level baseline guard

The repository's own `.rubocop_todo.yml` is a legacy-offense baseline, not a plugin-selection mechanism. The pack-specific `.github/workflows/validate.yml` invokes `scripts/audit_rubocop_todo_ratchet.rb` against the pull-request or push base commit. The audit rejects every added non-comment YAML configuration line, including one-for-one replacements that would leave the file's line count unchanged. Comment-only explanations are allowed; removing existing exclusions is allowed.

This guard applies to this pack's baseline. Downstream Rails applications should use the `rails-quality-gate` contract and adapt its gate script to their own repository rather than copying this pack-specific path.

## Standardized target-application configuration

`data/rubocop/reference-config.yml` is a version-parameterized `.rubocop.yml` template for a target Rails application: core plus rubocop-rails and rubocop-rspec by default, with the optional plugins kept as commented, applicability-gated blocks. `docs/RUBOCOP_REFERENCE_CONFIG.md` documents the substitution procedure, the version-gate decision table, and the Gemfile/CI/bin-lint companions. It is template data, not a config this repository loads.

## Important distinction

RuboCop plugins extend static analysis; they do not replace the repository's architecture skills.

```text
RuboCop finding
      ↓
inspect code + contract
      ↓
select domain/Rails skill
      ↓
apply smallest fix
      ↓
test
      ↓
rerun RuboCop
```

A cop finding is therefore an input to reasoning, not an automatic architecture decision.