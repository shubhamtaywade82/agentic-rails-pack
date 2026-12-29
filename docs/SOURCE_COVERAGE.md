# Source Coverage Map

This document records how the uploaded learning material is converted into operational agent skills.

The repository intentionally synthesizes concepts rather than reproducing source text.

## The Ruby Workshop

| Source area | Agent coverage |
|---|---|
| Writing and running Ruby programs | ruby-core |
| Ruby runtime/toolchain installation, RubyGems, Bundler, executable provenance | ruby-toolchain |
| Ruby data types and operations | ruby-core, ruby-data-types, ruby-collections |
| Program flow | ruby-control-flow, ruby-boolean-logic |
| Ruby methods | ruby-method-design, ruby-api-design |
| Object-oriented programming | ruby-oop, ruby-poro, ruby-object-composition |
| Modules and mixins | ruby-modules-mixins |
| RubyGems, files, CSV and service classes | ruby-gems-io-services, ruby-service-objects |
| Ruby gem authoring, gemspec, packaging, isolated install and release boundaries | ruby-gem-development, ruby-gems-io-services |
| Debugging | ruby-debugging |
| Metaprogramming/reflection | ruby-metaprogramming, metaprogramming-boundary |
| Blocks/Procs/lambdas | ruby-blocks-procs-lambdas |
| Enumerable and collection design | ruby-enumerables, ruby-collections |
| HTTP/client integration | ruby-gems-io-services, external-api-client, ruby-dependency-injection |
| Rails application creation with `rails new`, application archetypes, database/frontend/build choices, templates and skip options | rails-application-bootstrap |
| Rails MVC/application anatomy | rails-architecture |
| Rails routes/controllers/views/forms | rails-routing, rails-action-controller, rails-action-view |
| Deep Active Record Relation and lifecycle boundary | rails-active-record, rails-associations, rails-validations, rails-database-engineering, rails-performance |
| Deep Active Record association lifecycle boundary | rails-associations, rails-active-record, rails-database-engineering, rails-validations, rails-security, rails-performance |
| Deep Action Controller request/response boundary | rails-action-controller, rails-security, rails-observability, rails-caching, rails-test-engineering |
| Models, migrations, Active Record and console | rails-active-record |  
| Authentication | rails-authentication |
| Associations | rails-associations |
| Validations | rails-validations |
| Deep Rails validation lifecycle, contexts, errors, custom validators, uniqueness/database enforcement, bypass paths, and testing | rails-validations, rails-active-record, rails-active-model, rails-database-engineering, rails-associations, rails-api-integration, rails-i18n, rails-security, rails-test-engineering |
| Scaffolding | rails-generators, scaffold-lifecycle |
| Hosting/deployment activity | rails-release-engineering |  

## The Well-Grounded Rubyist

| Source area | Agent coverage |
|---|---|
| Ruby execution, syntax, loading, IRB and tooling | ruby-core, ruby-toolchain, ruby-runtime-compatibility, ruby-gems-io-services, ruby-debugging |
| Objects, dispatch, references, arguments, returns, `self`, scope and visibility | ruby-core, ruby-method-design, ruby-api-design, ruby-oop |
| Classes, instance state, inheritance, modules, mixins and method lookup | ruby-oop, ruby-poro, ruby-domain-modeling, ruby-modules-mixins, ruby-metaprogramming |
| Conditionals, iteration, blocks and exceptions | ruby-control-flow, ruby-boolean-logic, ruby-blocks-procs-lambdas, ruby-debugging |
| Built-in objects, conversions, strings, symbols, numerics, dates and equality | ruby-data-types, ruby-core |
| Arrays, hashes, ranges, sets, Enumerable, Enumerator and lazy iteration | ruby-collections, ruby-enumerables |
| Regular expressions, files, IO, directories and standard library | ruby-data-types, ruby-gems-io-services |
| Singleton classes, refinements, hooks, Procs/lambdas, threads and subprocesses | ruby-metaprogramming, ruby-blocks-procs-lambdas, ruby-concurrency, ruby-debugging |
| Version caveat | The 2nd edition targets Ruby 2.1. Treat it as a conceptual source; check project constraints and current Ruby docs for version-sensitive behavior. |

## Clean Ruby

| Source area | Agent coverage |
|---|---|
| Qualities of clean code | ruby-clean-code |
| Naming | ruby-clean-code |
| Quality methods | ruby-method-design, ruby-clean-code, ruby-api-design |
| Boolean logic | ruby-boolean-logic, ruby-clean-code |
| Classes | ruby-oop, ruby-poro, ruby-object-composition |
| Refactoring | ruby-clean-code, ruby-tdd-refactoring |
| Test-driven development | ruby-tdd-refactoring |

## Practical Object-Oriented Design

| Source area | Agent coverage |
|---|---|
| Responsibilities and public interfaces | ruby-oop, ruby-api-design |
| Dependencies and composition | ruby-dependency-injection, ruby-object-composition |
| Law of Demeter, inheritance and hook methods | ruby-oop |
| Duck types and role modules | ruby-object-composition, ruby-modules-mixins |
| Message, role and inherited-contract tests | ruby-tdd-refactoring |

## Learn Rails 6

The uploaded Learn Rails 6 book adds practical Rails workflow and Ruby language material. The repository uses it to deepen existing skills and add focused gaps rather than cloning chapters.

| Source area | Agent coverage |
|---|---|
| Rails application anatomy and MVC lifecycle | rails-architecture, request-flow |
| RESTful resources and CRUD | rails-routing, rails-action-controller, rest-resource |
| Strong parameters and controller boundary | rails-action-controller, request-flow |
| before_action filters | rails-action-controller, rails-authentication |
| Service objects | ruby-service-objects, ruby-api-design, application-service, service-object |
| Request-level testing | rails-test-engineering, ruby-tdd-refactoring |
| Blocks, Proc and lambda semantics | ruby-blocks-procs-lambdas |
| Enumerable and collection choices | ruby-enumerables, ruby-collections |
| Public method/API contracts | ruby-api-design, ruby-method-design |
| Boolean/truthiness decisions | ruby-boolean-logic, ruby-control-flow |
| External HTTP client boundary | ruby-gems-io-services, external-api-client, adapter |
| Ruby gem boundary | ruby-gems-io-services, ruby-gem |
| Metaprogramming safety | ruby-metaprogramming, metaprogramming-boundary |
| Scaffold cleanup | rails-generators, scaffold-lifecycle |

The book-derived benchmark family is evals/ruby-workshop and benchmarks/ruby-workshop.

## Modern Front-End Development for Rails

| Source area | Agent coverage |
|---|---|
| Client-side Rails setup and frontend architecture | rails-application-bootstrap, rails-asset-build-engineering |
| Turbo Drive, Frames, Streams, Stimulus and UI state | rails-hotwire, rails-action-view |
| React integration and the Rails/client contract | rails-react-integration; React internals remain in react-agent-skills |
| CSS/JavaScript bundling, TypeScript, Propshaft and import maps | rails-asset-build-engineering, rails-react-integration |
| Forms, AJAX/server communication and validation feedback | rails-hotwire, rails-react-integration, rails-api-integration, rails-validations |
| Action Cable integration with Turbo, Stimulus and React | rails-action-cable, rails-hotwire, rails-react-integration |
| React reducers/context/Redux and advanced TypeScript | Rails/client boundary: rails-react-integration; client internals: react-agent-skills |
| Cypress and end-to-end testing | rails-test-engineering and the appropriate frontend skills |
| Version caveat | The 2nd edition is Rails 7-era and discusses React 17. Use architecture comparisons, but check current Rails guides, installed package versions, asset configuration, and test setup before applying commands or APIs. |

