# API-only Rails applications

Reference for the `rails-api-integration` skill. Load it on demand when a Rails application is API-only or exposes a JSON API surface.

## Bootstrap and middleware

API-only applications reduce middleware and view layers. Inspect the generated middleware stack, authentication, session/cookie behavior, CSRF, CORS, rate limiting, and error rendering before changing defaults.

Rules:

1. Do not assume browser-oriented middleware is present in an API-only app.
2. Keep request/response contracts explicit and versioned.
3. Use serializers or explicit JSON rendering; do not leak Active Record internals.
4. Keep authentication and authorization separate and test both.
5. Make rate limits, quotas, and abuse handling explicit.
6. Use idempotency keys for retryable mutations.
7. Preserve backward compatibility for documented API clients.
8. Test status codes, error shapes, and content types.

## Common concerns

- authentication: token, session, OAuth, or signed request schemes;
- authorization: tenant and resource scoping;
- versioning: URL, header, or content negotiation;
- serialization: allowlisted fields only;
- pagination and filtering;
- rate limiting and abuse prevention;
- webhook authenticity and replay;
- CORS and trusted origins;
- error reporting without sensitive data.

## Verification

- [ ] API-only middleware assumptions are documented.
- [ ] Response contracts and error shapes are tested.
- [ ] Authentication and authorization are independently tested.
- [ ] Rate limits and abuse paths are covered.
- [ ] Backward compatibility is considered for documented clients.