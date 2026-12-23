# Advanced PostgreSQL and multi-database behavior

Load this when a change uses PostgreSQL features Active Record does not abstract, multi-database roles, replicas, partitioning, or tenant/shard boundaries.

## PostgreSQL version and extension support

- Verify the installed PostgreSQL version and available extensions before using partitioning, materialized views, GIN/BRIN indexes, `LISTEN`/`NOTIFY`, stored procedures, or advanced index types.
- Keep migrations and application code compatible with the oldest supported database in production and CI.
- Prefer Active Record abstractions first; drop to raw SQL only at a clear boundary with tests and rollback planning.

## Partitioning and large tables

- Partition only when query patterns and maintenance benefits justify the added complexity.
- Ensure partition keys, constraints, and index strategy match actual query filters.
- Plan partition creation, attachment, and backfill as separate, reversible steps.
- Test queries across partition boundaries and empty partitions.

## Materialized views and advanced indexes

- Use materialized views for expensive read models with explicit refresh strategy and staleness expectations.
- Use GIN, BRIN, partial, and expression indexes only when query plans demonstrate benefit.
- Create indexes concurrently in production where supported; account for lock and build time.
- Keep index definitions and constraints in migrations, not ad hoc SQL.

## LISTEN / NOTIFY and eventing

- Treat `LISTEN`/`NOTIFY` as a best-effort notification channel, not a durable queue.
- Make consumers idempotent and tolerant of missed or duplicate notifications.
- Keep payload small and versioned; do not put secrets in notifications.
- Test reconnect, lag, and duplicate-delivery behavior.

## Multi-database and roles

- Treat each database role as a separate consistency boundary.
- Account for replication lag, read-after-write behavior, and failover in application flows.
- Keep writes and reads on the intended role; do not assume a replica is immediately consistent.
- Test migrations and schema changes against both roles.

## Tenant, shard, and replica assumptions

- Document tenant, shard, and replica assumptions in the owning boundary.
- Avoid cross-shard transactions unless the database and application explicitly support them.
- Keep tenant isolation explicit in queries, jobs, caches, and exports.
- Test isolation under concurrency and failure.

## Rolling deploys and compatibility

- Keep schema changes compatible with old and new application versions during deploys.
- Separate destructive changes from application cutover.
- Verify rollback and roll-forward plans before production changes.
- Run migrations and backfills with bounded, resumable steps.

## Review checklist

- [ ] PostgreSQL version and extensions verified
- [ ] partition/index strategy justified by query plans
- [ ] multi-database roles and lag are accounted for
- [ ] tenant/shard/replica assumptions are documented
- [ ] migrations are rolling-deploy compatible
- [ ] advanced features have tests and rollback plans
