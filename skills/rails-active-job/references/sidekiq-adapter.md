# Sidekiq Adapter

Reference for the `rails-active-job` skill. Load it on demand when the repository's queue adapter resolves to `:sidekiq`. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`. Active Job is the routing destination for queue work; this reference covers the operational surface that is specific to Sidekiq and not owned by the framework-level Active Job contract.

## Resolve before relying on Sidekiq-specific behavior

1. Resolve the installed `sidekiq` gem version (Sidekiq 7's `redis-client` differs from Sidekiq 6's `connection_pool` + `redis`).
2. Resolve the Active Job queue adapter from `ApplicationJob.queue_adapter` (it should be `:sidekiq`).
3. Resolve the Redis version and topology (single-instance or Sentinel; Sidekiq does not support Redis Cluster).
4. Inspect `config/initializers/sidekiq.rb` for the `Sidekiq.configure_server` / `Sidekiq.configure_client` blocks.
5. Inspect `config/routes.rb` for the `Sidekiq::Web` mount and any auth wrapper.
6. Inspect `app/jobs/` for `sidekiq_options` declarations.

Do not assume Sidekiq 7 semantics when the Gemfile.lock pins 6.x.

## `sidekiq_options` — per-job configuration

`sidekiq_options` configures queue, retry, dead-set retention, backtrace, and locking for a single job class. It is the Sidekiq equivalent of Active Job's `queue_as`, `retry_on`, and `discard_on` declarations — but the option names and semantics are Sidekiq-specific.

```ruby
class FulfilOrderJob < ApplicationJob
  queue_as :fulfilment
  self.queue_adapter = :sidekiq  # explicit per-job override of the global adapter

  sidekiq_options(
    queue: :fulfilment,           # may also be set via queue_as
    retry: 5,                     # Sidekiq retry count; Active Job's `retry_on` is a separate, earlier retry layer
    dead: 5,                      # jobs that exceed retry are moved to the dead set; this is the retention count
    backtrace: 5,                 # store N lines of backtrace in the dead-set payload
    lock: :until_executed         # sidekiq-unique-jobs extension; not part of Sidekiq core
  )

  sidekiq_retry_in do |count, exception|
    # Sidekiq-specific retry backoff: return seconds (Integer), :kill, :discard, or nil
    # (nil = Sidekiq's default (count**4) + 15 backoff). No other symbols are accepted.
    case exception
    when RateLimited
      (count + 1) * 60
    else
      (count**4) + 15 + rand(30)
    end
  end
end
```

Document explicitly when `sidekiq_options` is used instead of Active Job's framework-level options. Under `:sidekiq`, both layers run: Active Job's `retry_on` / `discard_on` are `rescue_from` handlers executed inside the job (default `retry_on`: 5 attempts, 3 seconds apart), and when those attempts are exhausted the exception re-raises and Sidekiq's own retry/dead-set pipeline takes over (default: 25 retries with `(count ** 4) + 15` backoff). Mixing the two without declaring the intent is a contract drift: plan the total attempt ceiling deliberately.

## Strict vs priority queue ordering

Sidekiq pulls queues in the order declared in `sidekiq.yml` (or the `:queues` config). Two modes matter:

- **Strict ordering** (each queue declared once, no weights): Sidekiq fully drains `queue_a` before pulling from `queue_b`. Use this when one queue must always take priority. There is no `strict:` option key — the mode is derived from how queues are declared.
- **Weighted ordering** (per-queue weights, e.g. `- [default, 5]` / `- [mailers, 1]`, or CLI `-q default,5 -q mailers,1`): Sidekiq samples proportionally. Listing the same queue name twice is an error ("queues: default cannot be defined twice"), not a weighting mechanism.

Solid Queue's `limits_concurrency` (covered in the `concurrency-queues-scheduling` reference) is the per-key concurrency limit; Sidekiq's `strict`/weighted is the per-queue pull ordering. They are not equivalent. Choose per-key concurrency when overlap violates a contract; choose strict queue ordering when a whole queue must take priority.

## Sidekiq Web UI security

`Sidekiq::Web` is a Rack app mounted into the Rails router. It exposes queue state, retries, dead-set, and live job management (delete, retry, kill). It must be authenticated and rate-limited.

```ruby
# config/routes.rb
authenticate ->(user) { user.admin? } do
  mount Sidekiq::Web => "/admin/sidekiq"
end
```

Do not mount `Sidekiq::Web` at a public path without authentication. Beyond the obvious "anyone can kill jobs" risk, the Web UI also exposes argument payloads — which may contain PII, tokens, or signed Global IDs that should not be world-readable.

For IP allowlisting without Devise/Pundit:

```ruby
# config/initializers/sidekiq.rb
require "ipaddr"

allowed_ips = %w[10.0.0.0/8 192.168.0.0/16].map { |cidr| IPAddr.new(cidr) }

Rails.application.config.middleware.insert_before 0, Rack::IP do |ip|
  allowed_ips.any? { |range| range.include?(ip) }
end
```

