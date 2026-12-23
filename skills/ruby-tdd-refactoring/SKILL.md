---
name: ruby-tdd-refactoring
description: Use when changing Ruby/Rails behavior, fixing bugs, adding coverage, refactoring, or working under a regression-risk constraint.
license: MIT
---

# Ruby TDD and Refactoring

## Purpose

Use tests as executable behavior contracts and keep structural changes small enough to verify continuously.

## Activate when

- behavior changes
- a bug is fixed
- a public method/API is modified
- code is refactored
- missing edge-case coverage is discovered
- a task explicitly requires TDD

## Repository inspection

Before writing tests:

- identify RSpec/Minitest/other stack
- inspect existing test organization
- inspect fixtures/factories/helpers
- inspect CI commands
- identify integration/system/request coverage
- reuse existing matchers and conventions

Do not introduce a second test framework without a reason.

## Test seams

A seam is the public interface a test exercises: the place where behavior is observable without reaching inside. Before writing the first test, write down the seams under test and confirm them with the user when they are available. Prefer existing seams and the highest seam that still gives a fast, precise signal; for Rails that is often a request, job, or model public method rather than a private helper.

When the interface itself is in question (how much it should hide, where the seam belongs), load `ruby-api-design` and its deep-module reference before writing tests.

## TDD loop

Write tests first in the repository's detected test framework — `Minitest` (`test/` and fixtures) or `RSpec` (`spec/` and `FactoryBot`) — and read `GLOSSARY.md` / `docs/adr/` when present so test names and boundary vocabulary match the domain model.

When practical, work in vertical slices: one test, the minimal code to pass it, then the next test.

```text
agree seams
  -> red: one failing test at an agreed seam
  -> green: the smallest code that passes it
  -> refactor on green, one structural change at a time
  -> next slice
  -> regression suite
```

- Write the failing test first and only enough code to pass it; do not anticipate later tests.
- Do not write a batch of tests before any implementation. Tests written ahead of the code test an imagined shape and stop responding to what each slice teaches.
- Refactor only on green, as its own step, and keep structural changes out of the red → green step.

For an existing bug, a regression test should demonstrate the defect before the fix when feasible.

TDD is a development discipline, not a requirement to force a literal red/green sequence when working in a constrained production/debugging workflow.

## Test quality

A test should make the behavior easy to understand.

Prefer behavior-focused expectations.

Cover:

- normal behavior
- boundaries
- invalid input
- failure behavior
- important side effects
- regression conditions

Avoid coupling tests to incidental private implementation details.

Take expected values from an independent source: a known literal, a worked example, or the requirement. A test that recomputes the expected value the way the code does passes by construction and can never catch a bug.

Double only at system boundaries you do not control (external HTTP APIs, payment and mail providers, time, randomness). Use the real objects you own. Load `references/test-quality.md` for Ruby examples of good and bad tests and for mocking rules.

Decide what to assert from the message: a query is tested by its return value, a command by its effect. Expect that an outgoing command was sent only when the send itself is the contract and no effect can be observed through the public interface. When several classes play one role, run one shared contract against all of them.

## RSpec readability

When the repository uses RSpec, organize related examples with meaningful `describe`/`context` structure and descriptions that state behavior.

Use existing repository conventions for `subject`, helpers, shared examples, and factories.

## Refactoring

A refactor changes structure without intentionally changing observable behavior.

Sequence:

1. characterize current behavior
2. add missing coverage
3. make one structural change
4. run focused tests
5. inspect diff
6. repeat
7. run regression suite

Characterization gate:
- Before the first structural change, pin current observable behavior with characterization tests. Pin what the code does today, including known bugs: mark those as known, and do not fix them.
- Run the characterization tests on the unchanged code; they must pass. A characterization test that fails before any change is describing the wrong behavior.
- Never combine a structural change and a behavior change in one commit. A bug found during the refactor gets its own commit, with its own failing test first, before or after the refactor.

## Algorithm evaluations

When an algorithm requirement gives complexity targets, tests must prove output while a separate check/review substantiates complexity and auxiliary space.

Include:

- empty input
- singleton
- duplicates
- already sorted/reverse-sorted
- boundary values
- impossible/no-result cases

## Failure modes

- tests that pass despite broken behavior
- tautological tests whose expected value is recomputed with the implementation's own logic
- over-mocking the system under test
- asserting implementation details, private methods, call counts, or database rows instead of the public interface
- writing every test before any implementation (horizontal slicing)
- tests at seams nobody agreed to
- one huge integration test for every behavior
- adding tests after a broad refactor with no characterization coverage
- changing tests simply to make a failing implementation pass

## Completion contract

A task is complete only when:

