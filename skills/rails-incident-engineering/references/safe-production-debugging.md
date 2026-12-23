# Safe production debugging

Reference for the `rails-incident-engineering` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Safe production debugging

Prefer, in order:
1. existing dashboards and structured telemetry;
2. read-only log/error search;
3. read-only application/resource inspection;
4. bounded diagnostic queries;
5. controlled, reversible configuration or feature changes;
6. rollback, roll-forward, or traffic controls when justified;
7. state-changing interventions only with explicit ownership and recovery awareness.

Before a production command or code change, identify blast radius, required privilege, reversibility, concurrency/duplicate-execution risk, data mutation, auditability, and user-visible effect.

Never execute destructive SQL, arbitrary code, mass data edits, or broad logging changes merely because they might reveal the cause.