## Additional uploaded source set — Clean Ruby, design patterns, refactoring, and Active Record

This section maps the additional source material supplied for the Agentic AI Coding Master Knowledge Base into the existing pack. It extends the provenance map; it does not create a second set of operational rules. The owning skill, pattern, router, and evaluation contracts remain authoritative.

### Clean Ruby and object design

| Source | Concepts supported | Existing owner |
|---|---|---|
| *Clean Ruby* (Carleton DiLeo, 2019) | naming, readable methods, parameter/return contracts, boolean logic, focused classes, TDD, incremental refactoring | `ruby-clean-code`, `ruby-method-design`, `ruby-boolean-logic`, `ruby-tdd-refactoring` |
| *Practical Object-Oriented Design* (Sandi Metz, 2nd ed., 2019) | responsibility assignment, dependencies, public messages, duck typing, roles, inheritance, composition, cost-effective tests | `ruby-oop`, `ruby-dependency-injection`, `ruby-object-composition`, `ruby-api-design`, `ruby-tdd-refactoring` |
| *Design Patterns in Ruby* (uploaded PDF) | pattern selection, collaboration, role-based behavior, object creation, structural and behavioral composition | Existing `patterns/ruby-design/` catalog and the relevant Ruby design skills |
| *Dive Into Design Patterns* (Alexander Shvets, 2019; uploaded archive + `design-patterns-en` Ruby examples) | creational, structural, and behavioral pattern families; trade-offs and applicability (`design-patterns-en/Ruby/src/` verified: 22 GoF patterns, 28 `.rb` source files, 5 `real_world` examples, no `interpreter`) | Existing pattern catalog and `ruby-design-pattern`; only patterns with an explicit Ruby/Rails implementation contract should be added to the pack catalog |
| *Dive Into Refactoring* (Alexander Shvets, 2019; Java examples) | code-smell recognition, composing methods, moving responsibilities, conditional simplification, safe refactoring sequences | `ruby-clean-code`, `ruby-tdd-refactoring`, `ruby-oop`; source language is Java, so adapt concepts rather than copying syntax |
| *Ruby - Code Reasoning & Benchmark* (uploaded PDF) | specification interpretation, algorithmic correctness, edge cases, complexity constraints, performance reasoning and code evaluation | Existing algorithm skills, `ruby-tdd-refactoring`, evaluation fixtures/verifiers; treat assessment-specific criteria as such, not universal Rails rules |

### Design-pattern families and destination

The pack already contains concrete Ruby pattern implementations under `patterns/ruby-design/`, including adapter, application-service, builder, command-object, composition-over-inheritance, decorator, dependency-injection, facade, factory, null-object, policy-object, repository, service-composition, service-object, specification, state-object, strategy-object, and value-object. The uploaded pattern sources are therefore used to audit coverage and improve selection guidance, not to duplicate the catalog.

Use this decision flow:

1. Identify the change pressure (variation, construction, integration, state, responsibility, or collaboration).
2. Check whether an existing repository pattern or framework primitive already solves it.
3. Select a pattern only when its trade-off reduces coupling or clarifies a stable boundary.
4. Keep the smallest public interface and test the caller-visible contract.
5. Reject pattern introduction when one cohesive method or existing object is clearer.

The pattern names alone are not source evidence that every pattern is appropriate for every Ruby/Rails codebase.

### Refactoring source mapping

| Refactoring topic from *Dive Into Refactoring* | Existing owner / treatment |
|---|---|
| Long method, extract/inline method, extracted expression, temporary-variable simplification | `ruby-clean-code`, `ruby-tdd-refactoring` |
| Large class, extract/inline class, move method/field | `ruby-oop`, `ruby-clean-code` |
| Primitive obsession, data clumps, parameter objects | `ruby-oop`, `ruby-api-design`, relevant value-object pattern |
| Switch statements and type-code conditionals | `ruby-boolean-logic`, `ruby-object-composition`, strategy/state patterns when earned |
| Duplicate code, divergent change, shotgun surgery | `ruby-clean-code`, `ruby-tdd-refactoring`, responsibility-focused design skills |
| Feature envy, message chains, inappropriate intimacy, middle man | `ruby-oop`, `ruby-api-design`, `ruby-object-composition` |
| Dead code, lazy classes, speculative generality | `ruby-clean-code`, `stack-minimality` |
| Characterization, safe incremental changes, algorithm substitution | `ruby-tdd-refactoring` and its test-quality reference |

The Java edition is useful for identifying smells and refactoring moves. Ruby implementation must follow current Ruby semantics, repository conventions, and the pack's test-first change contract.

### Active Record source mapping

| Source | Concepts supported | Existing owner |
|---|---|---|
| *Pro Active Record: Databases with Ruby and Rails* (2007) | historical Active Record model/association/persistence/query concepts | `rails-active-record`, `rails-associations`, `rails-database-engineering`, `rails-validations`, `rails-test-engineering` |
| *Learn Rails 6* (Adam Notodikromo, 2021) | historical Rails MVC, routes/controllers, models, persistence, forms, application workflow | Existing Rails architecture, routing, controller, Active Record and test-engineering skills |

The 2007 book and Rails 6 book are historical references. Resolve Ruby/Rails versions from the consuming repository and verify callbacks, association behavior, query APIs, migrations, and framework semantics against the installed Rails version and current official Rails documentation before acting.

### Testing and evaluation boundary

The pack's framework-specific references are the operational test owners:

- `docs/testing/RSPEC.md` for RSpec syntax, expectations, mocks, RSpec Rails and testing integrations.
- `docs/testing/MINITEST.md` for Minitest syntax, assertions, lifecycle, doubles and Rails integration.
- `skills/rails-test-engineering/SKILL.md` for selecting the repository's existing test runner and the correct test boundary.
- `skills/ruby-tdd-refactoring/SKILL.md` and `skills/ruby-tdd-refactoring/references/test-quality.md` for characterization, behavior contracts, avoiding tautological tests, and boundary-aware doubles.

Do not add a second testing framework just because both handbooks exist. Benchmark criteria must be graded by independent verifiers and must not be weakened by the implementation being evaluated.

*Effective Testing with RSpec 3* is **deferred** pending inspection of the primary-source PDF against `docs/testing/RSPEC.md`; no chapter coverage is claimed until that audit completes.

## Design-pattern layer

The repository now separates design knowledge into:

- **skills**: when/why to choose an architectural or implementation approach
- **patterns**: concrete implementation shapes
- **router**: task-shape selection and composition
- **evaluations**: executable evidence that an agent can apply the guidance

The design skills now include ruby-design-pattern as the selection and restraint layer alongside ruby-poro, ruby-service-objects, ruby-domain-modeling, ruby-dependency-injection, and ruby-object-composition.

The ruby-design-pattern skill maps the 22 GoF patterns described in Alexander Shvets, *Dive Into Design Patterns* (2019), to the existing Ruby/Rails catalogue and to Ruby/Rails-native mechanisms. It deliberately distinguishes a concept-level GoF pattern from a repository implementation pattern; it does not add 22 duplicate implementation documents.

The design-pattern catalogue continues to own concrete implementation shapes: service/application objects, commands, strategies, policies, adapters, dependency injection, null objects, factories, builders, decorators, facades, repositories, specifications, state objects, presenters, and existing Rails and algorithm patterns. The skill owns the decision process: identify the problem and variation axis, inspect existing mechanisms, select the smallest suitable design, and reject unnecessary patterns.

The source book directly supports the 22-pattern taxonomy, design principles, SOLID, OOP relationships, and pattern trade-offs. Ruby/Rails examples, framework mappings, testing procedures, and the no-pattern decision policy are repository synthesis/adaptation, not claims that the book prescribes Rails architecture.

