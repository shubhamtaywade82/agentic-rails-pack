# RuboCop Style Guide Configuration

This repository now ships a root `.rubocop.yml` intended to make the Ruby and Rails style-guide stack executable by AI coding assistants.

## Source guides

- Ruby Style Guide: https://rubystyle.guide/
- Rails Style Guide: https://rails.rubystyle.guide/

The Ruby guide explicitly states that RuboCop is a static analyzer and formatter based on the guide. The Rails guide states that `rubocop-rails` is based on the Rails style guide.

## Configuration policy

### Ruby

The configuration enables the core RuboCop rules with `AllCops/NewCops: enable`, targets Ruby 3.3, uses two-space indentation, and adopts a 100-character line limit. The Ruby Style Guide recommends two spaces and an 80-character limit, while allowing teams to raise the limit to 100 or 120 by agreement.

The guide also permits either single-quoted or double-quoted string styles when applied consistently; this repository selects double quotes (`Style/StringLiterals: EnforcedStyle: double_quotes`), and every Ruby file here follows it.

### Rails

`rubocop-rails` is not loaded by this repository's root config, because this pack contains no Rails application code and Rails cops would only produce false positives. For a consuming Rails application, load it through the modern plugin API; its Rails cops cover Rails-specific best practices, and the Rails version should come from that application's lockfile or an explicit `AllCops/TargetRailsVersion`. See `docs/RUBOCOP_REFERENCE_CONFIG.md` for the standardized target-application configuration.

The Rails style guide covers controller boundaries, model design, validations/scopes, persistence, migrations, and Active Support conventions. Examples include minimizing controller-to-view instance variables, keeping controller actions focused, and using database-enforced defaults where appropriate.

## Plugin loading

This repository's root config deliberately loads only four plugins, selected on applicability rather than completeness:

- rubocop-performance
- rubocop-minitest
- rubocop-rspec
- rubocop-thread_safety

The full catalog below is **not** an installation list. Loading all of it into this repository was tried and failed: several extensions are not lint_roller plugins and did not load, `cookstyle` replaces RuboCop's default configuration with Chef's, `rubocop-changed` narrows execution to the diff, and plugins for frameworks this pack does not use (Rails, Sequel, Capybara, FactoryBot, I18n, Sorbet, GraphQL, SketchUp) produced only false positives. See the header of `.rubocop.yml` and the selection rules in `data/rubocop/plugins.yml`.

RuboCop recommends the plugin system for compatible extensions starting with 1.72; older extensions may still require legacy loading. For a standardized configuration aimed at a target Rails application, use `data/rubocop/reference-config.yml` and `docs/RUBOCOP_REFERENCE_CONFIG.md`.

### Official

- rubocop-performance
- rubocop-rails
- rubocop-rspec
- rubocop-minitest
- rubocop-rake
- rubocop-sequel
- rubocop-thread_safety
- rubocop-capybara
- rubocop-factory_bot
- rubocop-rspec_rails
- rubocop-i18n

### Third-party

- rubocop-require_tools
- cookstyle
- rubocop-packaging
- rubocop-sorbet
- rubocop-graphql
- rubocop-changed
- rubocop-sketchup
- rubocop-exception_messages
- rubocop-spellcheck
- rubocop-guardrails

## Agent usage

Agents should not treat the catalog as evidence that every plugin is applicable. The root config loads a narrow applicable set; repository dependency inspection determines which additional plugins, if any, a target application should add.

Recommended sequence:

```text
inspect Gemfile/Gemfile.lock
        ↓
inspect .rubocop.yml
        ↓
identify applicable plugin/framework cops
        ↓
bundle exec rubocop --show-cops
        ↓
run focused lint on changed files
        ↓
fix smallest justified issues
        ↓
run tests
        ↓
run full RuboCop
        ↓
review autocorrect diff
```

## Rails version

For Rails projects, set `AllCops/TargetRailsVersion` only when the version cannot be reliably inferred from the application's lockfile, or when the repository intentionally targets a specific Rails version. `rubocop-rails` documents this behavior and the accepted version format.

## Important boundary

Style-guide compliance is not an architecture mandate. A cop finding must still be interpreted against the task contract, repository conventions, runtime version, and existing architecture. The Ruby Style Guide itself emphasizes project consistency and says guidelines can be ignored when they would reduce readability or break compatibility.