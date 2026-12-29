---
name: ruby-design-pattern
description: Use when selecting, applying, comparing, or reviewing Ruby and Rails design patterns; choosing between GoF patterns and simpler Ruby/Rails mechanisms; shaping object collaboration, creation, integration, state, or workflow boundaries; or deciding that no pattern is justified.
license: MIT
---

# Ruby Design Pattern Selection

## Purpose

Select the smallest Ruby/Rails design that solves the demonstrated responsibility or variation problem. This skill owns pattern selection and restraint; it does not replace the object-modeling, implementation, testing, or framework skills that own the resulting change.

A pattern is a reusable design option, not a required architecture. The correct outcome may be a direct method, an existing object, a Ruby language feature, a Rails framework primitive, a repository pattern already in use, or a new pattern-backed boundary.

## Activate when

- a user names a GoF pattern or asks which pattern to use
- a conditional or inheritance hierarchy is growing because behavior varies
- object creation, collaboration, state transitions, or integration boundaries are hard to change
- an agent proposes a factory, builder, strategy, adapter, decorator, facade, repository, service object, command, policy, specification, or state object
- a design review must decide whether a pattern is warranted
- a Rails feature could use a framework-native mechanism instead of a custom abstraction

Do not activate for every ordinary class or method change. Route ordinary class responsibility and encapsulation work to ruby-oop; composition refactors to ruby-object-composition; replaceable collaborators to ruby-dependency-injection; one application workflow to ruby-service-objects; and behavior changes to ruby-tdd-refactoring. Combine skills only when the task crosses those boundaries.

## Repository inspection

Before choosing a pattern:

1. Resolve the actual Ruby, Rails, and relevant gem versions from project configuration and lockfiles.
2. Inspect the affected code, callers, tests, existing object protocols, naming conventions, and nearby implementations.
3. Search the current pattern catalogue and related skills for an existing implementation shape.
4. Identify the existing design pressure: changing algorithm, incompatible interface, complex construction, layered behavior, state-dependent behavior, repeated coordination, or another concrete responsibility.
5. Identify what is stable and what varies independently.
6. Check whether Ruby or Rails already provides the required mechanism.

Do not infer a missing pattern implementation from its name. Confirm the current repository reference and its actual contract.

## Decision rules

Apply these rules in order:

1. Describe the problem without naming a pattern. State what is difficult to change, test, understand, or reuse.
2. Identify the variation axis. Name what varies and whether it varies independently.
3. Establish the baseline. Compare the current implementation with a direct method, a small collaborator, and an existing framework mechanism.
4. Select only when the pattern earns its cost. It must improve a real boundary, reduce coupling, isolate a likely variation, or make collaboration easier to test.
5. Prefer composition for independent behavior. Use inheritance when there is a genuine, stable substitutable subtype relationship or a deliberately shared algorithm skeleton.
6. Depend on a narrow protocol. In Ruby this is usually a duck-typed set of messages, not a ceremonial interface hierarchy.
7. Keep construction and wiring explicit. Prefer constructor/method injection and a clear composition root over global lookup.
8. Preserve domain contracts. A pattern must not weaken invariants, error semantics, authorization, transaction boundaries, idempotency, or persistence guarantees.
9. Reject speculative flexibility. Do not build extension points for hypothetical future requirements.
10. Choose no pattern when it is simpler. Document the reason briefly when the user explicitly requested a pattern analysis.

Use references/pattern-map.md when translating one of the 22 GoF patterns, comparing close alternatives, or choosing between a custom pattern and Ruby/Rails-native mechanisms.

## Pattern selection procedure

1. Write a one-sentence problem statement and the observed evidence.
2. List the stable behavior and independently variable behavior.
3. Search for an existing skill, pattern, framework facility, or local convention that already owns the problem.
4. Compare the simplest viable design with at least one credible alternative when the choice is non-obvious.
5. State the selected pattern's intent, collaborator protocol, owner, lifecycle, error behavior, and trade-offs.
6. Define behavior at the public boundary before changing structure.
7. Add or update a failing behavior test, then implement the smallest coherent change.
8. Test each meaningful implementation against the same protocol where substitutability is intended.
9. Run focused checks, relevant regressions, lint, and documented repository validation gates.
10. Review the diff for unnecessary types, forwarding layers, global state, hidden callbacks, or unrelated cleanup.

For non-trivial choices, report:

```text
Problem and evidence:
Stable behavior and axis of variation:
Existing mechanism or pattern reused:
Selected design and alternatives rejected:
Protocol, ownership, lifecycle, and failure semantics:
Tests, verification, costs, and remaining risks:
```

