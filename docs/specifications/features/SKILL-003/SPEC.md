# SKILL-003: Rails Executable Architecture Skill

## Overview

A new skill `rails-executable-architecture` covering ArchSpec.rb and Packwerk
as the executable architecture layer: machine-verifiable layer boundaries
(vertical, via ArchSpec presets and rules) and domain boundaries (horizontal,
via Packwerk packages with enforced public APIs).

## Problem

Prose architecture guidance drifts. The documents prescribe executable
architecture — rules compiled in `Archspec.rb` that fail CI when a file
appears in a forbidden directory or a job references `Current` — and Packwerk
packages with `enforce_dependencies: strict` for domain isolation. No skill
in this pack teaches an agent to establish, configure, or maintain these
executable architecture constraints in a consuming Rails project.

## Scope

### In Scope

- ArchSpec.rb configuration: presets (`architecture :vanilla_rails`,
  layered variants), component rules (`can_only_use`, `cannot_use`,
  `must_be_empty`, `cannot_reference_constants`, `cycle`), and
  `archspec_todo.yml` ratcheted baselines with `--check-todo` CI enforcement.
- Packwerk configuration: `packs/*/package.yml`, `enforce_dependencies:
  strict`, public API enforcement, acyclic dependency graphs, and the
  combination with Rails engines for true isolation.
- The vertical (ArchSpec: layer rules) vs horizontal (Packwerk: domain
  boundaries) distinction and when to use each.
- Legacy adoption patterns: `archspec_todo.yml` fingerprinted entries,
  `packwerk update-todo` discipline, and `enforce_dependencies` ratcheting
  from `false` to `strict`.

### Out of Scope

- Duplicating Rails application structure guidance owned by
  `rails-architecture` (MVC boundaries, request-flow mapping).
- Duplicating RuboCop plugin configuration owned by the `rubocop` skill.
- Duplicating the quality-gate integration owned by `rails-quality-gate`.
- Duplicating anti-overengineering philosophy owned by `stack-minimality`.

## Actors

- AI coding agent establishing architecture constraints in a Rails project
- Human architect approving the initial ArchSpec.rb configuration
- CI pipeline executing `archspec check --check-todo` and `packwerk check`

## Functional Requirements

- FR-001: The skill shall describe ArchSpec.rb presets and component rules
  with at least four rule types (`cannot_use`, `must_be_empty`,
  `cannot_reference_constants`, `can_only_use`) and their enforcement
  semantics.
- FR-002: The skill shall describe the `archspec_todo.yml` ratcheted
  baseline with fingerprinted entries and `--check-todo` CI enforcement.
- FR-003: The skill shall describe Packwerk package boundaries with
  `enforce_dependencies` and public API enforcement, including the caveat
  that Packwerk core checks only constant-reference dependencies.
- FR-004: The skill shall state the vertical (ArchSpec) vs horizontal
  (Packwerk) distinction and when to apply each.

## Non-Functional Requirements

- NFR-001: The SKILL.md body shall stay within the skill size gate (≤500
  lines) with a reference template under `references/`.
- NFR-002: The skill's description shall trigger on ArchSpec, Packwerk,
  architecture specification, layer boundaries, domain boundaries,
  architecture drift, and package boundaries keywords.

## Acceptance Criteria

- ACC-001: `skills/rails-executable-architecture/SKILL.md` exists, passes
  the size gate, and validates under `ruby scripts/validate_skills.rb`.
- ACC-002: The skill's description includes trigger keywords for ArchSpec,
  Packwerk, architecture specification, layer boundaries, and domain
  boundaries.
- ACC-003: The skill names at least 4 ArchSpec rule types with enforcement
  semantics.
- ACC-004: The skill describes the archspec_todo.yml ratcheted baseline
  with --check-todo CI enforcement.
- ACC-005: The skill describes Packwerk package boundaries with
  enforce_dependencies and the constant-reference-only caveat.
- ACC-006: The skill states the vertical vs horizontal distinction.
- ACC-007: The skill is registered in `skill-manifest.yml` with a routing
  row in `router/ROUTING.md`.
- ACC-008: A static contract evaluation exists under `evals/`.
- ACC-009: The full validation gate passes.

## Edge Cases

- A consuming project is a simple monolith with no packs — only ArchSpec
  layer rules apply; Packwerk is unnecessary.
- A consuming project is a multi-domain monolith with packs — both
  ArchSpec (layers) and Packwerk (domains) apply.
- A legacy project has hundreds of existing boundary violations — the
  ratcheted baseline absorbs them; new violations are blocked.

## Dependencies

- Existing `rails-architecture` skill (referenced for MVC boundary concepts)
- Existing `rails-quality-gate` skill (referenced for gate integration)

## Risks

- RISK-001: ArchSpec and Packwerk are specific tools that may evolve.
  Mitigated by referencing their documentation and stating the skill covers
  the concepts, not exact tool versions.

## Open Questions

- OQ-001: Should the reference template cover both ArchSpec and Packwerk
  in one file or separate files? Resolved: one file covering both, since
  they are complementary (vertical + horizontal).

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Rails application structure / MVC boundaries | reuse | `skills/rails-architecture/SKILL.md` covers request-flow mapping and MVC responsibility boundaries |
| Quality-gate integration | reuse | `skills/rails-quality-gate/SKILL.md` covers the gate that runs archspec/packwerk checks |
| Anti-overengineering philosophy | reuse | `skills/stack-minimality/SKILL.md` covers when NOT to introduce boundaries |
| ArchSpec.rb configuration and rules | new | No skill covers executable architecture specification |
| Packwerk package boundaries | new | No skill covers modular monolith domain isolation |
| Vertical vs horizontal architecture enforcement | new | No skill makes this distinction |
