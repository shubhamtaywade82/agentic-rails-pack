---
name: implementation-review
description: Use when reviewing a completed change against its requirements before accepting or merging.
---

# Implementation Review Skill

## Purpose
Review changes for requirement traceability, regression risk, and verification
evidence quality. The reviewer must not have implemented the change.

## Inputs
- Stated requirements / acceptance criteria.
- The diff (`git diff` against base).
- Verification evidence (commands, exit codes, SHA).
- Independent reviewer findings (if any).

## Review checklist
1. **Requirement traceability** — map each acceptance criterion to code and tests.
2. **Regression analysis** — identify changes to shared abstractions, routing,
   manifest, or validators that could affect other skills.
3. **Security / data integrity** — secrets, path traversal, eval of untrusted input,
   command injection in scripts.
4. **Compatibility** — manifest schema, cross-pack contracts, public skill names.
5. **Verification evidence** — were checks actually run on the final SHA? Are there
   unrun checks disclosed?
6. **Test integrity** — no weakened validators, no deleted evals, no skipped tests.

## Output
- Findings with severity (high/medium/low), affected behavior, reproduction
  command, and smallest safe remediation.
- Confirmed defects only; label unconfirmed claims as unconfirmed.
- Recommendation: GO / NO-GO with rationale.

## Do not
- Modify implementation or weaken checks during review.
- Report speculative findings as confirmed defects.