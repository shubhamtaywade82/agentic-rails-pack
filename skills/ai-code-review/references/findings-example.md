# Findings example

Reference for the `ai-code-review` skill. Load it on demand for an illustrative review finding report shape. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

A review finding must identify a reproducible failure scenario, rather than only saying that the code is unsafe:

```markdown
## Findings

- **[P1] Order lookup is not scoped to the current tenant**
  - Location: `app/controllers/orders_controller.rb:18`
  - Scenario: an authenticated user supplies an order ID owned by another tenant.
  - Impact: the request can disclose a record outside the user's authorized scope.
  - Evidence: the lookup uses `Order.find(params[:id])`; no later authorization check protects this action.
  - Action: scope the lookup through the server-derived tenant and add a request test that asserts cross-tenant access is denied.
  - Status: confirmed after tracing the request path and verifying the authorization boundary.
```

This is an illustrative report shape, not a claim about any real repository. Only use a concrete location and mark a finding confirmed after verifying the actual code path.

