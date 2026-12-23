# Rails database/schema changes

Reference for the `rails-database-engineering` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Rails database/schema changes

For database changes:
- resolve Rails, adapter, and database versions first;
- inspect schema, existing indexes/constraints, data volume, and deployment order;
- treat migrations as rolling-deployment contracts;
- separate expand/backfill/cutover/contract when compatibility requires it;
- preserve database invariants with constraints where the database is the authoritative writer boundary;
- use bounded/idempotent backfills;
- make transaction, locking (`select_for_update` / `with_lock` ordering), isolation, `counter_cache` / atomic counters, `strict_loading`, partial indexes, and multi-tenant scoping explicit (see isolation-and-locking reference);
- size connection pools against aggregate application concurrency and database limits;
- require query-plan evidence for query/index performance claims;
- test migration and database behavior at the owning boundary.
