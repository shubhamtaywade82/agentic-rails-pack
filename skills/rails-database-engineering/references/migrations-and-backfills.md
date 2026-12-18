# Production Migration Playbooks, Nullability, Type Changes, and Backfills

Load when planning or reviewing production DDL migrations, index builds, constraint validation, type changes, or backfills.

## Rolling-deploy expand/backfill/contract pattern

```text
expand -> deploy compatible application -> backfill -> validate -> contract
```

Old and new application versions overlap during rolling deployments. Never drop or rename columns in the same deploy that stops reading them unless zero overlap is guaranteed.

## Reversible vs irreversible migrations

Prefer `change` when Rails infers reversibility; use `reversible` or explicit `up`/`down` otherwise. Use `ActiveRecord::IrreversibleMigration` explicitly when a migration destroys data—never claim rollback safety for destructive changes.

## PostgreSQL concurrent indexes & DDL transactions

```text
assess lock risk -> decide concurrent build -> disable_ddl_transaction! -> create index concurrently -> verify valid index
```

`CREATE INDEX CONCURRENTLY` cannot run inside a transaction block and leaves an `INVALID` index on failure; document cleanup/recovery explicitly.

## Constraints & foreign keys

Enforce invariants at the DB boundary (`unique`, `NOT NULL`, foreign keys, `CHECK` constraints) in addition to UX validations:

1. Audit orphan rows and clean invalid data.
2. Add the constraint without holding long table locks (separate validation when supported).
3. Handle constraint violations explicitly in application code.

## Nullability transitions

```text
add/write-compatible default -> backfill NULL rows -> prevent new NULL writes -> validate no NULLs -> add NOT NULL
```

## Type changes

Before rewriting column types on large tables: assess current values, table size, native DB casts, lock duration, dual-read/dual-write or expand/contract, and rollback.

## Resumable bounded backfills

Use `in_batches`/`find_each` with deterministic cursors, checkpoints, throttling, and explicit completion criteria. Remember `update_all` bypasses validations and callbacks—test DB state separately.

## Production migration reference example

```ruby
class AddConcurrentIndexAndConstraint < ActiveRecord::Migration[8.0]
  disable_ddl_transaction! # required for algorithm: :concurrently

  def up
    add_index :invoices, :customer_id, algorithm: :concurrently
    add_check_constraint :invoices, "total_cents >= 0", name: "invoices_total_cents_nonnegative"
  end

  def down
    remove_check_constraint :invoices, name: "invoices_total_cents_nonnegative"
    remove_index :invoices, :customer_id, algorithm: :concurrently
  end
end
```
