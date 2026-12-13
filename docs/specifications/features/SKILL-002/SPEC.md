# SKILL-002: Rails Agent Config Security Skill

## Overview

A new skill `rails-agent-config-security` that teaches an agent to treat agent
instruction and settings files as security-sensitive executable code —
scanning for hidden-Unicode rules poisoning, establishing CODEOWNERS
governance over agent control planes, and understanding the supply-chain
attack vectors that target multi-host agent configurations.

## Problem

Agent instruction files (AGENTS.md, CLAUDE.md, .cursor/rules) and agent
settings files (.claude/settings.json, .codex/config.toml, .cursor/hooks.json)
have become an active supply-chain attack vector. Hidden-Unicode characters
can inject invisible malicious instructions that evade human PR review;
agent settings files can execute shell hooks without asking the model; and
cross-tool vulnerabilities allow one host to execute another host's hooks.
No skill in this pack covers this threat class — `rails-security` covers
application-level security (CSRF, XSS, injection) but not agent-config
supply-chain attacks.

## Scope

### In Scope

- A new skill `rails-agent-config-security` covering the security of agent
  instruction files and agent settings files as a distinct threat class.
- Hidden-Unicode scanning guidance: zero-width characters (U+200B-200F),
  bidirectional overrides (U+202A-202E), tag characters (U+E0000-E007F),
  and variation selectors, with a reference scanner template.
- CODEOWNERS governance: placing AGENTS.md, CLAUDE.md, .claude/, .cursor/,
  .codex/, .opencode/, .agents/, and quality-gate scripts under mandatory
  senior review.
- The instruction-file vs settings-file distinction: Markdown persuades the
  model; JSON/TOML/TS configurations execute code without model involvement.
- Agent settings write-protection: preventing agents from modifying their
  own hooks, permission rules, or .env files.
- Cross-tool risk awareness: CVE-2026-48124 (Cursor executing Claude hooks),
  the Miasma worm pattern, and the downloads-folder AGENTS.md attack.

### Out of Scope

- Duplicating application-level Rails security owned by `rails-security`
  (CSRF, XSS, SQL injection, session security).
- Duplicating security architecture and threat modeling owned by
  `rails-security-engineering`.
- Duplicating Brakeman or bundler-audit usage owned by `rails-security`.
- OS-level sandboxing configuration (documented as out of scope in
  `agent-workflow/references/execution-control.md`).
- Host-specific hook adapter templates.

## Actors

- AI coding agent working in a Rails project with agent-config files
- Human security reviewer approving CODEOWNERS changes
- CI pipeline executing the hidden-Unicode scanner on every PR

## Functional Requirements

- FR-001: The skill shall describe the instruction-file vs settings-file
  threat distinction with at least one concrete attack example for each.
- FR-002: The skill shall name the dangerous Unicode codepoint ranges
  (zero-width, bidi, tag characters) and provide a reference scanner
  template under references/.
- FR-003: The skill shall describe CODEOWNERS governance for agent control
  planes, listing the specific file paths that require senior review.
- FR-004: The skill shall describe agent settings write-protection:
  preventing agents from modifying their own hooks, permission rules,
  or .env files.
- FR-005: The skill shall reference `rails-security` and
  `rails-security-engineering` for application-level security without
  duplicating them.

## Non-Functional Requirements

- NFR-001: The SKILL.md body shall stay within the skill size gate (≤500
  lines, ≤~5,000 estimated tokens).
- NFR-002: The skill's description shall trigger on agent config security,
  rules poisoning, hidden unicode, CODEOWNERS, agent settings, supply chain,
  and instruction file security keywords.

## Acceptance Criteria

- ACC-001: `skills/rails-agent-config-security/SKILL.md` exists, passes the
  skill size gate, and validates under `ruby scripts/validate_skills.rb`.
- ACC-002: The skill's description includes trigger keywords for agent
  config security, rules poisoning, hidden unicode, CODEOWNERS, and
  agent settings.
- ACC-003: The skill names the dangerous Unicode codepoint ranges
  (U+200B-200F, U+202A-202E, U+E0000-E007F) with the attack mechanism
  for each.
- ACC-004: A reference scanner template exists under references/ that an
  agent can adapt for the consuming project's CI.
- ACC-005: The skill lists the specific file paths requiring CODEOWNERS
  review (AGENTS.md, CLAUDE.md, .claude/, .cursor/, .codex/, .opencode/,
  .agents/, bin/rails-quality-gate).
- ACC-006: The skill describes the instruction-file vs settings-file
  distinction with at least one attack example for each class.
- ACC-007: The skill is registered in `skill-manifest.yml` with a routing
  row in `router/ROUTING.md`.
- ACC-008: A static contract evaluation exists under `evals/` covering the
  skill's key invariants.
- ACC-009: `./bin/validate` passes with all new artifacts present.

## Edge Cases

- A consuming project has no CODEOWNERS file — the skill must guide creating
  one with the agent control-plane paths.
- A consuming project has agents from multiple hosts — the skill must
  warn about cross-tool hook execution.
- An agent needs to edit its own settings for a legitimate reason — the
  skill must describe the approval workflow.

## Dependencies

- Existing `rails-security` and `rails-security-engineering` skills
  (referenced for application-level security)
- Existing `rails-quality-gate` skill (referenced for the gate entrypoint
  the CODEOWNERS protects)

## Risks

- RISK-001: The skill could overlap with `rails-security-engineering`
  supply-chain coverage. Mitigated by the Out of Scope boundary: this skill
  owns agent-config supply-chain attacks specifically, not general
  dependency supply chains.
- RISK-002: The Unicode codepoint list could become stale as new attack
  techniques emerge. Mitigated by the reference template being adaptable
  and by the skill stating the codepoint ranges as examples, not an
  exhaustive list.

## Open Questions

- OQ-001: Should the reference scanner be a Ruby script or a Bash script?
  Resolved: Ruby, matching this pack's tooling language and the consuming
  project's stack.

## Reuse Decisions

| Capability | Decision | Evidence |
|---|---|---|
| Application-level Rails security (CSRF, XSS, injection) | reuse (reference `rails-security`) | `skills/rails-security/SKILL.md` covers the full Rails Security Guide surface |
| Security architecture and threat modeling | reuse (reference `rails-security-engineering`) | `skills/rails-security-engineering/SKILL.md` covers trust boundaries, abuse cases, defense in depth |
| Quality-gate entrypoint | reuse (reference `rails-quality-gate`) | `skills/rails-quality-gate/SKILL.md` covers the gate that CODEOWNERS protects |
| Hidden-Unicode scanning | new | No skill covers Unicode codepoint security in agent files |
| CODEOWNERS governance for agent control planes | new | No skill covers this governance pattern |
| Agent-config supply-chain attacks (CVE awareness) | new | No skill covers cross-tool hook execution or rules poisoning |
| Instruction-file vs settings-file threat distinction | new | No skill makes this distinction |
