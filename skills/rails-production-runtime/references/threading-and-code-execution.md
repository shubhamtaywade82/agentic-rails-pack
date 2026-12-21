# Threading and code execution in Rails

Reference for the `rails-production-runtime` skill. Load it on demand when a change touches concurrency, executor pools, background threads, or code execution context.

## Concurrency model

Rails applications run in a multi-threaded, multi-process environment. Puma threads share one process and one database connection pool. Background threads, jobs, caches, and HTTP clients can contend with request threads unless their ownership is explicit.

Inspect:

- `config/puma.rb` workers and threads;
- database pool size and checkout timeouts;
- Solid Queue process and thread configuration;
- external HTTP client pools and timeouts;
- shared caches and in-memory state;
- request middleware and streaming endpoints;
- job enqueue and retry behavior;
- process signal and shutdown handling.

## Rules

1. Do not share mutable request state across threads without synchronization.
2. Do not assume one request equals one thread for the whole request lifecycle; streaming, middleware, and callbacks can retain threads.
3. Size thread pools against database and downstream capacity, not only CPU.
4. Keep long-running or blocking work out of request threads; use Active Job or a dedicated worker.
5. Do not create unbounded `Thread.new` calls in request paths.
6. Prefer bounded executors, semaphores, or queue-backed workers for background work.
7. Use `ActiveSupport::Executor` / reloader hooks when code must run in a Rails execution context outside a request.
8. Do not cache per-request objects in process-global state.
9. Treat thread-local state as request-scoped unless explicitly documented and tested.
10. Keep database transactions short; never hold locks across HTTP, mail, or job enqueue.

## Puma and Solid Queue

- Puma threads share the configured database pool; `RAILS_MAX_THREADS` is not independent capacity.
- Solid Queue workers consume the same or a separate process and pool; calculate aggregate demand.
- Graceful shutdown must drain both web and job work before the platform hard-kill deadline.
- Phased and hot restarts have different preload and compatibility constraints; verify against the installed Puma version.

## Testing

- Test concurrency with deterministic fixtures and bounded thread counts.
- Avoid `sleep` in concurrency tests; use barriers, queues, or latches.
- Test shutdown and timeout behavior explicitly.
- Test database connection exhaustion under realistic worker/thread counts.
- Run concurrency tests with `PARALLEL_WORKERS=1` when diagnosing ordering failures.

## Verification

- [ ] Thread counts are sized against database and downstream capacity.
- [ ] No unbounded threads are created in request paths.
- [ ] Shared mutable state is documented and synchronized.
- [ ] Shutdown drains in-flight work within the platform deadline.
- [ ] Concurrency tests pass without sleeps or timing assumptions.