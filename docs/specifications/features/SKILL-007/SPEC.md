# SKILL-007: Rails Gradual Typing Skill

## Overview

A new skill `rails-gradual-typing` covering selective static typing for
Rails applications: Sorbet (inline `sig` blocks, Tapioca RBI generation)
for high-blast-radius seams, and RBS+Steep for teams preferring unannotated
Ruby files.

## Problem

AI agents generate code with silent nil crashes, interface drift, and
wrong parameter types. Blanket static typing on an ActiveRecord monolith
creates maintenance friction from metaprogramming. The documents
prescribe **selective seam typing** — applying types only to high-risk
boundaries (payments, auth, Packwerk public APIs) — but no skill covers
this.

## Scope

### In Scope

- Sorbet: inline `sig` blocks, `# typed: strict` magic comments, Tapioca
  RBI generation for Rails metaprogramming, runtime type checks (`T.must`,
  `T.cast`), and per-file gradual adoption.
- RBS+Steep: separate `.rbs` signature files, `rbs_rails` for ActiveRecord
  generation, `Steepfile` directory targeting, and when to prefer RBS over
  Sorbet (shared gems, clean .rb files).
- The selective-seam principle: type only payments, auth boundaries,
  Packwerk public APIs, and extracted gems — not the whole monolith.
- The Sorbet vs RBS+Steep comparison with a clear decision matrix.

### Out of Scope

- Duplicating RuboCop plugin configuration (rubocop-sorbet is covered by
  the `rubocop` skill).
- Duplicating TypeScript guidance (owned by react-agent-skills).

## Acceptance Criteria

- ACC-001: SKILL.md exists, passes the size gate, and validates.
- ACC-002: The skill names Sorbet and RBS/Steep with their differences.
- ACC-003: The skill states the selective-seam principle.
- ACC-004: The skill is registered with a routing row.
- ACC-005: A contract evaluation exists.
- ACC-006: The full validation gate passes.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| RuboCop-sorbet plugin | reuse | `skills/rubocop/SKILL.md` covers rubocop-sorbet in its plugin ecosystem |
| Selective typing for Rails seams | new | No skill covers Sorbet/RBS for Rails boundary contracts |
