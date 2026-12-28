---
name: agentic-task
description: Use when a task is larger than a single edit and needs outcome-first delegation with investigation, planning, implementation, verification, and independent review.
---

# Agentic Task Workflow

## Purpose
Standardize how large engineering tasks are delegated in this repository so that
outcomes are verified with evidence rather than assumed.

## Activation
Activate for any task that touches more than one file, changes a public contract,
or requires investigation before implementation. Skip for trivial single-line fixes.

## Repository inspection
Before planning, inspect:
- `AGENTS.md` (canonical contract) and `CLAUDE.md` (pointer).
- `skill-manifest.yml`, `router/ROUTING.md`, `router/ROUTING_CASES.yml`.
- `.ai-kit/project.yml` and existing feature state.
- Git status and current branch.

## Workflow
1. **Outcome intake** — restate the desired outcome, constraints, invariants, and
   acceptance criteria (ACC-NNN style). Ask the user only when an unresolved
   decision materially changes design or risk.
2. **Investigation** — delegate to the `investigator` agent (fresh context) to
   map existing capabilities, reuse opportunities, and risks. Record findings.
3. **Plan** — produce a small-slice plan (TASK-NNN) with a verification command
   per task. Run `kit validate-plan` when using the SDLC kit.
4. **Implementation** — delegate bounded slices to the `implementer` agent.
   Prefer reuse over new abstractions. Keep diffs minimal.
5. **Verification** — run `scripts/agent-verification/run-validators.sh` (fast then
   full). For pack changes also run `bin/validate` and `bin/skill-pack-verify`.
6. **Independent review** — delegate to `independent-reviewer` agent with the diff
   and claims, but NOT the implementation rationale. Require reproduction evidence.
7. **Evidence report** — commit SHA, commands run, results, unverified areas,
   risks, remaining human decisions. Report NO-GO if acceptance criteria unmet.

## Autonomy boundaries
- Allowed: local reversible edits, running tests/validators, creating branches.
- Ask before: commits, pushes, PRs, schema changes, external contract changes.
- Never: merge, deploy, delete production data, weaken protected tests or validators,
  force push, modify CI policy without review.

## Verification
- `bash scripts/agent-verification/run-validators.sh fast` (inner loop)
- `bash scripts/agent-verification/run-validators.sh full` (before completion)
- `bin/validate` and `ruby bin/skill-pack-verify --root .`

## Evidence reporting
Report exact commands, exit codes, commit SHA, unverified areas, and risks.
Do not claim a check passed unless it ran successfully.