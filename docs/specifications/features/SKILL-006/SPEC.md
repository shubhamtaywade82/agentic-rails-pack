# SKILL-006: Rails Host Adapters Skill

## Overview

A new skill `rails-host-adapters` covering thin host-specific hook adapter
templates for Claude Code, Cursor, Codex CLI, OpenCode, and Antigravity —
each delegating to the same portable quality gate, never duplicating lint
logic.

## Problem

Each agent host (Claude Code, Cursor, Codex, OpenCode, Antigravity) has a
different hook mechanism (JSON settings, TOML config, TypeScript plugins).
Without thin adapter templates, each host's config ends up duplicating
lint logic, creating the exact drift the quality gate was designed to
prevent.

## Scope

### In Scope

- The thin-adapter principle: host hooks normalize event payloads into a
  file path or shell command, invoke the portable gate, and translate the
  exit code into the host's native block/feedback format.
- Claude Code: `.claude/settings.json` PreToolUse/PostToolUse/Stop hooks
  with exit-code-2 semantics and `stop_hook_active` loop guard.
- Cursor: `.cursor/hooks.json` with `failClosed: true` and the version
  caveat (Cursor >= 3.0.0 for cross-tool CVE fix).
- OpenCode: `.opencode/plugins/*.ts` with `tool.execute.before/after` and
  the v1/v2 API-shape caveat.
- Codex CLI: `.codex/hooks.json` with hash-trust activation and Starlark
  `.codex/rules/` execpolicy.
- Antigravity: `.agents/hooks.json` with the schema-verification caveat.

### Out of Scope

- Duplicating quality-gate logic owned by `rails-quality-gate`.
- Duplicating security scanning owned by `rails-agent-config-security`.

## Functional Requirements

- FR-001: The skill shall state the thin-adapter principle (host hooks
  delegate to the gate, never duplicate lint logic).
- FR-002: The skill shall name at least 4 hosts with their hook mechanisms
  and key caveats.
- FR-003: The skill shall describe the exit-code-2 blocking semantics and
  the fail-open vs fail-closed distinction.

## Acceptance Criteria

- ACC-001: SKILL.md exists, passes the size gate, and validates.
- ACC-002: The skill names Claude Code, Cursor, OpenCode, and Codex with
  their hook mechanisms.
- ACC-003: The skill states the thin-adapter principle.
- ACC-004: The skill is registered with a routing row.
- ACC-005: A contract evaluation exists.
- ACC-006: The full validation gate passes.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Quality-gate entrypoint | reuse | `skills/rails-quality-gate/SKILL.md` owns the gate the adapters call |
| Agent-config security | reuse | `skills/rails-agent-config-security/SKILL.md` owns the governance |
| Host adapter templates | new | No skill covers host-specific hook wiring |
