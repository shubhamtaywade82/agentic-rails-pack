# SKILL-008: Rails Git Hooks Skill

## Overview

A new skill `rails-git-hooks` covering git hook configuration (lefthook,
pre-commit, pre-push) and the named verification tools `strong_migrations`
and `Bullet`/`strict_loading` that the quality gate invokes.

## Problem

Git hooks are the enforcement point where human and agent commits execute
identical quality checks. `strong_migrations` and `Bullet` are named tools
in the Evidence-First verification step but are not covered by any skill.

## Scope

### In Scope

- Lefthook configuration: parallel pre-commit jobs (audit + staged gate)
  and pre-push jobs (full pr-mode gate).
- `strong_migrations`: zero-downtime migration safety, dangerous-operation
  blocking (removing columns, changing types, adding indexes non-concurrently).
- `Bullet`/`strict_loading`: N+1 query detection in development and test,
  `strict_loading!` for production enforcement.

### Out of Scope

- Duplicating the gate script owned by `rails-quality-gate`.
- Duplicating host hook adapters owned by `rails-host-adapters`.

## Acceptance Criteria

- ACC-001: SKILL.md exists, passes the size gate, and validates.
- ACC-002: The skill names lefthook, strong_migrations, and Bullet.
- ACC-003: The skill is registered with a routing row.
- ACC-004: A contract evaluation exists.
- ACC-005: The full validation gate passes.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Quality-gate entrypoint | reuse | `skills/rails-quality-gate/SKILL.md` owns the gate the hooks invoke |
| Host hook adapters | reuse | `skills/rails-host-adapters/SKILL.md` owns agent-host hook wiring |
| Git hook configuration + named tools | new | No skill covers lefthook, strong_migrations, or Bullet |
