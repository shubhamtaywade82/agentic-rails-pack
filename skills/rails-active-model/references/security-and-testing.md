# Security and privacy

Reference for the `rails-active-model` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Security and privacy

Treat model-like objects as input/output boundaries.

Review:

- mass-assignment-like construction of privileged fields;
- unsafe URL parameters;
- sensitive serialization;
- error leakage;
- callbacks doing privileged side effects;
- cross-tenant object reuse.

Never treat validation success as authorization.

Never expose secrets through serialization, errors, to_param, or debugging output.

## Testing and linting

Rails provides Active Model lint tests for validating the model protocol expected by Rails consumers. Use lint tests for reusable model-like objects.

Test at the smallest boundary:

- initialization;
- casting/defaults;
- validations/errors;
- conversion/naming;
- dirty lifecycle;
- callbacks;
- serialization;
- translation;
- form/view integration;
- lint protocol.

Use request/system tests only where actual Rails integration is part of the contract.
