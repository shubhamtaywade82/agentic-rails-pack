# Rails API and integration changes

Reference for the `rails-api-integration` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Rails API and integration changes

For API and integration changes:
- classify the boundary as inbound API, outbound provider, webhook, internal API, or asynchronous integration;
- resolve Rails/Ruby versions and existing routing, versioning, serializer, authentication, security, and error conventions;
- treat inbound and third-party payloads as untrusted;
- define request/response/error contracts explicitly;
- classify changes as additive or breaking before implementation;
- isolate provider-specific schemas behind adapters rather than leaking them into the domain;
- require bounded network timeouts for outbound HTTP;
- classify retryable versus permanent failures and never use unbounded retries;
- never retry ambiguous non-idempotent mutations without an idempotency mechanism;
- verify webhook authenticity before domain processing and make duplicate/replay behavior explicit;
- make idempotency key scope, persistence, fingerprinting, and duplicate-result semantics explicit;
- preserve correlation identifiers across request/dependency/job/webhook boundaries where applicable;
- exclude credentials, signatures, authorization headers, and sensitive payloads from logs/errors;
- test wire contracts and failure paths with fake transports/request tests;
- consider old/new client, worker, and webhook compatibility during rollout.