## Allerin training / assessment material

The assessment should be treated as an evaluation corpus.

Observed task families include:

- selection sort and recursive selection sort
- smallest missing number in a sorted array
- shopping cart domain behavior
- triplet sum with the stated O(n^2) / O(1) target
- majority element
- distinct elements from duplicates
- power-of-two detection with bitwise logic
- Chocolate Feast
- object-oriented design expectations across the programs

Do not turn these prompts into source-text skills. Turn them into testable evaluation cases that measure:

- functional correctness
- edge-case handling
- complexity adherence
- object-oriented design
- readability
- test quality

### Planning and review material

The corpus also carries planning and review artifacts (W5H interrogation, feature/change/bug-fix implementation plans, order of execution, a regression matrix, self review, a 30-point review checklist). None of those terms appear literally in this repository; the table below maps each to the skill that owns the equivalent responsibility. These are analogues by responsibility, not term matches.

| Corpus concept | Owning skill | Coverage |
|---|---|---|
| W5H interrogation of a task (who/what/when/where/why/how) | `planning-interview` asks the questions in rounds over a design tree; `planning-wayfinder` names the destination and charts the decisions between here and there | analogue — neither skill uses the term "W5H" |
| Feature / change / bug-fix implementation plan | `planning-spec` synthesizes the decisions the conversation and repository already establish | analogue |
| Order of execution and task splitting | `planning-tickets` cuts vertical slices, declares blocking edges, and keeps the startable frontier computable | analogue |
| Regression matrix | `planning-spec` decision 5, *Name the regression surface*, plus its checklist item for uncovered dependents | analogue with a literal rule |
| Self review | `change-review` reports the Standards and Spec axes separately | analogue — "self review" is not named |
| 30-point review checklist | `change-review`, `stack-minimality-review`, and `rubocop` | partial — decomposed across three executable gates rather than one list |

A gap in this table means the corpus concept has no owning skill yet, not that a new skill is warranted. Route it first; create a skill only if the responsibility is a distinct routing boundary.

### Coding standards material

The corpus also carries coding-standard rules and mentor feedback. Each row maps a rule to the cop that enforces it; every cop name below was verified against rubocop 1.91 (installed) or the rubocop-rails master tree. `Metrics/MethodLength` defaults to `Max: 10`, which matches the corpus's "less than 10 lines" directly.

| Corpus rule | Enforcing cop |
|---|---|
| Methods under 10 lines | `Metrics/MethodLength` (default `Max: 10`) |
| No method with more than 2 arguments | `Metrics/ParameterLists` with `Max: 2` |
| Line under 100 columns | `Layout/LineLength` |
| No explicit `return` on the last line | `Style/RedundantReturn` |
| `case`/`when` instead of long `if` chains | `Style/CaseLikeIf` |
| No `for`; use `each` with a block | `Style/For` |
| Avoid negative conditions; prefer `unless` | `Style/NegatedIf`, `Style/Not` |
| Class variables used strategically | `Style/ClassVars` |
| Discourage global variables | `Style/GlobalVars` |
| Be specific about what is rescued | `Style/RescueStandardError` (`EnforcedStyle: explicit`), `Lint/SuppressedException`, `Style/RescueModifier` |
| Place methods under `private`/`protected` | `Lint/UselessAccessModifier` |
| Attribute accessors used appropriately | `Style/TrivialAccessors` |
| DRY validations | `Rails/Validation` |
| Static text lives in `en.yml` | `Rails/I18nLocaleTexts` |
| File name matches the class/module defined in it | `Naming/FileName` |
| Class/module name is a noun phrase | `Naming/ClassAndModuleCamelCase` |
| Method name is a verb | `Naming/MethodName` |
| Predicate methods use the `?` suffix | `Naming/PredicateMethod`, `Naming/PredicatePrefix` |
| Names reveal intent | not enforceable — see below |

Two naming cop names that appear in derived material **do not exist** and must not be introduced: `Naming/ClassName` (the shipped cop is `Naming/ClassAndModuleCamelCase`) and `Naming/PredicateName` (retired in favour of `Naming/PredicateMethod` and `Naming/PredicatePrefix`). A third, `RSpec/Rails/HaveHttpStatus`, has the wrong department — the shipped cop is `RSpecRails/HaveHttpStatus`, because `rubocop-rspec_rails` names its department `RSpecRails`.

Four corpus rules have no cop and stay with review skills: intention-revealing semantic naming (`ruby-clean-code`), business logic placement across MVC boundaries (`rails-architecture`), exceptions used as control flow rather than for inevitable failure (`rails-architecture`), and the quality of W5H/YARD documentation (`change-review`). A cop can require that a comment exists; it cannot grade the comment.

### Scaffolding scope decision

Derived material has repeatedly proposed building the corpus prose scaffolding inside this repository: a numbered `docs/01-ruby-fundamentals/…` tree, `.agent/AGENT_CONTEXT.md` and `.cursorrules`, a `agentic-rails-pack.gemspec` with `lib/`, `spec/`, `templates/`, a `Rakefile` and `.yardopts`, plus `lint`, `test` and `docs` GitHub workflows. **This was considered and rejected, and it remains rejected.** The proposal is recorded here so it is not re-litigated each time the same material arrives.

- `docs/` already holds the unnumbered coverage documents that the sections above and `audit_release_readiness` index by name. A second numbered tree would compete with them and orphan those references.
- This repository is published as a skill pack, not a gem: it has no `gemspec`, `Rakefile` or `.yardopts`. Its gate is `bin/validate` and the RSpec suite under `spec/`, so the proposed `lint.yml`, `test.yml` and `docs.yml` would duplicate checks that already run.
- `.rubocop.yml` stays at this pack's four plugins on applicability grounds. Target-application rules belong in `data/rubocop/reference-config.yml`, not in an overwrite of this repository's config.
- A generated `AGENT_CONTEXT.md` produced by a `sync-docs-to-agent-context.sh` script duplicates `AGENTS.md` and introduces exactly the documentation drift it claims to prevent.

The corpus *content* is not rejected. W5H, the IP sections, the regression matrix and self review are mapped in *Planning and review material*, and the coding rules in *Coding standards material* above.

## External skill pack: addyosmani/agent-skills

Twenty-five generic workflow skills from [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) are installed at `~/.agents/skills/` and are available to an agent working here. None is registered in `skill-manifest.yml` and none participates in this repository's routing; they are reconciled below so their relationship to the ninety-six skills this repository owns is recorded rather than re-derived each session.

The pack is generic — it knows nothing of Rails, of Ruby, or of this repository's contract — so most entries map to a skill here that owns the same responsibility with more domain behind it. Coverage uses the vocabulary from *Coverage states* below, with **absent** added for a responsibility that has no equivalent here and no proposal to build one, and **conflict** for a pack directive this repository's contract overrides.

