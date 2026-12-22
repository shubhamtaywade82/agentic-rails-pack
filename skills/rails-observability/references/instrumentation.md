# Active Support instrumentation

Reference for the `rails-observability` skill. Load it on demand when a change adds, subscribes to, or relies on `ActiveSupport::Notifications` events.

## Event contract

Instrumentation is an observability contract. Define event names, payloads, timing, and subscriber ownership before adding subscribers.

Inspect:

- existing event names and subscriber registration;
- event payload contents and cardinality;
- whether subscribers run synchronously in the request/job path;
- subscriber failure and exception behavior;
- duplicate subscriber registration;
- test isolation for subscribers;
- log and metric cardinality;
- sensitive data in payloads.

## Rules

1. Use stable, documented event names.
2. Keep payloads small and bounded.
3. Do not put secrets, tokens, request bodies, or personal data in payloads.
4. Treat subscribers as observational; they must not change business outcomes.
5. Do not register duplicate subscribers accidentally.
6. Prefer structured payloads over string interpolation.
7. Measure before adding high-cardinality instrumentation.
8. Keep instrumentation failure from masking the primary operation unless failure is the intended contract.
9. Test subscriber behavior deterministically.
10. Document events that other teams or dashboards depend on.

## Common Rails events

Review the installed Rails version's documented hooks before relying on exact names or payloads. Typical areas include:

- request processing and controller actions;
- Active Record SQL and transaction events;
- cache read/write and miss events;
- Active Job enqueue/perform events;
- mail delivery events;
- Action Cable connection and broadcast events;
- custom domain events.

Do not assume an event name or payload exists in every Rails version.

## Rails.event structured reporting

Rails 8.1+ provides `Rails.event` for structured operational events. Resolve the Rails version before adopting it; on earlier versions use the existing instrumentation boundary or report the gap.

- Define a stable event name and the owning boundary.
- Include only bounded, operationally useful fields, with request or job correlation where available.
- Filter credentials, tokens, and sensitive payloads before emission.
- Keep emission observational: event delivery must not become a prerequisite for domain correctness.
- Do not duplicate an existing instrumentation contract.
- Test emitted event names, payload shape, correlation, and filtering.

## Subscriber design

- Register subscribers once during boot or in a clearly owned initializer.
- Keep subscriber work short; offload expensive work to jobs.
- Avoid database writes from subscribers unless that is the explicit contract.
- Make subscriber failures observable without turning them into request failures unless required.
- Use correlation IDs in payloads rather than reconstructing request state.

## Testing

- Subscribe in a test-scoped block and unsubscribe afterward.
- Assert event names, payload keys, and counts, not incidental timing.
- Test that subscribers do not alter business outcomes.
- Avoid global subscriber state leaking between examples.
- Test custom events with deterministic inputs.

## Verification

- [ ] Event names and payloads are documented.
- [ ] No sensitive data is emitted.
- [ ] Subscribers are registered once and cleaned up in tests.
- [ ] Subscriber failures are observable and bounded.
- [ ] Instrumentation does not change business behavior.