For basic auth without Devise:

```ruby
Sidekiq::Web.use(Rack::Auth::Basic) do |user, password|
  ActiveSupport::SecurityUtils.secure_compare(user, ENV.fetch("SIDEKIQ_WEB_USER")) &
    ActiveSupport::SecurityUtils.secure_compare(password, ENV.fetch("SIDEKIQ_WEB_PASS"))
end
```

`secure_compare` prevents timing attacks. Read credentials from `Rails.application.credentials` or environment; never hardcode.

## Redis connection pooling

Sidekiq 7 uses the `redis-client` gem directly. Sidekiq 6 uses `connection_pool` + `redis`. The configuration blocks are not interchangeable.

Sidekiq 7:

```ruby
Sidekiq.configure_server do |config|
  config.redis = {
    url: ENV.fetch("REDIS_URL"),
    network_timeout: 5,
    pool_timeout: 5,
    size: 12  # server-side pool size; see calculation below
  }
end

Sidekiq.configure_client do |config|
  config.redis = {
    url: ENV.fetch("REDIS_URL"),
    size: 5  # client-side pool size; smaller because it serves one Puma process
  }
end
```

Pool sizing: Sidekiq 7 sizes its server-side pool automatically from the configured concurrency (the heartbeat and scheduler each need a connection); a fixed `size:` is only needed when you run more capsules or embedded jobs than the default budget covers. Sidekiq 6 used `(concurrency × processes) + 5`. A too-small pool produces `Redis::CannotConnect` and `WaitTimeout` errors under load.

For Sentinel failover, configure the master `name:` plus its `sentinel` list (`redis-client` semantics):

```ruby
config.redis = {
  url: "redis://mymaster",
  name: "mymaster",
  sentinels: ENV.fetch("REDIS_SENTINELS", "").split(",").map { |s| { host: s, port: 26379 } }
}
```

Sidekiq raises an error on Redis Cluster node lists: Sidekiq is not safe to run on Redis Cluster. Single-instance or Sentinel only.

Do not namespace Redis (`REDIS_NAMESPACE`) unless you control every writer. Namespacing interacts poorly with Sidekiq's scheduling and cron extensions, and adds a per-command prefix cost. Prefer a dedicated Redis database (`/0`, `/1`, …) over a namespace.

## Retry, dead set, and `Sidekiq::RetrySet`

Sidekiq's retry pipeline is independent of Active Job's `retry_on`. Under `:sidekiq`:

1. A job raises → Sidekiq moves it to the retry set with a backoff (default: `(count ** 4) + 15` seconds, capped at `retry:` 25 attempts by default).
2. After `retry:` attempts, the job moves to the dead set (defaults: 10,000 dead jobs kept for 6 months — `dead_max_jobs` / `dead_timeout_in_seconds`).
3. Manual operations: `Sidekiq::RetrySet.new.retry_all` / `kill_all` for bulk, or per-entry `Sidekiq::Job#retry` / `#delete`; `Sidekiq::DeadSet.new.clear` for the dead set. There is no per-set `retry(label)` and no separate "killed set" — `Sidekiq::Job#kill` moves an entry into the DeadSet.

```ruby
# Operational cleanup script — never run on a live production Redis without a maintenance window
Sidekiq::DeadSet.new.each do |job|
  next unless job.klass == "FulfilOrderJob"
  next unless job.retried_at && job.retried_at < 30.days.ago

  job.delete  # removes the dead job; kill would only re-score it and reset its expiry
end
```

When using Active Job + Sidekiq, the `ActiveJob::QueueAdapters::SidekiqAdapter::JobWrapper` is the class Sidekiq actually enqueues. Since Sidekiq 6.5, `sidekiq_options` declared on the Active Job class are merged into the JobWrapper's payload at enqueue time, so per-job `sidekiq_options` on `FulfilOrderJob` are honored. For Sidekiq 7 global defaults, use `Sidekiq.default_job_options` (or `configure_server` / `configure_client` blocks) — `Sidekiq.options` was removed in the 7.0 API refactoring.

## Sidekiq Cron vs Solid Queue recurring tasks

`sidekiq-cron` and Sidekiq Enterprise's Periodic Jobs (configured via `config.periodic` in an initializer, not a gem named `sidekiq-ent-cron`) schedule jobs on a cron expression. Solid Queue (Rails 8 default) declares recurring tasks in `config/recurring.yml` (Solid Queue 1.0+; the pre-1.0 single-file `config/solid_queue.yml` layout is gone). They are not interchangeable.

`sidekiq-cron`:

```yaml
# config/schedule.yml
daily_account_rebuild:
  cron: "0 2 * * *"
  class: "RebuildAccountJob"
  queue: :low
  args: [{ mode: :full }]
```

