# Minimality and side-effect boundaries

Reference for the `ai-code-review` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Minimality and side-effect boundaries

Only after correctness and security have been assessed, review whether code, dependencies, indirection, or speculative flexibility can be removed without weakening the contract. Smaller code is not automatically safer. Never simplify away authorization, validation, accessibility, observability, tests, transactions, database constraints, or recovery controls.

Do not execute production deployments, destructive data operations, secret rotation, permission changes, releases, or merges without separate explicit authorization and suitable tool permissions.