- intended behavior is implemented
- relevant tests pass
- regression coverage passes
- applicable static/lint/CI checks pass
- final diff has no accidental scope expansion
- any unrun verification is disclosed

## Executable TDD example

Do not put a working implementation below a test in the same Ruby file and label the result RED. Ruby loads the whole file before Minitest autorun executes, so the implementation already exists when the test runs.

The repository keeps one shared test file and two mutually exclusive implementations:

- `examples/tdd/slug/spec/slug_test.rb` — the same two behavior examples for both phases.
- `examples/tdd/slug/red/slug.rb` — an intentional placeholder that returns `nil`.
- `examples/tdd/slug/green/slug.rb` — the smallest implementation that satisfies the contract.

Run from the repository root:

```bash
# RED: expected non-zero exit, with two assertion failures (not load/syntax errors).
ruby -I examples/tdd/slug/red examples/tdd/slug/spec/slug_test.rb

# GREEN: expected zero exit, with the same two assertions passing.
ruby -I examples/tdd/slug/green examples/tdd/slug/spec/slug_test.rb
```

The RED fixture is deliberately failing teaching material. Never use it as application code. The repository system spec executes both commands and checks the failure/pass summaries so the example cannot silently regress into a false RED or GREEN demonstration.
## Agent review checklist

- [ ] repository test stack identified
- [ ] seams under test agreed before the first test
- [ ] contract expressed by tests at those seams
- [ ] expected values come from an independent source, not recomputed
- [ ] doubles used only at system boundaries
- [ ] edge/failure paths considered
- [ ] regression case added when appropriate
- [ ] focused tests pass
- [ ] broader checks run where appropriate
- [ ] tests remain readable

## References

Load only when needed; the reference is one level deep. Consult a listed pattern only when the change needs its implementation shape.

| Load when | Reference | Covers | Patterns |
|---|---|---|---|
| AST-based refactoring or parser/transformation work | [references/ast-refactoring.md](references/ast-refactoring.md) | Tool availability; safe mechanical transformations; boundaries; verification | none |
| writing or reviewing test assertions, doubles, or mocks | [references/test-quality.md](references/test-quality.md) | Good and bad tests; tautological tests; verifying through the interface; when to mock; designing for doubles | `regression-test`, `rspec-verifying-doubles` |

## Verification

Run the smallest useful test first, then the affected suite, then broader regression checks as justified by the change.

## Source foundation

Grounded in the TDD and clean-test material of *Clean Ruby*, including the emphasis on behavior clarity and readable RSpec structure, and reinforced by the exercise-driven Ruby practice model of *The Ruby Workshop*.

Agreed test seams, vertical slices, the tautological and implementation-coupled test anti-patterns, and mocking only at system boundaries are adapted, in this repository's words and with Ruby examples, from the `tdd` skill in https://github.com/mattpocock/skills (MIT License, Copyright (c) 2026 Matt Pocock). This skill keeps refactoring inside the loop, on green, where that skill moves it to review.

## Book cross-reference: *Clean Ruby*

Chapters 6–7 emphasize small refactorings, single responsibility, writing tests first, and keeping tests understandable. Translate that into a behavior-preserving loop: establish a failing regression test when feasible, make the smallest passing change, refactor only on green, and run focused plus relevant regression tests. Do not copy the book's example implementation when an original example is clearer for this repository.

## Property-based testing

Use property-based tests to check invariants over generated inputs, not to replace example-based tests.

- Identify properties that must hold for all valid inputs: idempotence, commutativity, round-trip serialization, monotonicity, conservation, and equivalence to a reference implementation.
- Use generators that respect domain constraints; shrink failures to minimal counterexamples.
- Keep stateful property tests explicit about commands, preconditions, invariants, and cleanup.
- Prefer property tests for parsers, serializers, money/decimal logic, collection transformations, and authorization predicates.
- Do not use property tests where the expected behavior is a specific business example or user-facing workflow.

## Agent review checklist additions

- [ ] properties are stated as invariants, not examples
- [ ] generators respect domain constraints
- [ ] shrinking produces a useful counterexample
- [ ] stateful tests clean up resources
- [ ] property tests complement, not replace, example tests

## AST-based refactoring

Use AST-based refactoring only after verifying that a suitable parser and transformation tool is available in the project.

- Check for `parser`, `rubocop-ast`, `syntax_tree`, `prism`, or project-specific tooling before proposing AST transformations.
- Prefer small, reviewable transformations with tests; never assume a transformation preserves behavior without verification.
- Treat AST edits as mechanical assistance, not a substitute for design review.
- Keep refactoring steps incremental and reversible.

## Agent review checklist additions

- [ ] parser/transformation tool availability is verified
- [ ] transformation is small and reviewable
- [ ] behavior is verified after each step
- [ ] design intent is preserved
