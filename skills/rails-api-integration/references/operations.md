# Compatibility

Reference for the `rails-api-integration` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Compatibility

Potentially breaking changes include removing/renaming fields, changing field types/nullability, changing status semantics, changing pagination semantics, making optional input required, changing authentication requirements, or narrowing accepted values.

Classify compatibility impact before implementation. Inspect callers and rollout order.

Never call a change backward compatible merely because the server still boots.

## Observability

Propagate correlation where applicable across:

inbound request
-> domain operation
-> outbound dependency
-> webhook/job

Record safe structured metadata such as provider, operation, status class, latency, retry count, request/correlation ID, and non-secret idempotency identifiers.

Do not log credentials, signatures, authorization headers, or unnecessary raw payloads.

Use `rails-observability` for the logging/instrumentation contract.

## Rollout compatibility

Consider old/new clients, old/new webhook processors, and old/new queued payloads during rolling deployment.

For provider migrations, isolate provider-specific behavior behind an adapter instead of spreading conditionals through the domain.