| Pack skill | Owning skill or mechanism here | Coverage |
|---|---|---|
| `using-agent-skills` | `agent-workflow` — discover skills, manage context, select patterns, implement, test, review, simplify, verify | covered |
| `interview-me` | `planning-interview` | covered |
| `idea-refine` | `planning-wayfinder` | partial |
| `spec-driven-development` | `planning-spec` | covered |
| `constraint-driven-development` | `stack-minimality` (ceilings and revisit triggers), with `bin/validate` and `.rubocop.yml` as the executable bar | partial |
| `planning-and-task-breakdown` | `planning-tickets` | covered |
| `incremental-implementation` | `agent-workflow` operating sequence, `stack-minimality` | covered |
| `test-driven-development` | `ruby-tdd-refactoring`, `rails-test-engineering` | covered |
| `context-engineering` | `AGENTS.md` context rules, `router/ROUTING.md` | partial |
| `source-driven-development` | `AGENTS.md`: prefer official, source-backed guidance for framework-sensitive behavior | partial |
| `doubt-driven-development` | `change-review` | partial |
| `frontend-ui-engineering` | `rails-hotwire`, `rails-asset-build-engineering`, `rails-react-integration` (React work relocated to `react-agent-skills`) | covered |
| `api-and-interface-design` | `rails-api-integration`, `ruby-api-design` | covered |
| `browser-testing-with-devtools` | — | absent |
| `debugging-and-error-recovery` | `ruby-debugging`, `rails-incident-engineering` | covered |
| `code-review-and-quality` | `change-review` (standards conformance and spec fidelity as separate axes), `ruby-clean-code` | covered |
| `code-simplification` | `stack-minimality-review` and the surrounding `stack-minimality` family, `ruby-clean-code` | covered |
| `security-and-hardening` | `rails-security` | covered |
| `performance-optimization` | `rails-performance`, `ruby-performance` | covered |
| `git-workflow-and-versioning` | `AGENTS.md` commit rules | conflict |
| `ci-cd-and-automation` | `rails-release-engineering`, `ruby-toolchain` | covered |
| `deprecation-and-migration` | `rails-release-engineering`, `rails-database-engineering` (expand/contract) | partial |
| `documentation-and-adrs` | `rails-architecture`, `ruby-domain-modeling` | partial |
| `observability-and-instrumentation` | `rails-observability` | covered |
| `shipping-and-launch` | `rails-release-engineering`, `rails-production-runtime` | covered |

Sixteen are covered, seven partial, one absent, one in conflict.

The partial entries are partial for a reason worth stating: `idea-refine` runs a divergence pass before converging, where `planning-wayfinder` charts a decision map and resolves one decision per session; `constraint-driven-development` interviews for thresholds, where this repository enforces them executably but never asks; `context-engineering` configures rules files, where routing already exists but context-budget guidance does not; `source-driven-development` adds retrieval hygiene around a rule this repository states as a single contract line; `doubt-driven-development` reviews an in-flight decision with the claim withheld, where `change-review` reviews a finished diff; `deprecation-and-migration` owns API and system retirement, covered here across two skills rather than one. `documentation-and-adrs` is partial because ADRs appear inside `rails-architecture` (`references/staff-principal-tradeoffs.md`) and `ruby-domain-modeling` rather than owning a boundary of their own.

### Policy conflicts

Two pack directives are overridden by this repository's contract and must not be followed here:

- `git-workflow-and-versioning` triggers on any code change and directs committing, branching, and pushing as part of the work. `AGENTS.md` forbids committing automatically, requires approval before every commit, and forbids a `Co-Authored-By` line. The repository contract wins; the pack governs how a change is structured once a commit is authorized, never whether one may be made.
- `spec-driven-development` opens with "when in doubt, start with a spec." Work here is reconciliation of supplied material against an existing contract, gated by `bin/validate`, and follows the operating sequence in `AGENTS.md`. Where the two would both apply, `planning-spec` is this repository's skill for that boundary.

`AGENTS.md` places repository architecture and explicit task requirements above generic style preferences. This pack is generic, so on any point where it and this repository disagree, the repository governs.

## Coverage states

- **covered** — a skill already provides actionable guidance.
- **partial** — the topic is mentioned but deserves dedicated routing or deeper procedure.
- **planned** — the topic has no dedicated skill yet.
- **eval-only** — the material is primarily a benchmark or exercise.

The goal is not to maximize skill count. The goal is to make routing precise while keeping each skill focused.

## rails_best_practices