## Ruby and Rails changes

- Prefer Ruby blocks, callable objects, modules, Enumerable, and explicit constructors when they express the design cleanly.
- Prefer Rails-native mechanisms when their semantics fit and the installed version supports them.
- Keep provider-specific APIs behind an application-owned adapter when external integration differences would otherwise leak into business logic.
- Use service/application objects for coherent workflows, not as mandatory wrappers around every model write.
- Use query/repository boundaries only when they clarify a meaningful read or persistence contract; do not wrap Active Record with pass-through abstractions by default.
- Keep domain state transitions explicit. Use transactions, database constraints, locking, and idempotency controls where the domain requires them; a pattern name provides none of these guarantees.
- Treat callbacks and in-process notifications as lifecycle mechanisms, not automatically as durable distributed messaging.
- Do not use Singleton as a substitute for dependency injection or cross-process coordination.
- Check version-specific behavior against the consuming application's installed Ruby and Rails versions.

## Testing contract

Test observable behavior and the protocol that clients rely on, not the number of classes or the presence of a pattern name.

- Test each strategy/adapter/state implementation against its real contract.
- Test selection and construction boundaries separately when they contain meaningful decisions.
- Test wrappers for preservation of the wrapped contract, ordering, and failure propagation.
- Test command/job idempotency, retries, and serialization when required.
- Test event delivery semantics, including duplicates and failures, when observers cross a reliability boundary.
- Test state transitions, invalid transitions, and concurrent updates when persistence is involved.
- Use characterization tests before replacing established behavior or an inheritance hierarchy.
- Keep test doubles faithful to the production collaborator protocol.

Follow the repository's existing test runner. Do not introduce RSpec or Minitest as a second framework merely to test a pattern.

## Failure modes

- Pattern-first design: naming the pattern before identifying the problem.
- Abstraction inflation: creating factories, services, strategies, and repositories for a trivial operation.
- Pattern laundering: moving a conditional into another class without reducing coupling or clarifying ownership.
- Invalid polymorphism: implementations share a method name but not the same behavioral contract.
- Inheritance for code reuse: fragile base classes, subclass combinations, or required super calls.
- Global singleton state: hidden dependencies, test leakage, and process-local assumptions.
- Callback/event opacity: business-critical behavior hidden in implicit chains or non-durable notifications.
- Fake repository boundaries: pass-through wrappers around Active Record with no independent contract.
- Unsafe copying: assuming dup/clone performs a deep aggregate copy.
- Unmeasured optimization: introducing Flyweight, caching, or proxy layers without evidence.
- Rails cargo cult: replacing framework conventions with custom patterns without a concrete requirement.

## Agent review checklist

- [ ] The problem statement is independent of the proposed pattern name.
- [ ] Repository conventions and existing pattern implementations were inspected.
- [ ] The axis of variation and stable contract are explicit.
- [ ] A direct implementation and framework-native option were considered.
- [ ] The pattern reduces coupling or clarifies a real responsibility.
- [ ] The collaborator protocol is narrow and substitutable.
- [ ] Dependencies, construction, state, and lifecycle are explicit.
- [ ] Rails callbacks, jobs, transactions, authorization, and persistence guarantees retain their semantics.
- [ ] Tests assert behavior, including relevant negative and failure paths.
- [ ] No unnecessary abstraction or unrelated cleanup was added.

## Verification

- Run focused tests for the changed public contract first.
- Run relevant domain/request/job/integration tests for crossed boundaries.
- Run the repository's lint and validation commands documented by its own tooling.
- Confirm references exist and match installed Ruby/Rails versions.
- Inspect the final diff and report exactly which commands passed or could not run.
- Do not mark a design review complete when runtime behavior or required checks remain unverified.

## Source foundation

This skill synthesizes the design principles, SOLID guidance, and GoF pattern descriptions in Alexander Shvets, *Dive Into Design Patterns* (2019), together with the repository's existing Ruby OOP, composition, dependency-injection, service-object, pattern, and pattern-evaluation material. The GoF source uses language-neutral pseudocode; Ruby/Rails guidance here is an adaptation, not a claim that the book prescribes Rails architecture.

The skill routes detailed implementation shapes to existing pattern references rather than cloning the catalogue. It also incorporates negative pattern-selection evaluations: choosing no pattern is a valid and often preferred engineering result.

## References

| Reference | Load when needed |
|---|---|
| [GoF and Ruby/Rails pattern map](references/pattern-map.md) | Translating the 22 GoF patterns, comparing related patterns, or choosing between custom patterns and Ruby/Rails-native mechanisms. |
