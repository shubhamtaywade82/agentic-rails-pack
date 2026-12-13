# SKILL-004: Rails Structural Analysis Skill

## Overview

A new skill `rails-structural-analysis` covering Flay (AST duplication
detection), Reek (OO smell detection), Flog (ABC complexity pain scoring),
and RubyCritic (which unifies all three with branch-delta CI gating).

## Problem

GitClear's 2026 telemetry reports a +81% rise in duplicated code blocks
in AI-authored changes. No skill in this pack teaches an agent to detect
structural duplication (Flay), object-oriented design smells (Reek), or
unreadable method complexity (Flog) — the three deterministic tools the
Evidence-First Rails Engineering policy prescribes as the structural
analysis layer.

## Scope

### In Scope

- Flay: AST-based structural duplication detection, mass thresholds, and
  its role as the duplicate-block tripwire.
- Reek: OO smell detection (Feature Envy, Long Parameter List, Data Clump,
  Utility Function), `.reek.yml` Rails-friendly configuration, and legacy
  todo generation.
- Flog: ABC complexity pain scoring, `--methods-only` mode to skip DSL
  declarations, and pain-threshold interpretation.
- RubyCritic: unifying all three with `--mode-ci --branch origin/main
  --maximum-decrease 0` for branch-delta CI gating.

### Out of Scope

- Duplicating RuboCop complexity metrics owned by `rails-quality-gate` and
  `rubocop` (Flay/Reek/Flog are structural, not line-based).
- Duplicating anti-overengineering philosophy owned by `stack-minimality`.
- Duplicating quality-gate integration owned by `rails-quality-gate`.

## Actors

- AI coding agent running structural analysis on a Rails project
- CI pipeline executing RubyCritic branch-delta checks

## Functional Requirements

- FR-001: The skill shall name Flay, Reek, and Flog with the specific AI
  failure mode each targets.
- FR-002: The skill shall describe RubyCritic as the unifier with
  `--mode-ci --branch --maximum-decrease 0` for branch-delta gating.
- FR-003: The skill shall provide a Rails-friendly `.reek.yml` guidance
  (disabling IrresponsibleModule, excluding db/migrate, etc.).
- FR-004: The skill shall explain when structural analysis findings are
  advisory versus blocking.

## Non-Functional Requirements

- NFR-001: SKILL.md within the size gate with a reference under `references/`.
- NFR-002: Trigger keywords for Flay, Reek, Flog, RubyCritic, duplication,
  smell, pain, structural analysis.

## Acceptance Criteria

- ACC-001: `skills/rails-structural-analysis/SKILL.md` exists, passes the
  size gate, and validates.
- ACC-002: The skill names Flay, Reek, and Flog with their AI failure modes.
- ACC-003: The skill describes RubyCritic `--mode-ci` branch-delta gating.
- ACC-004: The skill provides Rails-friendly Reek configuration guidance.
- ACC-005: The skill is registered in `skill-manifest.yml` with a routing row.
- ACC-006: A static contract evaluation exists under `evals/`.
- ACC-007: The full validation gate passes.

## Edge Cases

- A consuming project has thousands of existing smells — the legacy todo
  baseline absorbs them; new code meets the standard.
- Flay finds duplication that is coincidental, not authoritative — the
  skill must distinguish business-knowledge duplication (deduplicate
  immediately) from coincidental similarity (wait for the rule of three).

## Dependencies

- Existing `rails-quality-gate` skill (referenced for gate integration)
- Existing `stack-minimality` skill (referenced for abstraction timing)

## Risks

- RISK-001: Flay/Reek/Flog exit codes are not CI-standardized standalone.
  Mitigated by recommending RubyCritic as the unified CI entrypoint.

## Open Questions

- OQ-001: Cover all three tools in one skill or split? Resolved: one skill,
  since they are one layer (structural analysis) and RubyCritic unifies them.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Quality-gate integration | reuse | `skills/rails-quality-gate/SKILL.md` covers the gate that runs structural checks |
| Abstraction timing philosophy | reuse | `skills/stack-minimality/SKILL.md` covers when NOT to abstract |
| Flay/Reek/Flog/RubyCritic tool guidance | new | No skill covers structural analysis tools |