```ruby
# config/initializers/sidekiq.rb
require "sidekiq/cron"

schedule = YAML.safe_load(File.read("config/schedule.yml"))
schedule.each { |name, config| Sidekiq::Cron::Job.create(name:, cron: config["cron"], class: config["class"], args: config["args"]) }
```

Solid Queue:

```yaml
# config/recurring.yml (Solid Queue 1.0+, Rails 8 default queue backend)
production:
  daily_account_rebuild:
    class: "RebuildAccountJob"
    schedule: every day at 2:00am
    args: [{ mode: :full }]
    queue: low
```

When migrating `sidekiq-cron` → Solid Queue recurring, translate `cron: "0 2 * * *"` → `schedule: 0 2 * * *` or the equivalent natural-language form (`schedule: every day at 2:00am`): Solid Queue parses schedules with Fugit, which accepts both cron expressions and natural language. Both forms are deterministic; verify with a dry-run before relying on the schedule.

## Sidekiq sharding

For multi-tenant workloads where one tenant's job volume should not block another, Sidekiq supports sharding across Redis instances: create one pool per shard with `Sidekiq::RedisConnection.create` and route pushes with `Sidekiq::Client.via(pool)` (or `Sidekiq::Client.new(pool:)`). Each Sidekiq process executes jobs from exactly one Redis instance, so a shard needs its own process; the OSS Web UI only reads the default pool. The pattern is:

```ruby
# config/initializers/sidekiq.rb
TENANT_POOL_A = Sidekiq::RedisConnection.create(url: ENV.fetch("TENANT_A_REDIS_URL"))
TENANT_POOL_B = Sidekiq::RedisConnection.create(url: ENV.fetch("TENANT_B_REDIS_URL"))
```

```ruby
# route a specific push to a shard
Sidekiq::Client.via(TENANT_POOL_A) do
  FulfilOrderJob.perform_later(order)
end
```

Do not introduce sharding without measuring. The operational complexity (one Redis and one Sidekiq process per shard, monitoring and failover per shard, Web UI blind beyond the default pool) is real. Prefer a single Redis with queue isolation (`queue_as :tenant_123`) when throughput allows.

## Sidekiq 7 migration notes

Migrating from Sidekiq 6 to 7 touches three surfaces:

1. **Redis client**: replace `gem "redis", "~> 4"` with `gem "redis-client"` in the Gemfile. The `Sidekiq.configure_server { |c| c.redis = { ... } }` block is largely the same, but `network_timeout` and `pool_timeout` keys replace some legacy options.
2. **Connection pool sizing**: Sidekiq 7 auto-sizes its server-side pool from concurrency; Sidekiq 6 needed `(concurrency × processes) + 5`. Recompute only if you run extra capsules or embedded jobs.
3. **Capsules** (Sidekiq 7.0+): `Sidekiq.configure_server { |c| c.capsule("default") { |cap| cap.concurrency = 10 } }` replaces per-queue concurrency. This is closer to Solid Queue's `limits_concurrency`.

Migration order matters: step one major version at a time — run 6.x, fix its deprecation warnings, then bump to 7.x (there is no migration script; `sidekiqctl` was removed in Sidekiq 6.0), verify the queue state on Redis, and let Bundler pull `redis-client` as a dependency of 7.x rather than bumping both at once under load.

## Verification

For Sidekiq-specific changes, verify:

1. `bundle exec sidekiq --verbose` boots and connects to Redis without `Redis::CannotConnect`.
2. `Sidekiq::Queue.new.size` returns a sensible number for each declared queue.
3. The Web UI mounts at the intended path and requires authentication (curl the path unauthenticated; expect 401/403).
4. A test job enqueued under `:sidekiq` completes during a request-spec (set `queue_adapter = :test` in the spec helper to avoid network Redis; see the `rspec-job-and-mail-enqueue` pattern in the shared catalog).
5. `Sidekiq::RetrySet.new.size` is bounded; if it is growing, the retry pipeline is failing closed instead of moving jobs to the dead set.
6. `Sidekiq::DeadSet.new.size` is under the configured `dead:` limit.
7. For Sidekiq 7: `Sidekiq.redis { |r| r.call("PING") }` returns `"PONG"` from both server and client configurations.

Never run Sidekiq against production Redis without a maintenance window when changing concurrency, pool size, or capsule configuration.

## Source foundation

- Sidekiq 7 wiki: https://github.com/sidekiq/sidekiq/wiki
- Sidekiq 6 → 7 migration: https://github.com/sidekiq/sidekiq/blob/main/docs/7.0-Upgrade.md
- `redis-client` gem: https://github.com/redis-rb/redis-client
- Sidekiq Enterprise (cron, unique jobs, batches): https://sidekiq.org/products/enterprise
- `sidekiq-cron` (community): https://github.com/sidekiq-cron/sidekiq-cron
- Active Job's Sidekiq adapter: `ActiveJob::QueueAdapters::SidekiqAdapter` in the Rails source

The Sidekiq operational surface is the adapter's own; Active Job is the routing destination.
