# SKILL-005: Rails Design Decision Skill

## Overview

A new skill `rails-design-decision` covering scope-gated design decisions:
S0–S3 scope tiers with different artifact requirements per tier, and the
Implementation Design Decision (IDD) report for S2/S3 work with
rejected-alternatives sections.

## Problem

AI agents need a deterministic way to decide when a change requires
upfront design review versus when it can proceed directly. Without scope
tiers, agents either over-engineer trivial fixes with full reports or
under-review architectural changes. `planning-spec` covers spec authoring
but not the scope-tier system or the IDD report format.

## Scope

### In Scope

- S0–S3 scope tiers: S0 (trivial, <30 LOC, no report), S1 (localized,
  5-line inline plan), S2 (cross-domain/schema/auth, full IDD report with
  human sign-off), S3 (architectural, IDD + ADR + ArchSpec update).
- The Implementation Design Decision (IDD) report template: architecture
  fit, reuse inventory, rejected alternatives, cognitive-load rationale,
  migration safety, behavioral tests.
- Deterministic tie-breaking for mixed-architecture repositories: accepted
  ADR > recent active strata > local subdomain pattern > Vanilla Rails
  least-power default.
- Two-cycle cap on agent-driven design revisions before human decision.

### Out of Scope

- Duplicating spec authoring owned by `planning-spec`.
- Duplicating ADR format owned by `ruby-domain-modeling` and
  `cross-session-memory`.
- Duplicating architecture classification owned by
  `rails-executable-architecture`.

## Actors

- AI coding agent classifying a task into a scope tier
- Human engineer reviewing S2/S3 IDD reports

## Functional Requirements

- FR-001: The skill shall define S0–S3 scope tiers with trigger criteria
  and required artifacts per tier.
- FR-002: The skill shall provide the IDD report template with at least:
  scope tier, architecture classification, reuse inventory, rejected
  alternatives, safeguards preserved, and verification plan.
- FR-003: The skill shall state the deterministic tie-breaking rules for
  mixed-architecture repositories (ADR > recent > local > Vanilla Rails).
- FR-004: The skill shall cap agent-driven design revisions at two cycles
  before human sign-off is required.

## Acceptance Criteria

- ACC-001: `skills/rails-design-decision/SKILL.md` exists, passes the size
  gate, and validates.
- ACC-002: The skill defines S0–S3 with trigger criteria and artifacts.
- ACC-003: The skill provides the IDD report template.
- ACC-004: The skill states the deterministic tie-breaking rules.
- ACC-005: The skill is registered in `skill-manifest.yml` with routing.
- ACC-006: A static contract evaluation exists under `evals/`.
- ACC-007: The full validation gate passes.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Spec authoring | reuse | `skills/planning-spec/SKILL.md` covers writing specs |
| ADR format | reuse | `skills/ruby-domain-modeling/references/context-and-adrs.md` covers ADR structure |
| Architecture classification | reuse | `skills/rails-executable-architecture/SKILL.md` covers ArchSpec classification |
| Scope-tier system (S0-S3) | new | No skill covers deterministic scope classification |
| IDD report template | new | No skill covers the design-decision report format |
| Mixed-architecture tie-breaking | new | No skill covers this decision procedure |
