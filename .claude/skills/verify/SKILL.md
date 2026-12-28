---
name: verify
description: Use when you need to build, test, lint, and runtime-verify changes in this repository before declaring completion.
---

# Verification Skill

## Purpose
Provide a repeatable, deterministic verification ladder for this repository so
agents prove behavior rather than assume it.

## Repository inspection
This is a Ruby skill pack (not a Rails app). Canonical checks:
- `ruby scripts/validate_skills.rb`
- `ruby scripts/validate_patterns.rb`
- `ruby scripts/validate_evals.rb`
- `ruby scripts/audit_benchmark_quality.rb`
- `ruby scripts/audit_corpus_quality.rb`
- `ruby bin/skill-pack-verify --root .`
- `ruby bin/cross-pack-verify` (when companion packs are installed)

## Verification ladder
1. **Fast (inner loop):** `bash scripts/agent-verification/run-validators.sh fast`
   - skill + pattern validators.
2. **Full:** `bash scripts/agent-verification/run-validators.sh full`
   - adds eval, benchmark, corpus audits and skill-pack-verify.
3. **MCP smoke (optional):** `echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | ruby bin/mcp-server`
4. **Cross-pack (if companions present):** `ruby bin/cross-pack-verify`

## Application/runtime verification
This repository has no runtime server. "Runtime" verification means the MCP
server starts and responds, and validators execute without environment errors.
If a change touches `bin/mcp-server`, run the MCP smoke test.

## NO-GO behavior
If any check fails, stop. Report the failing command, exit code, and diagnostic
output. Do not weaken validators or tests to obtain green. Do not claim
completion.

## Known environmental constraint
Several routing-campaign specs require a clean git worktree (`git status --porcelain`
empty) because the underlying runner refuses to plan/execute on a dirty tree.
When operating-layer files are uncommitted, `bin/validate` reports these as
failures even though the content is correct. Confirm on a clean tree (e.g. in an
isolated worktree) before declaring NO-GO. This is expected, not a regression.

## Diagnostics
Capture stdout/stderr and exit codes. Bind evidence to the exact commit SHA
tested (`git rev-parse HEAD`).

## Evidence
Report: commands run, exit codes, commit SHA, checks not run and why.