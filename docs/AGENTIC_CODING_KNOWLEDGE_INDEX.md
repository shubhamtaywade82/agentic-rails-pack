# Agentic Rails Pack — Engineering Knowledge Index

**Repository:** [shubhamtaywade82/agentic-rails-pack](https://github.com/shubhamtaywade82/agentic-rails-pack)  
**Purpose:** one navigable entry point for the pack's agentic coding model and its Ruby/Rails engineering knowledge.  
**Status:** reference index; executable rules remain in the owning skills, patterns, router, validators, and evaluations.

## Start here

1. [`AGENTS.md`](../AGENTS.md) — normative engineering contract for agents working in this repository.
2. [`CLAUDE.md`](../CLAUDE.md) — Claude Code orientation and repository operating layer.
3. [`docs/agentic-coding-guide.md`](agentic-coding-guide.md) — outcome-first delegation, verification loops, fresh review, autonomy tiers, and evidence requirements.
4. [`router/ROUTING.md`](../router/ROUTING.md) — select the smallest skill set for the task.
5. [`skill-manifest.yml`](../skill-manifest.yml) — machine-readable registry, triggers, and routing metadata.

## Knowledge architecture

```text
User outcome / task
        |
        v
Repository inspection + runtime/version discovery
        |
        v
Skill router (skill-manifest.yml + router/ROUTING.md)
        |
        +--> Skills: why / when / invariants / procedure
        |
        +--> Patterns: concrete implementation shape
        |
        +--> Focused references: load only when needed
        |
        v
Test-first implementation / bounded refactoring
        |
        v
Focused checks -> relevant suite -> validators -> CI
        |
        v
Independent review where risk warrants it
        |
        v
Evidence report bound to the exact commit SHA
        |
        v
Human approval for commits, pushes, merges, releases, and irreversible actions
```

This is a conceptual view of the existing repository architecture, not a replacement router or a new agent runtime.

## Domain entry points

| Concern | Primary entry point | Related references |
|---|---|---|
| Ruby readability and maintainability | [`ruby-clean-code`](../skills/ruby-clean-code/SKILL.md) | `ruby-method-design`, `ruby-boolean-logic`, stack minimality |
| Ruby OOP and responsibility | [`ruby-oop`](../skills/ruby-oop/SKILL.md) | `ruby-api-design`, `ruby-domain-modeling`, `ruby-object-composition` |
| Dependencies and composition | `ruby-dependency-injection`, `ruby-object-composition` | `patterns/ruby-design/dependency-injection.md`, `composition-over-inheritance.md` |
| TDD and refactoring | [`ruby-tdd-refactoring`](../skills/ruby-tdd-refactoring/SKILL.md) | `references/test-quality.md`, AST refactoring reference |
| Design-pattern selection | [`ruby-design-pattern`](../skills/ruby-design-pattern/SKILL.md) | [`patterns/README.md`](../patterns/README.md), `patterns/ruby-design/`, design-pattern evaluations |
| Rails Active Record | `rails-active-record` | associations, validations, database engineering, performance |
| Rails test engineering | [`rails-test-engineering`](../skills/rails-test-engineering/SKILL.md) | RSpec/Minitest reference, determinism, request/system/job/mail tests |
| Agentic execution / tool governance | `agent-workflow` | MCP governance, adapters, resumable state, verification scripts |
| Algorithmic correctness | Relevant algorithm skills and evaluation family | independent expected values, complexity and edge-case verification |

Do not copy material from these owners into a second generic handbook. Extend the owning skill/reference or add a pattern/evaluation only when a concrete gap is demonstrated.

## Test engineering references

The long-form handbooks are framework-specific and deliberately separate:

- [Testing index](testing/README.md)
- [RSpec guide](testing/RSPEC.md)
- [Minitest guide](testing/MINITEST.md)

Use `rails-test-engineering` to detect the target repository's existing runner and select the behavior-owning test boundary. Do not introduce RSpec or Minitest as a second framework merely because both references are available.

## Source provenance

- [Book reference map](BOOK_REFERENCE_MAP.md) — previously mapped Ruby/Rails books and applicability/version caveats.
- [Source coverage map](SOURCE_COVERAGE.md) — mappings from source concepts to skills, patterns, tests, and evaluations, including the additional Clean Ruby, Design Patterns, Refactoring, Active Record, and code-reasoning uploads.
- [Agentic coding guide](agentic-coding-guide.md) — synthesis of agent delegation, verification, permissions, review, and evidence practices.

Source-derived principles are rewritten as original pack guidance; book chapters and examples are not reproduced. Historical book editions are conceptual references, not current Rails/Ruby API authorities. Confirm actual APIs and behavior from the consumer repository's runtime, lockfile, and official documentation.

## Core operating rules

- Delegate an observable outcome, not a fixed sequence of keystrokes.
- Inspect the target repository and determine its runtime, framework version, conventions, test runner, and current checks before implementation.
- State acceptance criteria and invariants independently of the implementation.
- Route to the smallest set of skills and load references progressively.
- Select patterns only when they solve a demonstrated responsibility or variation problem.
- Implement the smallest coherent change and keep behavior changes separate from opportunistic cleanup.
- Use tests that assert observable behavior through an agreed public boundary.
- Keep expected values independent of implementation logic; add regression tests for confirmed defects.
- Use deterministic verification and disclose checks that could not run.
- Use independent adversarial review for high-risk changes; require evidence for every finding.
- Bind verification results to the exact commit SHA.
- Enforce tool permissions through host policy and infrastructure, not prompt text alone.
- Keep commits, pushes, merges, deployments, and irreversible side effects behind the repository's approval rules.

## Maintainer extension protocol

When new source material or an engineering gap appears:

1. Inspect whether the concept is already covered by a skill, pattern, reference, or evaluation.
2. Record source identity, edition/version boundaries, and exact concept coverage in `docs/BOOK_REFERENCE_MAP.md` or `docs/SOURCE_COVERAGE.md`.
3. Extend the existing owning skill/reference rather than creating a duplicate owner.
4. Add or update a pattern only when it defines a reusable implementation shape.
5. Add an evaluation with an independent oracle when agent behavior needs to be measured.
6. Update router cases only when task routing has materially changed.
7. Preserve source-derived guidance, repo-authored policy, and external/version-sensitive facts as distinct categories.
8. Run the owning validators and the complete `bin/validate` gate in a checkout. Do not claim a full pass from static inspection alone.
9. Record the repository iteration and changelog entry; keep current-facing inventory synchronized with validator-computed counts.

## Validation entry points

From a clean repository checkout:

```bash
ruby scripts/audit_documentation_consistency.rb
ruby scripts/audit_pack_reference_integrity.rb
ruby scripts/audit_corpus_quality.rb
ruby scripts/audit_repository_completeness.rb
bin/validate
```

The focused documentation audits above are useful diagnostics. `bin/validate` is the canonical repository gate and includes the broader validators and RSpec suite. Run it in a suitable local/CI checkout and report its actual result.

## Scope and non-goals

This index does not add a new skill, manifest owner, or pattern family. It does not replace `AGENTS.md`, the skill router, the existing agentic-coding guide, testing handbooks, or executable validators. It is a navigation and provenance layer for maintainers and agents.