The repository incorporates the documented review taxonomy from [flyerhzm/rails_best_practices](https://github.com/flyerhzm/rails_best_practices), a Rails code-metric tool. Its documented checks cover model responsibility, associations/query access, database indexes, RESTful routes, controller/view/helper boundaries, migrations, mailers, exception handling, and unused methods.

| Source area | Agent coverage |
|---|---|
| Model/persistence checks | rails-architecture, rails-active-record, rails-associations, rails-validations |
| RESTful route checks | rails-architecture, rails-routing |
| Controller boundary checks | rails-architecture, rails-action-controller |
| View/helper checks | rails-architecture, rails-action-view |
| Migration/index checks | rails-architecture, rails-active-record |
| Exception handling | rails-architecture, ruby-debugging |
| Unused/dead-code review | rails-architecture, ruby-clean-code |
| Analyzer finding interpretation | rails-architecture, rails-best-practice-review |

Historical checks are treated as review signals. The agent must translate them to the actual Rails version and repository contract instead of introducing deprecated APIs merely to satisfy an old rule.
## RuboCop and plugin ecosystem

The repository now incorporates the current RuboCop plugin taxonomy from the official Plugins documentation. The current documentation page lists 11 official plugins and 10 third-party plugins, in addition to the core rubocop gem. The plugin system was introduced in RuboCop 1.72 and is the recommended extension-loading mechanism for compatible plugins.

Coverage is implemented through:

- skills/rubocop/SKILL.md — agent workflow and plugin selection
- data/rubocop/plugins.yml — machine-readable plugin catalog
- data/rubocop/reference-config.yml — version-parameterized `.rubocop.yml` template for target Rails applications
- docs/RUBOCOP_PLUGINS.md — human-readable catalog
- docs/RUBOCOP_REFERENCE_CONFIG.md — substitution procedure, version-gate decision table, Gemfile/CI/bin-lint companions
- patterns/ruby/rubocop-review.md — review procedure
- router integration in router/ROUTING.md

Source: https://docs.rubocop.org/rubocop/latest/plugins.html
## RSpec Style Guide

The repository now includes the RSpec Style Guide at https://rspec.rubystyle.guide/ as the style source for RSpec specifications. The guide assumes RSpec 3 or later and points to `rubocop-rspec` as the executable enforcement mechanism.

Coverage is implemented through:
- `skills/rubocop/SKILL.md` — RSpec-aware RuboCop workflow
- `.rubocop.yml` — explicit core RSpec style policies
- `docs/RSPEC_STYLE_GUIDE.md` — source-to-enforcement map
- `rubocop-rspec` — executable RSpec cop implementation

Key source areas include spec layout, example-group structure, subject/let/hooks, contexts, expectations, matchers, doubles, test isolation, naming, and controlled DRYing. The upstream guide explicitly treats itself as a living document, so agents must check installed RSpec/rubocop-rspec versions before assuming a rule is current.

## Code and dependency analysis tooling

Two review-oriented analysis tools are registered here because neither has a cop and neither belongs in an existing catalog:

| Tool | Catalog | Owning skill | Category |
|---|---|---|---|
| Rubycritic | `data/clean-code/tools.yml` | `ruby-clean-code` | code smell, complexity, and LOC aggregation (optional provider `rfe_rubycritic_report` in Rails Flow Explorer) |
| Rubrowser | `data/architecture/tools.yml` | `rails-architecture` | dependency graph rendering |

A Rubrowser graph is a dependency map, not a regression matrix: it shows what points at what, not which dependents existing tests already cover. The regression surface stays with `planning-spec` decision 5, *Name the regression surface*.

Both entries are optional. This pack does not run either tool; the catalogs record what each is for so a consuming repository adopts them deliberately rather than by default.

## Ecosystem gem registration

Two further catalogs pair tooling with the skill that owns the domain:

| Catalog | Owning skill |
|---|---|
| `data/api-integration/tools.yml` | `rails-api-integration` |
| `data/hotwire/tools.yml` | `rails-hotwire` |

Across twelve `data/*/tools.yml` catalogs the pack now records 101 tool entries. Every `gem:` value was resolved against the RubyGems API before being written, so a misspelled name cannot become repository fact. Names supplied by the source material that could not be resolved were recorded rather than guessed:

| Name as given | Status |
|---|---|
| `bencher` | no such gem on RubyGems |
| `rails-devise-graphql` | no such gem; the working gem is `graphql_devise` |
| `husky` | not a Ruby gem — a Node.js git-hook manager |
| `pganalyze` | no such gem on RubyGems — the product is a hosted service with no Ruby client under this name |
| `sidekiq-prometheus` | no such gem on RubyGems |
| `uptime_kuma` | no such gem on RubyGems — Uptime Kuma is a Node.js application |

Two proposed CI commands were checked against the tools' current source and are wrong as written:

- `bundle exec simplecov --minimum-coverage 90` exits 1 with `unknown command`. The `simplecov` CLI accepts only `coverage`, `show`, `run`, `open`, `report`, `status`, `history`, `uncovered`, `tests`, `affected`, `merge`, `diff`, with flags such as `--input`, `--json` and `--threshold`. A coverage floor is `SimpleCov.minimum_coverage 90` in Ruby configuration, not a command-line flag.
- `bundle exec mutant --use rspec 'app/models/*'` uses a path glob where mutant expects a subject expression; its documented form is `mutant run --use rspec … 'Person#adult?'` with the file loaded via `--require`. Mutant is also free only for open-source repositories and requires a paid subscription otherwise, so it cannot be assumed as a default CI gate.

Catalogs hold tools a consuming repository runs as a gate, or reads as evidence while diagnosing and reviewing it — a stack trace, a slow query plan, or a request log counts as evidence even though nothing in this pack executes it. What they exclude is runtime and admin surface with no skill to own it: framework and admin gems (`rails`, `activerecord`, `activeadmin`, `avo`, `rails_admin`, `money-rails`) are deliberately absent rather than filed under a domain nobody owns.

## Runtime compatibility

The repository now includes `ruby-runtime-compatibility` as the runtime/version intelligence layer for AI coding agents. It separates concrete resolved versions, declared constraints, CI-supported matrices, tooling targets, and conflicting evidence.

Operational coverage:
- `skills/ruby-runtime-compatibility/SKILL.md` — decision rules and compatibility procedure
- `lib/ruby_agent_skills/runtime_profile.rb` — repository evidence detector
- `bin/runtime-profile` — JSON CLI output
- `docs/RUNTIME_PROFILE.md` — evidence model and agent workflow
- `spec/runtime_profile_spec.rb` — deterministic resolution/conflict tests

## Change verification

`bin/verify-change` is the consumer-side verifier: it checks a change in a downstream project rather than the skill pack.

Operational coverage:
- `lib/ruby_agent_skills/change_verifier.rb` — change detection, checks, runner, evidence report, Markdown rendering
- `bin/verify-change` — CLI and exit-code contract
- `docs/VERIFY_CHANGE.md` — checks, statuses, report schema, CI wiring, limits
- `spec/change_verifier_system_spec.rb` — detection, each check, failure and skip semantics, timeouts, CLI

## Ruby concurrency

The concurrency layer adds:
- `skills/ruby-concurrency/SKILL.md` — workload classification, ownership, synchronization, lifecycle, failure propagation, Rails/database boundaries, Fibers, race/deadlock diagnosis, deterministic testing, and capacity-aware performance guidance.
- `patterns/ruby-design/bounded-concurrency.md` — bounded worker/queue implementation shape.
- `evals/concurrency/concurrency-counter.yml` — executable thread-safety contract.
- `scripts/verify_concurrency_eval.rb` — functional, contract, and test-change verification.

## Rails security

The security layer incorporates the Rails Security Guide and operational tooling for Brakeman and bundler-audit.

Coverage includes authentication, authorization, sessions, CSRF, XSS, SQL/query safety, command injection, redirects, file access, SSRF, security headers, secrets, webhooks, tenant isolation, dependency security, scanner interpretation, and abuse-case tests.

Operational artifacts:
- `skills/rails-security/SKILL.md`
- `patterns/rails/security-boundary-review.md`
- `data/security/tools.yml`
- `bin/security-audit`
- `docs/SECURITY.md`
- `evals/security/*`
- `scripts/verify_security_eval.rb`
## Ruby/Rails performance

The performance layer covers evidence-driven benchmarking, profiling, allocations/GC, Active Record query cost, request/job decomposition, caching semantics, concurrency capacity, and YJIT/runtime considerations.

Operational artifacts:
- `skills/ruby-performance/SKILL.md`
- `patterns/ruby-design/performance-investigation.md`
- `patterns/rails/cache-boundary.md`
- `data/performance/tools.yml`
- `evals/performance/*`
- `scripts/verify_performance_eval.rb`
- `benchmarks/performance/campaign.yml`

Primary references:
- https://guides.rubyonrails.org/caching_with_rails.html
- https://guides.rubyonrails.org/testing.html
- https://ruby-doc.org/
- https://github.com/tmm1/stackprof
- https://github.com/ruby-prof/ruby-prof

## Rails Zeitwerk

The repository now has a dedicated loader/constant-structure layer covering Zeitwerk path-to-constant contracts, roots/namespaces, `lib` handling, reloadable vs once-loaded code, initializer timing, inflections, eager loading, engines/custom namespaces, circular dependencies, shadowing, and loader diagnostics.

Operational artifacts:
- `skills/rails-zeitwerk/SKILL.md`
- `patterns/rails/zeitwerk-structure-review.md`
- `data/zeitwerk/tools.yml`
- `bin/zeitwerk-check`
- `spec/zeitwerk_check_spec.rb`
- `evals/zeitwerk/*`
- `scripts/verify_zeitwerk_eval.rb`

Primary sources:
- https://guides.rubyonrails.org/autoloading_and_reloading_constants.html
- https://github.com/fxn/zeitwerk


## Active Job and background processing

The Active Job layer covers job lifecycle, serialization, GlobalID, idempotency, retry/discard policy, transaction-aware enqueueing, queues/priorities, scheduling/recurring tasks, bulk enqueue, callbacks, concurrency controls, error reporting, graceful shutdown, observability, security of durable payloads, and job testing.

Artifacts:
- `skills/rails-active-job/SKILL.md`
- `patterns/rails/idempotent-job.md`
- `patterns/rails/job-retry-policy.md`
- `patterns/rails/transactional-job-enqueue.md`
- `patterns/rails/concurrency-controlled-job.md`
- `data/active_job/tools.yml`
- `evals/active-job/*`
- `benchmarks/active-job/*`
- `scripts/verify_active_job_eval.rb`

Primary sources:
- https://guides.rubyonrails.org/active_job_basics.html
- https://guides.rubyonrails.org/testing.html
- https://github.com/rails/solid_queue


## Rails request lifecycle and observability

This layer covers Rails request flow, stable HTTP error semantics, Rails.error reporting, request IDs/correlation, TaggedLogging/log tags, sensitive parameter filtering, ActiveSupport::Notifications, application instrumentation, low-cardinality metrics, health/liveness/readiness semantics, middleware ordering, and production debugging.

Artifacts:
- `skills/rails-observability/SKILL.md`
- `patterns/rails/request-error-boundary.md`
- `patterns/rails/request-observability.md`
- `patterns/rails/health-endpoint.md`
- `patterns/rails/instrumentation-event.md`
- `data/observability/tools.yml`
- `evals/observability/*`
- `benchmarks/observability/*`
- `scripts/verify_observability_eval.rb`

Primary references:
- https://guides.rubyonrails.org/action_controller_overview.html
- https://guides.rubyonrails.org/error_reporting.html
- https://guides.rubyonrails.org/active_support_instrumentation.html
- https://guides.rubyonrails.org/configuring.html
- https://guides.rubyonrails.org/debugging_rails_applications.html


## Rails Action Controller

Action Controller is covered as a dedicated HTTP boundary layer because request input, response semantics, session/cookie state, callbacks, format negotiation, HTTP cache validators, streaming/downloads, and controller exception mapping require deeper contracts than the basic rails-action-controller skill.

Operational coverage:
- skills/rails-action-controller/SKILL.md
- patterns/rails/action-controller-request-boundary.md
- patterns/rails/strong-parameters-contract.md
- patterns/rails/controller-response-contract.md
- patterns/rails/controller-session-cookie-boundary.md
- patterns/rails/action-controller-callback-contract.md
- patterns/rails/controller-content-negotiation.md
- patterns/rails/conditional-response-cache.md
- patterns/rails/controller-streaming-download.md
- patterns/rails/controller-exception-boundary.md
- patterns/rails/action-controller-testing.md
- evals/rails/action-controller-contract.yml
- spec/rails_action_controller_system_spec.rb

Primary sources:
- https://guides.rubyonrails.org/action_controller_overview.html
- https://api.rubyonrails.org/classes/ActionController/Parameters.html
- https://api.rubyonrails.org/classes/ActionController/Redirecting.html
- https://api.rubyonrails.org/classes/ActionController/ConditionalGet.html
- https://api.rubyonrails.org/classes/ActionController/Rescue.html

## Rails Associations

Active Record associations are covered as a dedicated relationship/lifecycle boundary because cardinality, inverse identity, join mutation, polymorphism, dependent deletion, autosave, counter/touch coupling, and collection callbacks have distinct behavior from general Relation/query semantics.

Operational coverage:
- skills/rails-associations/SKILL.md
- patterns/rails/association-cardinality-contract.md
- patterns/rails/association-inverse-contract.md
- patterns/rails/through-association-contract.md
- patterns/rails/polymorphic-association-boundary.md
- patterns/rails/association-dependent-lifecycle.md
- patterns/rails/association-autosave-contract.md
- patterns/rails/association-counter-touch-contract.md
- patterns/rails/association-callback-contract.md
- patterns/rails/association-loading-contract.md
- patterns/rails/association-testing.md
- evals/rails/associations-contract.yml
- spec/rails_associations_system_spec.rb

Primary source:
- https://guides.rubyonrails.org/association_basics.html

## Rails Active Record

Active Record is covered by a dedicated deep engineering layer because model and Relation semantics extend beyond basic CRUD. The skill deliberately separates object/query contracts from database infrastructure.

Operational coverage:
- skills/rails-active-record/SKILL.md
- patterns/rails/active-record-model-boundary.md
- patterns/rails/active-record-query-contract.md
- patterns/rails/active-record-relation-composition.md
- patterns/rails/active-record-scope-contract.md
- patterns/rails/active-record-persistence-lifecycle.md
- patterns/rails/active-record-callback-contract.md
- patterns/rails/active-record-bulk-write-boundary.md
- patterns/rails/active-record-strict-loading.md
- patterns/rails/active-record-deletion-contract.md
- patterns/rails/active-record-testing.md
- evals/rails/active-record-contract.yml
- spec/rails_active_record_system_spec.rb

Primary sources:
- https://guides.rubyonrails.org/active_record_basics.html
- https://guides.rubyonrails.org/active_record_querying.html
- https://guides.rubyonrails.org/active_record_callbacks.html
- https://guides.rubyonrails.org/association_basics.html
- https://guides.rubyonrails.org/active_record_validations.html

## Rails database engineering

This layer covers production schema changes, migration reversibility, DDL transactions, indexes, PostgreSQL concurrent index creation, database constraints, foreign keys, nullability/type changes, expand-contract deployments, data backfills, transaction boundaries, isolation, pessimistic locking, deadlocks, query plans, bulk Active Record writes, connection pools, and multi-database/role considerations.

Artifacts:
- `skills/rails-database-engineering/SKILL.md`
- `patterns/rails/expand-contract-migration.md`
- `patterns/rails/production-index.md`
- `patterns/rails/database-constraint.md`
- `patterns/rails/batched-backfill.md`
- `patterns/rails/transaction-lock-boundary.md`
- `data/database-engineering/tools.yml`
- `evals/database/*`
- `benchmarks/database-engineering/*`
- `scripts/verify_database_engineering_eval.rb`

Primary references:
- https://guides.rubyonrails.org/active_record_migrations.html
- https://api.rubyonrails.org/classes/ActiveRecord/Transactions/ClassMethods.html
- https://api.rubyonrails.org/classes/ActiveRecord/Locking/Pessimistic.html
- https://api.rubyonrails.org/classes/ActiveRecord/ConnectionAdapters/ConnectionPool.html
- https://api.rubyonrails.org/classes/ActiveRecord/Relation.html
- https://www.postgresql.org/docs/current/sql-createindex.html


## Rails production runtime

This layer covers Puma worker/thread capacity, aggregate database/process resource budgets, boot/preload behavior, hot versus phased restart semantics, graceful shutdown, Solid Queue process topology, Puma/Solid Queue coupling, container PID 1 and signal forwarding, readiness gates, release/migration ordering, queued-job compatibility, runtime configuration and Rails master-key requirements, resource limits, process managers, and rollback boundaries.

Artifacts:
- `skills/rails-production-runtime/SKILL.md`
- `patterns/rails/puma-capacity.md`
- `patterns/rails/graceful-shutdown.md`
- `patterns/rails/zero-downtime-release.md`
- `patterns/rails/runtime-config-contract.md`
- `patterns/rails/release-migration-gate.md`
- `data/production-runtime/tools.yml`
- `evals/runtime/*`
- `benchmarks/production-runtime/*`
- `scripts/verify_production_runtime_eval.rb`

Primary references:
- https://guides.rubyonrails.org/getting_started.html
- https://guides.rubyonrails.org/configuring.html
- https://guides.rubyonrails.org/security.html
- https://puma.io/puma/file.deployment.html
- https://puma.io/puma/file.restart.html
- https://github.com/rails/solid_queue


## Rails test engineering

This layer covers test-boundary selection, request/integration/system testing, Active Job testing, mailer and Action Cable testing, fixtures/factories, deterministic time and asynchronous tests, database isolation, parallel tests, flaky-test diagnosis, test-suite performance, CI test strategy, eager-load testing, and test-doubles at real external boundaries. RSpec is documented as a consumer-suite option; Minitest remains the Rails default and has a dedicated version-aware reference. The Minitest reference distinguishes Minitest 5's bundled mock/stub support from Minitest 6's separate `minitest-mock` package and keeps that optional dependency test-only.

Artifacts:
- `skills/rails-test-engineering/SKILL.md`
- `skills/rails-test-engineering/references/minitest.md`
- `skills/rails-test-engineering/references/rspec.md`
- `patterns/testing/test-boundary-selection.md`
- `patterns/testing/deterministic-async-test.md`
- `patterns/testing/parallel-safe-test.md`
- `patterns/testing/flaky-test-diagnosis.md`
- `patterns/testing/test-performance-budget.md`
- `patterns/testing/system-test-contract.md`
- `patterns/testing/request-contract.md`
- `patterns/testing/parallel-database-test.md`
- `data/test-engineering/tools.yml`
- `evals/test-engineering/*`
- `benchmarks/test-engineering/*`
- `scripts/verify_test_engineering_eval.rb`

Primary reference:
- https://guides.rubyonrails.org/testing.html

Supporting reference:
- https://guides.rubyonrails.org/active_job_basics.html

## Rails caching engineering

Caching is covered as a dedicated correctness/system boundary rather than only as a performance optimization.

Operational coverage:
- skills/rails-caching/SKILL.md
- patterns/rails/cache-boundary.md
- patterns/rails/cache-key-isolation.md
- patterns/rails/cache-invalidation-contract.md
- patterns/rails/cache-stampede-control.md
- patterns/rails/cache-failure-boundary.md
- patterns/rails/cache-warming-strategy.md
- patterns/rails/cache-capacity-review.md
- evals/performance/cache-key-boundary.yml

The repository synthesis emphasizes identity isolation, freshness, invalidation ownership, release compatibility, bounded recomputation, failure behavior, and cache capacity.
## Rails Action Mailer

The repository adds a dedicated Action Mailer engineering layer because outbound email combines Rails templating, Active Job delivery, external-provider failure semantics, security/privacy boundaries, and operational observability.

Operational coverage:
- `skills/rails-action-mailer/SKILL.md`
- `patterns/rails/mailer-contract.md`
- `patterns/rails/mailer-delivery-semantics.md`
- `patterns/rails/mailer-provider-boundary.md`
- `patterns/rails/mailer-security-boundary.md`
- `patterns/rails/mailer-testing.md`
- `patterns/rails/mailer-observability.md`
- `evals/rails/action-mailer-contract.yml`

Primary source: https://guides.rubyonrails.org/action_mailer_basics.html
## Rails Active Storage

Active Storage is covered by a dedicated framework skill because file attachments cross database, object-storage, browser-upload, authorization, processing, cleanup, and operational boundaries.

Operational coverage:
- `skills/rails-active-storage/SKILL.md`
- `patterns/rails/active-storage-boundary.md`
- `patterns/rails/active-storage-upload-security.md`
- `patterns/rails/active-storage-direct-upload.md`
- `patterns/rails/active-storage-serving.md`
- `patterns/rails/active-storage-processing.md`
- `patterns/rails/active-storage-purge.md`
- `patterns/rails/active-storage-testing.md`
- `evals/rails/active-storage-contract.yml`

Primary source: https://guides.rubyonrails.org/active_storage_overview.html
## Rails Action Cable & realtime

Action Cable is covered by a dedicated skill because long-lived WebSockets combine connection authentication, resource authorization, pub/sub delivery, reconnect semantics, fan-out capacity, and deployment/runtime behavior that are distinct from ordinary HTTP requests.

Operational coverage:
- `skills/rails-action-cable/SKILL.md`
- `patterns/rails/action-cable-connection-auth.md`
- `patterns/rails/action-cable-channel-authorization.md`
- `patterns/rails/action-cable-stream-contract.md`
- `patterns/rails/action-cable-broadcast-contract.md`
- `patterns/rails/action-cable-reconciliation.md`
- `patterns/rails/action-cable-capacity.md`
- `patterns/rails/action-cable-failure-boundary.md`
- `patterns/rails/action-cable-testing.md`
- `evals/rails/action-cable-contract.yml`

Primary source: https://guides.rubyonrails.org/action_cable_overview.html
## Rails I18n & localization

I18n is covered by a dedicated skill because locale selection, request isolation, translation contracts, formatting, routes, jobs, mailers, APIs, caches, and translation backends form a cross-layer Rails boundary.

Operational coverage:
- `skills/rails-i18n/SKILL.md`
- `patterns/rails/i18n-locale-resolution.md`
- `patterns/rails/i18n-translation-key-contract.md`
- `patterns/rails/i18n-pluralization-formatting.md`
- `patterns/rails/i18n-localized-routing.md`
- `patterns/rails/i18n-context-propagation.md`
- `patterns/rails/i18n-cache-identity.md`
- `patterns/rails/i18n-security-boundary.md`
- `patterns/rails/i18n-testing.md`
- `evals/rails/i18n-contract.yml`

Primary source: https://guides.rubyonrails.org/i18n.html
## Rails Action Text

Action Text is covered by a dedicated skill because rich text combines persisted RichText records, Trix editing, server-side sanitization, embedded Active Storage resources, Signed Global ID attachables, rendering, APIs, localization, and collection performance.

Operational coverage:
- `skills/rails-action-text/SKILL.md`
- `patterns/rails/action-text-content-contract.md`
- `patterns/rails/action-text-sanitization-security.md`
- `patterns/rails/action-text-attachment-authorization.md`
- `patterns/rails/action-text-rendering.md`
- `patterns/rails/action-text-api-boundary.md`
- `patterns/rails/action-text-preload-performance.md`
- `patterns/rails/action-text-lifecycle.md`
- `patterns/rails/action-text-attachable-contract.md`
- `patterns/rails/action-text-testing.md`
- `evals/rails/action-text-contract.yml`

Primary source: https://guides.rubyonrails.org/action_text_overview.html

## Rails Action Mailbox

Current Rails documentation provides a dedicated inbound-email framework separate from Action Mailer. The operational coverage is implemented through:

- skills/rails-action-mailbox/SKILL.md
- patterns/rails/action-mailbox-ingress-boundary.md
- patterns/rails/action-mailbox-routing-contract.md
- patterns/rails/action-mailbox-authenticity-security.md
- patterns/rails/action-mailbox-idempotency.md
- patterns/rails/action-mailbox-processing-lifecycle.md
- patterns/rails/action-mailbox-tenant-association.md
- patterns/rails/action-mailbox-failure-quarantine.md
- patterns/rails/action-mailbox-testing.md
- evals/rails/action-mailbox-contract.yml
- spec/rails_action_mailbox_system_spec.rb

Source foundation:

- https://guides.rubyonrails.org/action_mailbox_basics.html
- https://api.rubyonrails.org/classes/ActionMailbox/Base.html
- https://api.rubyonrails.org/classes/ActionMailbox/Router.html
- https://api.rubyonrails.org/classes/ActionMailbox/InboundEmail.html
- https://api.rubyonrails.org/classes/ActionMailbox/TestHelper.html

Coverage focuses on ingress authentication, raw-message capture, mailbox routing, sender/resource/tenant authorization, duplicate/replay safety, processing lifecycle, failure/quarantine behavior, attachment boundaries, retention/incineration, observability, capacity, and deterministic tests. The repository intentionally keeps provider-specific contracts at the ingress boundary rather than reproducing provider implementation details inside mailbox classes.


## Rails Action View

Current Rails Action View documentation provides a dedicated rendering layer around templates, partials, layouts, helpers, strict locals, localized views, output safety, and fragment/collection rendering performance. Coverage is implemented through:

- skills/rails-action-view/SKILL.md
- patterns/rails/action-view-partial-contract.md
- patterns/rails/action-view-strict-locals.md
- patterns/rails/action-view-output-safety.md
- patterns/rails/action-view-layout-contract.md
- patterns/rails/action-view-helper-boundary.md
- patterns/rails/action-view-render-performance.md
- patterns/rails/action-view-localized-template.md
- patterns/rails/action-view-testing.md
- evals/rails/action-view-contract.yml
- spec/rails_action_view_system_spec.rb

Primary sources:
- https://guides.rubyonrails.org/action_view_overview.html
- https://guides.rubyonrails.org/action_view_helpers.html
- https://guides.rubyonrails.org/form_helpers.html
- https://guides.rubyonrails.org/caching_with_rails.html
- https://api.rubyonrails.org/v8.1.3/classes/ActionView/Helpers/SanitizeHelper.html
- https://api.rubyonrails.org/classes/ActionView/Helpers/OutputSafetyHelper.html


## Rails Active Model

Rails Active Model is the model-like layer for plain Ruby objects that need Rails-facing contracts without Active Record persistence. Coverage is implemented through:

- skills/rails-active-model/SKILL.md
- patterns/rails/active-model-boundary.md
- patterns/rails/active-model-attributes-contract.md
- patterns/rails/active-model-validation-contract.md
- patterns/rails/active-model-dirty-lifecycle.md
- patterns/rails/active-model-callback-boundary.md
- patterns/rails/active-model-conversion-contract.md
- patterns/rails/active-model-serialization-contract.md
- patterns/rails/active-model-testing.md
- evals/rails/active-model-contract.yml
- spec/rails_active_model_system_spec.rb

Primary source: https://guides.rubyonrails.org/active_model_basics.html

Coverage focuses on the Active Model/PORO boundary, typed attributes, validation/error semantics, Rails conversion/naming, dirty lifecycle, callbacks, serialization/privacy, translation, form integration, and Active Model lint/testing. Persistence remains owned by Active Record and database-engineering skills.


## Rails Active Support

Current Rails Active Support coverage is implemented as a cross-cutting framework layer for utility extensions and infrastructure primitives rather than a replacement for focused Rails skills. It covers:

- skills/rails-active-support/SKILL.md
- patterns/rails/active-support-loading-boundary.md
- patterns/rails/active-support-concern-composition.md
- patterns/rails/active-support-class-configuration.md
- patterns/rails/active-support-current-context.md
- patterns/rails/active-support-notifications-contract.md
- patterns/rails/active-support-callback-boundary.md
- patterns/rails/active-support-time-semantics.md
- patterns/rails/active-support-inflection-boundary.md
- patterns/rails/active-support-testing.md
- evals/rails/active-support-contract.yml
- spec/rails_active_support_system_spec.rb

Primary sources:
- https://guides.rubyonrails.org/active_support_core_extensions.html
- https://guides.rubyonrails.org/active_support_instrumentation.html
- https://api.rubyonrails.org/classes/ActiveSupport/Concern.html
- https://api.rubyonrails.org/classes/ActiveSupport/CurrentAttributes.html
- https://api.rubyonrails.org/classes/ActiveSupport/Notifications.html
- https://api.rubyonrails.org/classes/Class.html

The boundary is intentionally compositional: rails-observability owns production telemetry/diagnostics, rails-zeitwerk owns autoloading, rails-active-model/rails-active-record own model lifecycles, and rails-security owns trust decisions around dynamic names and context.


## Rails Validations engineering

Artifacts:
- skills/rails-validations/SKILL.md
- patterns/rails/validation-boundary.md
- patterns/rails/validation-context-contract.md
- patterns/rails/validation-condition-contract.md
- patterns/rails/validation-uniqueness-database-contract.md
- patterns/rails/validation-associated-graph.md
- patterns/rails/validation-custom-validator.md
- patterns/rails/validation-strict-failure.md
- patterns/rails/validation-error-contract.md
- patterns/rails/validation-callback-boundary.md
- patterns/rails/validation-bypass-audit.md
- patterns/rails/validation-testing.md
- evals/rails/validations-contract.yml
- spec/rails_validations_system_spec.rb

Primary Rails references:
- https://guides.rubyonrails.org/active_record_validations.html
- https://api.rubyonrails.org/classes/ActiveModel/Validations/ClassMethods.html
- https://api.rubyonrails.org/classes/ActiveModel/Errors.html

## Deep Rails routing

The routing coverage now extends beyond basic resource declarations to the full public routing contract:

- route precedence and shadowing
- nested and shallow resources
- namespace/path/module/helper scopes
- segment, request, host, subdomain, and format constraints
- path/url and polymorphic helper contracts
- routing concerns
- direct routes and resolve
- Rack/engine mount boundaries
- catch-all and redirect fallback behavior
- localized and host-aware route composition
- route inspection and deterministic route assertions

Primary source: https://guides.rubyonrails.org/routing.html


## Action Controller resource-loading evidence

The current repository explicitly supports several controller resource-loading rules:

- `before_action` is a narrow, action-scoped request-prerequisite mechanism.
- Resource loading may be performed in an action-local method when that is clearer for a one-off action.
- Memoized readers are a permitted implementation option for lazy access, but they are **not** a blanket repository performance convention.
- Performance claims comparing callbacks and memoized readers require representative workload evidence; the performance skill prohibits assuming that `||=` is faster.
- Complex reads should move toward an explicit query/read boundary when controller lookup becomes difficult to reason about or scope.

These are repository-authored engineering rules. The uploaded training material establishes Ruby/OOP/service-object foundations, but it does not itself prescribe this controller memoization policy. The Allerin assessment explicitly required OOP concepts across its programs and provided algorithmic complexity targets, which is treated as assessment evidence rather than Rails controller doctrine.

## Rails Authentication

Rails authentication is implemented as a full lifecycle/security boundary through:

- skills/rails-authentication/SKILL.md
- patterns/rails/authentication-mechanism-boundary.md
- patterns/rails/credential-storage-contract.md
- patterns/rails/session-lifecycle-contract.md
- patterns/rails/session-fixation-rotation.md
- patterns/rails/session-revocation-contract.md
- patterns/rails/password-recovery-contract.md
- patterns/rails/login-abuse-controls.md
- patterns/rails/remember-me-contract.md
- patterns/rails/browser-api-auth-boundary.md
- patterns/rails/authentication-context-propagation.md
- patterns/rails/authentication-freshness-boundary.md
- patterns/testing/authentication-testing.md
- evals/rails/authentication-contract.yml
- spec/rails_authentication_system_spec.rb

Primary sources:
- https://guides.rubyonrails.org/security.html
- https://guides.rubyonrails.org/8_0_release_notes.html
- https://api.rubyonrails.org/classes/ActiveModel/SecurePassword/ClassMethods.html
- https://api.rubyonrails.org/classes/ActionController/RequestForgeryProtection.html

Coverage focuses on authentication mechanism boundaries, credential storage, session lifecycle, fixation resistance, revocation, password recovery, abuse controls, persistent login, browser/API separation, context propagation, freshness, and deterministic security regression testing.

## React and TypeScript engineering

Iteration 77 adds a dedicated frontend engineering family covering TypeScript language/type boundaries, runtime validation, React component architecture, state/effects, server-state data fetching, deterministic UI testing, accessibility/focus, rendering performance, and feature-module architecture.

The new material is operationalized as skills, reusable patterns, and public evaluation cases. It does not attempt to vendor external framework documentation or prescribe one package/library implementation.

Sources:
- https://www.typescriptlang.org/docs/handbook/intro.html
- https://react.dev/learn
- https://react.dev/reference/react
- https://testing-library.com/docs/
- https://www.w3.org/WAI/ARIA/apg/


## Ponytail-inspired stack minimality

The repository adds a stack-aware minimality layer inspired by Ponytail's progressive simplicity discipline. It is intentionally adapted rather than copied.

| Source concept | Agent coverage |
|---|---|
| YAGNI / smallest working solution | stack-minimality |
| Over-engineering review & bloat audit | stack-minimality-review |
| Deliberate shortcut markers & evidence | stack-minimality (`bin/stack-minimality`) |

The implementation patterns make the discipline concrete for this stack: Rails conventions before unnecessary service layers, Active Record before pass-through repositories, PostgreSQL constraints before application-only invariants, query evidence before speculative indexes/caches, local React state before global context, derived values before duplicated state, native/platform capability before new npm/gem dependencies, existing full-stack boundaries before new adapters, modular monoliths before premature service splits, and fixing shared roots rather than caller-by-caller symptoms.

The adversarial evaluation layer explicitly protects security, accessibility, migration safety, performance evidence, domain boundaries, and React semantics from being weakened in the name of minimality.
