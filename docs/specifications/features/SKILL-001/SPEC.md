# SKILL-001: Rails Quality Gate Skill

## Overview

A new skill `rails-quality-gate` that teaches an agent to establish a single
deterministic verification entrypoint in a consuming Rails project — one
command that every host (Claude Code, Cursor, Codex, OpenCode, CI, git hooks)
invokes identically, with RuboCop cop families selected for documented AI
failure modes, ratcheted baselines for legacy code, and standardized exit
codes that agent hooks can act on.

## Problem

AI coding agents working in Rails projects need a single deterministic
verification entrypoint. Without one, each host runs different lint subsets,
legacy code blocks strict enforcement, and agents learn they can pass a weaker
gate. No skill in this pack currently teaches an agent to establish, configure,
or maintain such a gate in a consuming Rails project. The `rubocop` skill
covers the plugin ecosystem broadly but does not frame cop families against
AI failure modes, describe ratcheted baselines, or standardize exit codes for
agent consumption.

## Scope

### In Scope

- A new skill `rails-quality-gate` guiding the establishment of a unified
  deterministic verification entrypoint (`bin/rails-quality-gate` or
  equivalent) in a consuming Rails project.
- RuboCop cop families selected for documented AI failure modes:
  error-masking (`Lint/SuppressedException`, `Style/RescueStandardError`),
  validation bypasses (`Rails/SkipsModelValidations`, `Rails/SaveBang`),
  query efficiency (`Rails/FindEach`, `Rails/Pluck`, `Rails/WhereExists`),
  complexity ceilings (`Metrics/AbcSize`, `Metrics/MethodLength`,
  `Metrics/ClassLength`), and test assertion presence
  (`RSpec/NoExpectationExample` or `Minitest/NoAssertions`).
- Ratcheted baseline methodology: snapshot legacy violations into
  `.rubocop_todo.yml`, enforce full standards on new and modified code, and
  permit baseline files only to shrink.
- Brakeman `--compare` baselines and bundler-audit integration for
  zero-regression gating.
- Exit-code standardization: 0 = pass, 2 = policy violation with actionable
  stderr, 1 = environment malfunction.
- Git hook and CI wiring guidance so humans and agents execute the identical
  gate.

### Out of Scope

- Duplicating Brakeman or bundler-audit domain guidance owned by
  `rails-security` and `rails-security-engineering`.
- Duplicating RuboCop plugin configuration basics owned by the `rubocop`
  skill.
- Duplicating Rails anti-pattern detection owned by `rails-architecture`.
- Creating executable scripts inside this skill pack.
- Host-specific hook adapter templates.
- ArchSpec or Packwerk executable architecture.

## Actors

- AI coding agent working in a consuming Rails project
- Human engineer configuring the project's quality gate
- CI pipeline executing the gate on every pull request

## Functional Requirements

- FR-001: The skill shall guide the agent to create a single quality-gate
  entrypoint script that wraps RuboCop, Brakeman, bundler-audit, and the
  project's test suite behind one command with mode flags.
- FR-002: The skill shall name at least 5 RuboCop cop families with the
  specific AI failure mode each targets.
- FR-003: The skill shall describe the ratcheted baseline methodology with
  a shrink-only rule and a concrete enforcement example.
- FR-004: The skill shall standardize exit codes: 0 pass, 2 violation with
  actionable stderr, 1 environment error; and explain why RuboCop's exit 1
  alone is insufficient for agent hooks.
- FR-005: The skill shall reference `rubocop`, `rails-security`, and
  `rails-security-engineering` for domain details without duplicating them.

## Non-Functional Requirements

- NFR-001: The SKILL.md body shall stay within the skill size gate (≤500
  lines, ≤~5,000 estimated tokens) with deeper knowledge in `references/`.
- NFR-002: The skill's description shall trigger on quality-gate, lint-gate,
  CI-gate, verification entrypoint, RuboCop baseline, and ratchet keywords.

## Acceptance Criteria

- ACC-001: `skills/rails-quality-gate/SKILL.md` exists, passes the skill size
  gate, and validates under `ruby scripts/validate_skills.rb`.
- ACC-002: The skill's description includes trigger keywords for
  quality-gate, lint-gate, CI-gate, verification entrypoint, RuboCop baseline,
  and ratchet.
- ACC-003: The skill names at least 5 RuboCop cop families with the AI
  failure modes they target.
- ACC-004: The skill describes the ratcheted baseline methodology with a
  shrink-only rule and a concrete `.rubocop_todo.yml` enforcement example.
- ACC-005: The skill standardizes exit codes and explains why RuboCop's exit
  1 alone is insufficient for agent hooks.
- ACC-006: The skill references `rubocop`, `rails-security`, and
  `rails-security-engineering` for domain details without duplicating their
  content.
- ACC-007: The skill is registered in `skill-manifest.yml` with a routing row
  in `router/ROUTING.md` that does not collide with existing skill ownership.
- ACC-008: A static contract evaluation exists under `evals/` covering the
  skill's key invariants.
- ACC-009: `./bin/validate` passes with the new skill, eval, manifest entry,
  and routing row present.

## Edge Cases

- A consuming project has no existing `.rubocop.yml` — the skill must guide
  creating one from scratch with the targeted cop families.
- A consuming project has thousands of legacy RuboCop offenses — the skill
  must guide the ratcheted baseline snapshot so CI starts green.
- A consuming project uses RSpec, not Minitest — the skill must reference
  the correct test-assertion cop (`RSpec/NoExpectationExample`).

## Dependencies

- Existing `rubocop` skill (referenced for plugin ecosystem and loading
  mechanics)
- Existing `rails-security` and `rails-security-engineering` skills
  (referenced for Brakeman and bundler-audit domain details)

## Risks

- RISK-001: The skill could overlap with `rubocop` skill content. Mitigated
  by the Out of Scope boundary and by referencing rather than duplicating.
- RISK-002: The ratcheted baseline guidance could be misread as permission to
  suppress violations. Mitigated by stating the shrink-only rule explicitly
  and prohibiting baseline growth.

## Open Questions

- OQ-001: Should the skill include a reference implementation of the gate
  script under `references/`? Resolved: yes, as a template the consuming
  project adapts — this is in scope for the `references/` directory.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| RuboCop plugin configuration | reuse | `skills/rubocop/SKILL.md` covers plugin ecosystem, `.rubocop.yml` configuration, and CI linting |
| Brakeman + bundler-audit usage | reuse | `skills/rails-security/SKILL.md` and `skills/rails-security-engineering/SKILL.md` cover Brakeman and bundler-audit in CI |
| Rails anti-pattern detection | reuse | `skills/rails-architecture/SKILL.md` covers MVC boundaries and request-flow review |
| Quality-gate entrypoint concept | new | No skill in `skills/` covers a unified deterministic verification entrypoint for consuming projects |
| Ratcheted baseline methodology | new | No skill covers `.rubocop_todo.yml` shrink-only enforcement or Brakeman `--compare` baselines |
| AI-failure-mode-targeted cop selection | new | `skills/rubocop/SKILL.md` covers the plugin ecosystem broadly but does not frame cop families against AI failure modes |
