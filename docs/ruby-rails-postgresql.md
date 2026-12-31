# PostgreSQL and Active Record for Ruby and Rails

How to design tables, write queries, add indexes, use locks, change a live database, and find out why it is slow.

**Defaults:** Ruby 3.3+, Rails 8.1, PostgreSQL 16 or later, RSpec. This is a companion to `ruby-rails-handbook.md`; "Handbook 16" means section 16 of that file. "Patterns 6.3" means section 6.3 of `ruby-rails-design-patterns.md`.

## Contents

1. [How to use this](#1-how-to-use-this)
2. [The core rules](#2-the-core-rules)
3. [Find the answer by problem](#3-find-the-answer-by-problem)
4. [Designing tables](#4-designing-tables)
5. [Reading with Active Record](#5-reading-with-active-record)
6. [Writing with Active Record](#6-writing-with-active-record)
7. [SQL worth knowing](#7-sql-worth-knowing)
8. [Reading a query plan](#8-reading-a-query-plan)
9. [Indexes](#9-indexes)
10. [Transactions](#10-transactions)
11. [Locks](#11-locks)
12. [Changing a live database](#12-changing-a-live-database)
13. [Large tables](#13-large-tables)
14. [JSON, arrays, ranges and search](#14-json-arrays-ranges-and-search)
15. [Connections and timeouts](#15-connections-and-timeouts)
16. [Vacuum, statistics and settings](#16-vacuum-statistics-and-settings)
17. [More than one database](#17-more-than-one-database)
18. [Protecting data](#18-protecting-data)
19. [Finding out what is wrong](#19-finding-out-what-is-wrong)
20. [Active Model: models without a table](#20-active-model-models-without-a-table)
21. [Testing](#21-testing)
22. [Reviewing, and working with AI agents](#22-reviewing-and-working-with-ai-agents)

**Appendices:** [A. PostgreSQL versions](#a-postgresql-versions) · [B. Where to look in the Rails guides](#b-where-to-look-in-the-rails-guides) · [C. Glossary](#c-glossary) · [D. Upkeep and credits](#d-upkeep-and-credits)

---

## 1. How to use this

**New to PostgreSQL?** Read sections 2, 4, 5, 8 and 9 in order. **Something is slow or stuck right now?** Go to section 19. **About to run a migration in production?** Section 12.

**About the code.** The classes, migrations, specs and diagnostic queries here ran on Rails 8.1.4.1 and PostgreSQL 16. Most short usage lines were tried on the tables below. Lines that name other tables, such as `subscriptions`, are illustrations. Configuration for replicas, PgBouncer and server settings was not run.

**About the numbers.** Timings come from one small test machine with 50,000 customers and 1,000,000 orders, all in memory. Use them to compare two ways of doing something. Your own times will differ, and reads from disk are much slower.

These tables are used throughout:

```ruby
class CreateShop < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.text :email, null: false
      t.text :name, null: false
      t.text :country
      t.integer :orders_count, null: false, default: 0
      t.timestamps
      t.index "lower(email)", unique: true, name: "index_customers_on_lower_email"
    end

    create_table :orders do |t|
      t.references :customer, null: false, foreign_key: true
      t.text :status, null: false, default: "open"
      t.bigint :total_cents, null: false
      t.datetime :placed_at, null: false
      t.integer :lock_version, null: false, default: 0
      t.timestamps
      t.check_constraint "total_cents >= 0", name: "orders_total_not_negative"
      t.check_constraint "status IN ('open', 'paid', 'cancelled')", name: "orders_status_known"
    end

    create_table :accounts do |t|
      t.text :name, null: false
      t.bigint :balance_cents, null: false, default: 0
      t.check_constraint "balance_cents >= 0", name: "accounts_balance_not_negative"
    end
  end
end
```

```ruby
class Customer < ApplicationRecord
  has_many :orders, dependent: :restrict_with_exception
end

class Order < ApplicationRecord
  belongs_to :customer
  enum :status, { open: "open", paid: "paid", cancelled: "cancelled" }, validate: true
end

class Account < ApplicationRecord
end
```

## 2. The core rules

1. **Let the database protect the data.** Required columns, uniqueness, foreign keys and simple limits belong in the schema. Validations give people good messages; they do not stop two requests at the same moment.
2. **Know how many queries a page runs.** The number must not grow with the number of rows.
3. **Look at the plan before adding an index,** and again afterwards.
4. **An index serves a query.** Build it from the `where` and the `order`, in that order.
5. **Keep transactions short.** No HTTP calls, no mail, no waiting for a person.
6. **Read then write needs protection.** Use one SQL statement, a lock, or a unique index.
7. **Lock rows in a fixed order.**
8. **Every migration must be safe while the old code is still running.**
9. **Set timeouts.** A query without a limit can take the whole app down.
10. **Never change a big table in one statement.** Use small batches.
11. **Never put user input into an SQL string.** Pass it as a value.
12. **Measure on data of realistic size.** Every query is fast on ten rows.

## 3. Find the answer by problem

| Problem | See |
|---|---|
| A page is slow | 19.1 |
| Everything is slow or stuck | 19.2 |
| "could not obtain a connection from the pool" | 15.1 |
| Too many queries on one page | 5.2 |
| I need the newest few children for each parent | 5.3 |
| The query ignores my index | 9.4 |
| Which columns, in which order? | 9.2 |
| Page 10,000 of a list is slow | 13.1 |
| `count` is slow | 13.2 |
| Two people changed the same record | 11.2 |
| Money or stock went wrong under load | 11.1 |
| Deadlock detected | 11.3 |
| "current transaction is aborted" | 10.3 |
| `raise ActiveRecord::Rollback` did nothing | 10.2 |
| Add a column, index or foreign key to a big table | 12.2 |
| Delete or update millions of rows | 13.3 |
| Bookings must not overlap | 14.3 |
| Search by words, or by part of a name | 14.4 |
| JSON column or real columns? | 14.1 |
| UUID or number as primary key? | 4.2 |
| Keep customers' data apart | 18.2 |
| A row is missing from `where.not` | 5.5 |

---

## 4. Designing tables

### 4.1 Choosing types

| Data | Use | Avoid, and why |
|---|---|---|
| Text of any length | `text` | `varchar(255)`: the limit has no speed benefit. If a limit matters, add a `CHECK` |
| Money | `bigint` in the smallest unit, or `numeric` | `float`: it cannot store 0.1 exactly |
| A moment in time | `datetime` | A string, or a local time without its zone |
| A day | `date` | A time at midnight, which moves between zones |
| Yes or no | `boolean`, `null: false`, with a default | A nullable boolean has three values |
| One of a few names | `text` with a `CHECK`, and a string `enum` in Rails | An integer enum: reordering the list changes old rows |
| A period | `tstzrange` or `daterange` | Two columns, if overlaps matter (14.3) |
| Flexible extra data | `jsonb` | `json`, which cannot be indexed the same way |
| IP address | `inet` | Text |
| Large files | Active Storage | `bytea`, which bloats backups and memory |

**About `datetime`.** Rails creates `timestamp without time zone` and stores UTC, which works as long as every program does the same. If other programs read the database, use `timestamptz` for new tables:

```ruby
# config/initializers/postgresql.rb
ActiveSupport.on_load(:active_record_postgresqladapter) do
  self.datetime_type = :timestamptz
end
```

**PostgreSQL's own enum type** (`create_enum`) is compact, but a value can never be removed. A `CHECK` is easier to change.

### 4.2 Primary keys

| | `bigint` (default) | UUID v7 | UUID v4 |
|---|---|---|---|
| Size of the index for 200,000 rows | 4.4 MB | 8.2 MB | 8.3 MB |
| New rows go | At the end | Near the end | All over the index |
| Shows how many records you have | Yes | No | No |
| Shows when a row was created | Roughly | Yes | No |
| Can be created outside the database | No | Yes | Yes |

- **Use `bigint` unless you have a reason.** It is smaller and easier to read in logs.
- **Do not expose it if the number tells people something.** Keep `bigint` inside and add a random public id: `has_secure_token :public_id`, with a unique index.
- **If you need UUIDs, prefer v7.** Random v4 ids touch pages all over the index, which hurts once the index no longer fits in memory. PostgreSQL 18 has `uuidv7()`. Before that, `SecureRandom.uuid_v7` works in Ruby 3.3.
- **With random UUIDs, `first` and `last` make no sense.** Set `self.implicit_order_column = "created_at"`.
- **Composite keys** (`primary_key: [:shop_id, :id]`) suit partitioned and tenant tables. Elsewhere they make routes, forms and associations harder.
- **An old table with an `integer` key** stops accepting rows after 2,147,483,647. Section 19.3 has a query that shows how close you are.

### 4.3 Constraints

| Rule | Constraint | Error in Rails |
|---|---|---|
| Must have a value | `null: false` | `ActiveRecord::NotNullViolation` |
| Must be unique | Unique index | `ActiveRecord::RecordNotUnique` |
| Must point to a real row | Foreign key | `ActiveRecord::InvalidForeignKey` |
| Must meet a condition | `check_constraint` | `ActiveRecord::CheckViolation` |
| Must not overlap | `exclusion_constraint` | `ActiveRecord::ExclusionViolation` |

- **Unique per group, or only for some rows:**

```ruby
add_index :memberships, %i[team_id user_id], unique: true
add_index :subscriptions, :account_id, unique: true, where: "cancelled_at IS NULL"   # one active each
add_index :customers, "lower(email)", unique: true
```

- **`NULL` is not equal to `NULL`,** so a unique index accepts many of them. From PostgreSQL 15, `nulls_not_distinct: true` changes that.
- **Choose what happens when a parent is deleted.** The default refuses. `on_delete: :cascade` deletes children without running callbacks. `on_delete: :nullify` keeps them.
- **`dependent: :destroy` loads every child.** For many simple children, use `:delete_all` or `on_delete: :cascade`.
- **Turn known errors into messages.** Rescue `RecordNotUnique` where you save, and add an error to the record. Do not rescue `StatementInvalid` in general.

### 4.4 Null

`NULL` means "unknown", so comparing with it gives neither true nor false.

- Make columns `null: false` unless "unknown" is a real case.
- Do not allow both `NULL` and `""` for "empty". Choose one.
- A default of `0` or `""` can hide missing data. A price of `0` is not the same as "no price yet".

### 4.5 One fact, one place

Store each fact once, and copy it only for a reason you can name:

- **It is history.** An order line keeps the price at the time of sale. That is a different fact from today's price.
- **It was measured to be too slow.** Then decide who keeps the copy correct.

| Copy | Kept correct by |
|---|---|
| `counter_cache: true` on `belongs_to` | Rails, but not for `insert_all`, `delete_all` or raw SQL |
| Generated column (`t.virtual ..., stored: true`) | PostgreSQL, always. Only from columns of the same row |
| Summary table | Your job. Rebuild it from the source, do not add to it |
| Materialized view | A scheduled refresh (7.5) |

**Counter caches make one row busy.** If a thousand people like the same post at once, all of them wait to update that post.

### 4.6 Polymorphic associations

`commentable_type` and `commentable_id` can point to any table, so **the database cannot check them.** Rows can point to nothing. Consider first:

- a separate table for each type, if there are two or three
- one nullable foreign key for each type, with a `CHECK` such as `num_nonnulls(post_id, photo_id) = 1`
- `delegated_type`, when the types share fields (Patterns 8.3)

If you use one, index the type and id together, which `t.references ..., polymorphic: true` does.

---

## 5. Reading with Active Record

### 5.1 When does a query run?

A relation runs only when you need its rows. Building it costs nothing.

| You want | Use | Not |
|---|---|---|
| One record, or an error | `find(id)`, `find_by!(...)` | `where(...).first!`, which also sorts |
| One record or `nil` | `find_by(...)` | `where(...).first` |
| To know if there is one | `exists?` | `present?` or `count > 0` |
| A few columns as arrays | `pluck(:id, :name)` | `map` |
| One value | `pick(:name)` | `pluck(:name).first` |
| A total | `sum(:total_cents)` in SQL | `map(&:total_cents).sum` |
| Counts by group | `group(:status).count` | One count for each status |
| Many rows, one by one | `find_each` | `all.each` |
| The size of a list you will show | `size` | `count`, which always runs a query |

- **`find_by` without an order returns any match.** If several rows can match, add an order.
- **Two totals for no rows:** `sum` gives `0`, while `average`, `minimum` and `maximum` give `nil`.
- **`select(:id, :name)`** returns records that raise `MissingAttributeError` for other columns. Good for lists with a large text column.

### 5.2 Loading associations

```ruby
# Avoid: one query for the orders, then one for each customer
Order.limit(50).each { |order| puts order.customer.name }

# Prefer: two queries, whatever the number of orders
Order.preload(:customer).limit(50).each { |order| puts order.customer.name }
```

| Method | What it does | Use it when |
|---|---|---|
| `preload` | One extra query for each association | You only show the associated records |
| `eager_load` | One `LEFT JOIN` | You also filter or sort by them |
| `includes` | Chooses between those two | Either is fine |
| `joins` | Joins, loads nothing | You only filter |

**Three traps:**

- **Filtering an included association loads only part of it.** After `Customer.includes(:orders).where(orders: { status: "open" })`, `customer.orders` holds only the open orders, and nothing says so. Filter with `where(id: Order.open.select(:customer_id))` and `preload` separately.
- **`joins` repeats the parent** for each child. A customer with three orders appears three times. So does `where.associated`.
- **`includes` and `pluck` together** add a join you do not need.

```ruby
# Avoid: joins, then removes the copies it made
Customer.joins(:orders).where(orders: { status: "open" }).distinct

# Prefer: asks the real question
Customer.where(id: Order.open.select(:customer_id))
```

**Catch it automatically.** `config.active_record.strict_loading_by_default = true` raises when an association loads by surprise. For an existing app, start with `action_on_strict_loading_violation = :log`. Section 21.2 has a spec that counts queries.

### 5.3 The newest few for each parent

This is a common trap, because the obvious code is wrong:

```ruby
# Avoid: preload(:top_orders) returns 3 orders in total, not 3 for each customer
has_many :top_orders, -> { order(placed_at: :desc).limit(3) }, class_name: "Order"
```

`LATERAL` runs a small query for each row on the left:

```ruby
class LatestOrders
  # The newest few orders for each customer, in one query.
  def self.call(customer_ids, per_customer: 3)
    newest = Order.where("orders.customer_id = customers.id").order(placed_at: :desc, id: :desc).limit(per_customer)

    Order.from(Customer.where(id: customer_ids), :customers)
         .joins("CROSS JOIN LATERAL (#{newest.to_sql}) orders")
         .select("orders.*").order("customers.id, orders.placed_at DESC, orders.id DESC")
  end
end
```

With an index on `(customer_id, placed_at)`, 100 customers took 5 ms, against 105 ms with one query each.

For exactly one per parent, `DISTINCT ON` is shorter:

```ruby
Order.select("DISTINCT ON (customer_id) orders.*").order(:customer_id, placed_at: :desc)
```

### 5.4 Reports without models

```ruby
Order.group(:status).select(
  :status,
  "count(*) AS orders_count",
  "count(*) FILTER (WHERE total_cents > 50000) AS large_count",
  "percentile_cont(0.5) WITHIN GROUP (ORDER BY total_cents) AS median_cents"
)
```

`sum` over a `bigint` column inside a `select` comes back as a `BigDecimal`. For free-form SQL, use `select_all`, which returns plain hashes:

```ruby
sql = ApplicationRecord.sanitize_sql(["SELECT count(*) AS total FROM orders WHERE customer_id = :id", { id: 1 }])
ApplicationRecord.with_connection { |connection| connection.select_all(sql).to_a }
```

### 5.5 Null traps in `where`

| Code | Surprise | Fix |
|---|---|---|
| `where.not(country: "IN")` | Leaves out rows where `country` is `NULL` | `where("country IS DISTINCT FROM ?", "IN")` |
| `WHERE id NOT IN (subquery)` | Returns nothing if the subquery contains one `NULL` | `where.missing(:orders)` or `NOT EXISTS` |
| `where.not(a: 1, b: 2)` | Means "not both", so rows with only one match stay | `where.not(a: 1).where.not(b: 2)` |
| `where(status: "opne")` | Returns nothing. A wrong enum name is not an error | Use the scope: `Order.open` |

### 5.6 Dates and times in `where`

```ruby
# Avoid: hides the column inside a function, so its index cannot help. Read the whole table: 72 ms
Order.where("date(placed_at) = ?", day)

# Prefer: the same rows in 3 ms
Order.where(placed_at: day.in_time_zone.all_day)
```

`all_day` ends at the last moment of the day. For ranges you write yourself, leave the end out with three dots: `start...finish`.

### 5.7 Safe SQL

```ruby
# Avoid: anyone can add their own SQL
Order.where("status = '#{params[:status]}'")
Order.order(params[:sort])

# Prefer
SORTS = { "newest" => { placed_at: :desc }, "largest" => { total_cents: :desc } }.freeze
Order.where(status: params[:status]).order(SORTS.fetch(params[:sort], SORTS["newest"]))
```

- **`Arel.sql(...)` is a promise that you wrote the string yourself.** Never wrap input in it.
- **In `LIKE`, escape `%` and `_`** with `sanitize_sql_like`.

---

## 6. Writing with Active Record

### 6.1 What each method skips

| Method | Validations | Callbacks | `updated_at` | Use for |
|---|---|---|---|---|
| `save`, `update`, `create` | Yes | Yes | Yes | Normal work |
| `update_columns` | No | No | No | Repairs |
| `update_all`, `delete_all` | No | No | No | Many rows, or an atomic change |
| `increment!` | No | No | No, unless you ask | Counters |
| `insert_all`, `upsert_all` | No | No | Yes, by default | Bulk loads |

- **`update_all` does raise `lock_version`,** so other people's old copies are still caught. `update_columns` does not.
- **To touch the time too:** `update_all(status: "paid", updated_at: Time.current)`.
- **Constraints always apply.** That is why they matter more than validations here.

### 6.2 Atomic changes

```ruby
# Avoid: two requests both read 100, both add 10, and the result is 110
account.update!(balance_cents: account.balance_cents + 10)

# Prefer: the database does the sum, and the condition is part of the same step
changed = Account.where(id: account.id).where(balance_cents: 500..)
                 .update_all("balance_cents = balance_cents - 500")
raise NotEnoughMoney if changed.zero?
```

`increment!(:balance_cents, 500)` is also done by the database, but has no condition and skips validations.

**Rails writes only the columns you changed.** Two people can change different columns of one record, and the result may be a mix nobody checked. If the columns belong together, use `lock_version` (11.2).

### 6.3 Find or create

```ruby
Customer.find_or_create_by!(email: "ada@example.com") { |customer| customer.name = "Ada" }
```

**It needs a unique index.** With one, Rails 7.1 and later handle the race: if another request creates the row first, Rails catches the error and finds it. Without the index you get duplicates.

- **`create_or_find_by`** tries the insert first. Use it when the row is usually new. Each failed try uses up an id, which is harmless but surprising.
- **The lookup must match the index.** With an index on `lower(email)`, searching for `email: "ADA@..."` finds nothing, and then the insert fails. Use `normalizes :email` so that only one form is ever stored.

### 6.4 Many rows at once

```ruby
rows.each_slice(1_000) { |slice| Order.insert_all!(slice) }
```

Inserting 5,000 orders took 0.5 seconds this way, against 12.5 seconds with `create!`.

| Method | If the row already exists |
|---|---|
| `insert_all!` | Raises |
| `insert_all` | Skips it silently. `returning: %i[id]` tells you which rows went in |
| `upsert_all(rows, unique_by: ..., update_only: ...)` | Updates it |

```ruby
# Add to the existing value instead of replacing it
Account.upsert({ id: 1, name: "Ada", balance_cents: 500 },
               on_duplicate: Arel.sql("balance_cents = accounts.balance_cents + excluded.balance_cents"))
```

- **The same row twice in one `upsert_all` raises an error.** Remove repeats first.
- **`upsert_all` rewrites rows that did not change,** which creates work for vacuum (16.1).
- **Always name `unique_by`** when a table has several unique indexes.

### 6.5 Callbacks and the database

- **`after_save` runs before the commit.** The row can still be rolled back. For anything outside the database, use `after_commit`.
- **An error in `after_commit` does not undo the save.** The remaining callbacks do not run.
- **From code outside a model:**

```ruby
ActiveRecord.after_all_transactions_commit { SearchIndexJob.perform_later(order) }
```

It waits for the outermost transaction. With no transaction open, it runs at once. Handbook 13.3 explains when to use callbacks at all.

---

## 7. SQL worth knowing

### 7.1 Window functions

A window function adds a value to each row without grouping rows together.

```ruby
Order.where(customer_id: 1)
     .select(:id, :placed_at, "sum(total_cents) OVER (ORDER BY placed_at, id) AS running_cents")
     .order(:placed_at, :id)
```

| Function | Gives |
|---|---|
| `row_number()` | 1, 2, 3 |
| `rank()` | 1, 2, 2, 4 |
| `lag(x)`, `lead(x)` | The value from the row before or after |
| `sum(x) OVER (ORDER BY ...)` | A running total |
| `count(*) OVER ()` | The total number of rows, on every row |

### 7.2 `WITH`

`with` names a step, so a long query reads from top to bottom:

```ruby
Order.with(large: Order.where(total_cents: 99_000..))
     .from("large AS orders").group(:customer_id).count
```

For trees, `with_recursive` loads all levels in one query. Patterns 6.3 has a complete `Category` model.

### 7.3 `EXISTS`

"Customers who have an open order" is a yes-or-no question for each customer. `where(id: Order.open.select(:customer_id))` asks it without creating copies. PostgreSQL usually plans `IN (subquery)` and `EXISTS` the same way.

### 7.4 Raw SQL is fine

Use it when Active Record makes the query harder to read. Keep it in one named class, pass values separately, and write a spec against real rows.

### 7.5 Views

A **view** is a saved query. A **materialized view** also saves the result, so it is fast and out of date.

```ruby
execute <<~SQL
  CREATE MATERIALIZED VIEW daily_sales AS
  SELECT placed_at::date AS day, sum(total_cents) AS cents
  FROM orders WHERE status = 'paid' GROUP BY 1;
  CREATE UNIQUE INDEX ON daily_sales (day);
SQL
```

- `REFRESH MATERIALIZED VIEW CONCURRENTLY daily_sales` lets people keep reading. It needs that unique index.
- It recalculates everything. For large data, a summary table that updates recent days is cheaper.
- **`schema.rb` does not store views.** Use the `scenic` gem, or `structure.sql` (12.5).

---

## 8. Reading a query plan

### 8.1 How to get one

```ruby
puts Order.where(status: "open").order(placed_at: :desc).limit(20).explain(:analyze, :buffers).inspect
```

**`analyze` really runs the query.** For an `UPDATE` or `DELETE`, do it inside a transaction and roll back. Without `analyze` you see only a guess.

### 8.2 What it says

Here is that query on a million orders with no useful index, shortened:

```text
Limit  (cost=24103.70..24103.75 rows=20) (actual time=81.250..81.257 rows=20 loops=1)
  Buffers: shared hit=11178 read=188
  ->  Sort  (cost=24103.70..24126.04 rows=8933) (actual time=81.247..81.252 rows=20 loops=1)
        Sort Key: placed_at DESC
        ->  Seq Scan on orders  (cost=0.00..23866.00 rows=8933) (actual time=0.107..79.836 rows=10035 loops=1)
              Filter: (status = 'open'::text)
              Rows Removed by Filter: 989965
Execution Time: 81.292 ms
```

**Read from the most indented line outwards.** PostgreSQL read the whole table, threw away 989,965 rows, sorted 10,035 and returned 20.

After adding an index on `placed_at` for open orders only (9.3):

```text
Limit  (cost=0.29..58.25 rows=20) (actual time=0.018..0.052 rows=20 loops=1)
  Buffers: shared hit=22
  ->  Index Scan Backward using index_open_orders_on_placed_at on orders  (actual time=0.017..0.047 rows=20 loops=1)
Execution Time: 0.073 ms
```

From 81 ms to 0.07 ms, and from 11,366 pages to 22.

### 8.3 What to look for

| In the plan | Means | Do |
|---|---|---|
| Large "Rows Removed by Filter" | It read far more than it needed | Index the filter |
| `rows=` guess far from the actual rows | Statistics are old, or columns depend on each other | `ANALYZE`, or extended statistics (16.2) |
| Large `loops=` | An inner step repeats. **Multiply its time by the loops** | Index the join column |
| `Sort Method: external merge  Disk` | The sort did not fit in memory | An index in that order, or more `work_mem` |
| Large "Heap Fetches" on an Index Only Scan | The table needs vacuum | 16.1 |
| `Buffers: read=` is high | Data came from disk or the system cache | Read fewer pages |

| Scan | Meaning |
|---|---|
| Seq Scan | Reads the whole table. **Right for small tables, and when you need most rows** |
| Index Scan | Finds rows in the index, then reads them from the table |
| Bitmap Heap Scan | Collects matches first, then reads the table in order. Good for a few thousand rows |
| Index Only Scan | The index alone has the answer |

**Compare buffers, not only time.** Time changes with cache and load. Pages read is steady.

---

## 9. Indexes

### 9.1 What to index

- **Foreign keys.** Rails adds one with `t.references`; PostgreSQL does not. Without it, every parent you delete scans the child table. Deleting one customer took 46 ms without the index and 1 ms with it.
- **Columns you filter, join or sort by, in queries that run often.**
- **Uniqueness rules.**

**Do not index everything.** Each index slows every insert and many updates, takes memory, and gives vacuum more to do.

### 9.2 Order of columns

**Columns compared with `=` first, then one column for a range or the sort.**

```ruby
# For: where(customer_id: 42).order(placed_at: :desc)
add_index :orders, %i[customer_id placed_at]
```

| Index | Query for one customer in the last year | Pages read |
|---|---|---|
| `(customer_id, placed_at)` | Goes straight to 9 rows | 12 |
| `(placed_at, customer_id)` | Walks a year of entries for everyone | 1,930 |

- **An index on `(a, b)` also serves `a` alone.** A separate index on `a` is usually waste.
- **It does not serve `b` alone well.** PostgreSQL 18 can sometimes skip through it, when `a` has few different values. Do not design for that.
- **Direction matters only when columns differ,** as in `order(priority: :desc, created_at: :asc)`. An index can be read backwards as a whole.

### 9.3 Kinds of index

**Partial: only some rows.** Best when queries always want a small part.

```ruby
add_index :orders, :placed_at, where: "status = 'open'", name: "index_open_orders_on_placed_at"
```

It took 240 kB, against 21 MB for the primary key. The query must include the same condition.

**Expression: the result of a function.** The query must use the same expression.

```ruby
add_index :customers, "lower(email)", unique: true
Customer.where("lower(email) = ?", email.downcase)
```

**Covering: extra columns to read but not to search.** PostgreSQL can then answer from the index alone.

```ruby
add_index :orders, :customer_id, include: %i[total_cents]
```

| Type | For |
|---|---|
| B-tree (default) | `=`, `<`, `>`, `BETWEEN`, sorting, `LIKE 'abc%'` with `text_pattern_ops` |
| GIN | `jsonb`, arrays, full-text search, part of a word with trigrams |
| GiST | Ranges, overlaps, geometry |
| BRIN | Huge tables stored in time order. Tiny, but approximate |
| Hash | Only `=`. B-tree is nearly always as good |

### 9.4 Why is my index ignored?

| Reason | Example | Fix |
|---|---|---|
| The column is inside a function | `date(placed_at) = ...` | Rewrite as a range, or index the expression |
| Too many rows match | `status = 'paid'` matches 94% | Nothing. Reading the table is faster |
| The table is small | 200 rows | Nothing |
| `LIKE` starts with `%` | `'%desk%'` | Trigram index (14.4) |
| Only the second column is used | Index on `(a, b)`, query on `b` | Another index |
| The types differ | Text compared with a number | Fix the type |
| Statistics are old | After a big import | `ANALYZE orders` |
| The index is invalid | A concurrent build failed | Drop it and build again (12.3) |

### 9.5 Remove what you do not use

Section 19.3 lists unused indexes. Before you drop one, check **every** server: a replica may use it, and a report may run only once a month.

---

## 10. Transactions

### 10.1 What you get

Either everything inside happens, or nothing does.

```ruby
ApplicationRecord.transaction do
  order.update!(status: "paid")
  invoice.save!
end
```

- **Use methods with `!`.** `save` returns `false`, and the transaction commits without it.
- **`return`, `break` and `next` commit.** Only an error rolls back.
- **Objects in memory are not fully restored after a rollback.** Reload them.

### 10.2 Nested transactions

```ruby
# Avoid: the inner rollback does nothing. Both accounts are saved
Account.transaction do
  Account.create!(name: "outer")
  Account.transaction do
    Account.create!(name: "inner")
    raise ActiveRecord::Rollback
  end
end
```

The inner block joins the outer transaction and swallows the signal. With `transaction(requires_new: true)`, the inner part becomes a savepoint and is really undone. Any other error rolls back everything, as you would expect.

### 10.3 After an error, the transaction is dead

In PostgreSQL, one failed statement spoils the whole transaction. Everything after it fails with "current transaction is aborted".

```ruby
# Avoid: the rescue works, but the next query fails
Order.transaction do
  begin
    Customer.create!(email: "taken@example.com", name: "Ada")
  rescue ActiveRecord::RecordNotUnique
    Customer.find_by(email: "taken@example.com")   # raises
  end
end
```

**Rescue outside the transaction,** or put the risky statement in its own `requires_new: true` block. Do not do that thousands of times in one transaction, because many savepoints are slow.

### 10.4 Isolation levels

| Level | What you see | What can still go wrong |
|---|---|---|
| Read committed (default) | Each statement sees the newest committed data | Two statements may see different data |
| Repeatable read | The whole transaction sees one moment | Two transactions can each act on what the other is changing |
| Serializable | As if transactions ran one after another | Nothing, but you must retry |

**An example.** Two accounts hold 100 each, and the rule is that together they must hold at least 100. Two transactions each check the total, see 200, and empty a different account. Under repeatable read both succeed and the total is 0. Under serializable, one gets an error and must try again.

- **For most work, keep the default** and use locks or atomic updates.
- **Use repeatable read** for a report made of several queries.
- **Use serializable** when a rule covers rows you cannot easily lock. Everything that touches the rule must use it.

### 10.5 Retrying

`ActiveRecord::Deadlocked` and `SerializationFailure` mean "try the whole thing again":

```ruby
module TransactionRetry
  ERRORS = [ActiveRecord::Deadlocked, ActiveRecord::SerializationFailure].freeze

  # Runs the whole block again, so the block must only touch the database.
  def self.call(attempts: 3, isolation: nil)
    raise ArgumentError, "must be the outermost transaction" if ActiveRecord::Base.lease_connection.transaction_open?

    tries = 0
    begin
      tries += 1
      ActiveRecord::Base.transaction(isolation:) { yield }
    rescue *ERRORS
      raise if tries >= attempts

      sleep(rand * 0.05 * (2**tries))
      retry
    end
  end
end
```

**Retry the whole transaction,** not the last statement. Never put mail or HTTP calls inside, or they happen twice.

### 10.6 Keep them short

An open transaction holds its locks, holds a connection, and stops vacuum from cleaning up rows in every table. Do the slow work first, then open the transaction, write, and close it.

---

## 11. Locks

### 11.1 Lock the row

Use a lock when you must read, decide in Ruby, then write.

```ruby
class MoneyTransfer
  class NotEnough < StandardError; end

  # Locks both rows in id order, so two opposite transfers cannot deadlock.
  def self.call(from:, to:, cents:)
    raise ArgumentError, "amount must be positive" unless cents.positive?
    raise ArgumentError, "accounts must differ" if from == to

    Account.transaction do
      rows = Account.where(id: [from.id, to.id]).order(:id).lock.index_by(&:id)
      payer = rows.fetch(from.id)
      raise NotEnough if payer.balance_cents < cents

      payer.update!(balance_cents: payer.balance_cents - cents)
      payee = rows.fetch(to.id)
      payee.update!(balance_cents: payee.balance_cents + cents)
    end
  end
end
```

- **Decide with the values you read after the lock,** never with the object you had before.
- **`record.with_lock { ... }`** does the same for one record: it opens a transaction, locks and reloads.
- **Reading is never blocked.** Row locks stop other writers and other lockers.
- **`lock_version` still counts.** If you also use optimistic locking, reload before you write.

| Option | When the row is already locked |
|---|---|
| `lock` | Waits |
| `lock("FOR UPDATE NOWAIT")` | Raises `ActiveRecord::LockWaitTimeout` at once |
| `lock("FOR UPDATE SKIP LOCKED")` | Leaves that row out |
| `lock("FOR NO KEY UPDATE")` | Waits, but new child rows can still be added |

### 11.2 Optimistic locking

For people editing a form, where a lock would last minutes. Add an integer `lock_version` column with default `0`, and send it with the form.

```ruby
def update
  @order.update!(order_params)          # order_params includes :lock_version
rescue ActiveRecord::StaleObjectError
  @order.reload
  render :edit, status: :conflict       # show the new values and ask again
end
```

**If the form does not send `lock_version`,** you only catch changes made during the request, not while the person was typing.

### 11.3 Deadlocks

Two transactions each hold a row the other needs. After about a second, PostgreSQL stops one of them.

- **Always lock in the same order.** `MoneyTransfer` sorts by id for this reason.
- **Watch bulk updates.** Two `update_all` calls over the same rows can lock them in different orders. Lock with `order(:id).lock` first.
- **Watch parents.** `touch: true` and counter caches update the parent row, which you may not expect.
- **Retry,** because you cannot prevent every one (10.5).

### 11.4 A work queue in a table

```ruby
class ClaimMessages
  # Each worker takes different rows. A locked row is skipped, not waited for.
  def self.call(limit: 10)
    OutgoingMessage.transaction do
      ids = OutgoingMessage.where(state: "waiting").order(:id).limit(limit).lock("FOR UPDATE SKIP LOCKED").ids
      OutgoingMessage.where(id: ids).update_all(state: "sending", claimed_at: Time.current)
      OutgoingMessage.where(id: ids).order(:id).to_a
    end
  end
end
```

Ten workers at once took 100 messages with no repeats. **This is how Solid Queue works,** so use Active Job unless you need to see and control the rows. If a worker dies, its rows stay in `sending`. Something must notice old `claimed_at` values and put them back.

### 11.5 Advisory locks

A lock on a name instead of a row. Use it when there is no row to lock, such as "only one import for this shop".

```ruby
module AdvisoryLock
  # Returns false if someone else holds the lock. PostgreSQL frees it when the transaction ends.
  def self.try(name)
    ActiveRecord::Base.transaction(requires_new: true) do
      key = ActiveRecord::Base.sanitize_sql(["SELECT pg_try_advisory_xact_lock(hashtextextended(?, 0))", name])
      next false unless ActiveRecord::Base.lease_connection.select_value(key)

      yield
      true
    end
  end
end
```

**Use the `xact` form,** as here. The other form stays until the connection closes, and breaks with PgBouncer.

### 11.6 Which protection?

| Situation | Use |
|---|---|
| Must be unique | Unique index |
| Change a number, maybe with a limit | Atomic update (6.2) |
| Read, decide, write | Row lock |
| A person edits a form | Optimistic lock |
| Periods must not overlap | Exclusion constraint |
| Hand out work | `SKIP LOCKED` |
| Only one run at a time | Advisory lock, or `limits_concurrency` in Solid Queue |
| A rule across many rows | Serializable |

---

## 12. Changing a live database

Handbook 16 has the basics, including how to add a required column and how to remove one. This section explains why, and covers the rest.

### 12.1 Why a fast migration can stop the site

Most `ALTER TABLE` commands need the table to themselves for a moment. If someone has a long transaction open, the command waits. **Everyone who comes after it waits too, even for a simple `SELECT`.**

In a test, one transaction had read a table and was idle for a second. An `ALTER TABLE` waited for it, and an ordinary `SELECT` by id then waited 785 ms behind the `ALTER TABLE`.

So give up quickly and try again later:

```ruby
class AddNoteToOrders < ActiveRecord::Migration[8.1]
  def up
    execute "SET LOCAL lock_timeout = '3s'"
    add_column :orders, :note, :text
  end

  def down
    execute "SET LOCAL lock_timeout = '3s'"
    remove_column :orders, :note
  end
end
```

### 12.2 What is safe

Measured on a million rows, on a quiet table:

| Change | Time | Blocks | Do instead |
|---|---|---|---|
| Add a nullable column | 2 ms | Everything, briefly | Fine, with a lock timeout |
| Add a column with a constant default | 5 ms | Everything, briefly | Fine |
| Add a column with a default that differs per row | 2.5 s | **Everything, whole time** | Add it empty, then fill in batches |
| Change `integer` to `bigint` | 2.4 s | **Everything, whole time** | New column, copy, swap (12.4) |
| Create an index | 0.4 s | **Writes, whole time** | `algorithm: :concurrently` |
| Add a foreign key | 0.2 s | **Writes to both tables** | `validate: false`, then validate |
| Add a check constraint | 0.1 s | **Everything, whole time** | `validate: false`, then validate |
| Validate a constraint | 0.1 s | Other schema changes only | Fine |
| Set `NOT NULL` | Reads the whole table | **Everything** | Validated check first (Handbook 16) |
| Drop a column | 1 ms | Everything, briefly | Fine, once no code uses it |
| Rename a column or table | 1 ms | Everything, briefly | **Breaks running code.** See 12.4 |

On a table a hundred times larger, the long ones take minutes.

**A foreign key in two steps,** as separate migrations:

```ruby
class AddApproverToOrders < ActiveRecord::Migration[8.1]
  def change
    add_column :orders, :approver_id, :bigint
    add_foreign_key :orders, :customers, column: :approver_id, validate: false
  end
end

class ValidateOrdersApprover < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :orders, column: :approver_id
  end
end
```

### 12.3 Indexes

```ruby
class IndexOrdersOnApprover < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :orders, :approver_id, algorithm: :concurrently, if_not_exists: true
  end
end
```

- **`disable_ddl_transaction!` is required.** A concurrent build cannot run inside a transaction.
- **If it fails, an invalid index is left behind.** It costs writes and helps nobody. Drop it, then build again. `if_not_exists` will **not** notice that it is invalid.
- **It waits for old transactions to end,** so a short `lock_timeout` can make it fail. Turn the timeout off for this migration.

### 12.4 Renaming, or changing a type

There is no safe one-step way, because old and new code run together during a deploy.

1. Add the new column.
2. Write to both columns.
3. Copy the old values in batches (13.3).
4. Read from the new column.
5. Stop writing to the old one, and add it to `ignored_columns`.
6. Drop it in a later deploy.

**Often you do not need to.** `alias_attribute :title, :name` gives a better name in Ruby and leaves the table alone. Changing `varchar(50)` to `varchar(100)` or `text` is instant.

### 12.5 `schema.rb` or `structure.sql`

`schema.rb` handles tables, indexes, foreign keys, checks, exclusion constraints, enums, generated columns and extensions. It does **not** store views, triggers or functions, and says nothing about them.

**Partitions are worse.** Rails 8.1 writes each one as a separate table with `INHERITS`, and loading that file fails with "cannot inherit from partitioned table".

If you use any of these, switch:

```ruby
# config/application.rb
config.active_record.schema_format = :sql
```

`structure.sql` is exact but longer, and gives more merge conflicts. Everyone needs a `pg_dump` at least as new as the server.

### 12.6 Before you run it

- [ ] The old code works with the new schema, and the new code works with the old one.
- [ ] The migration sets a lock timeout.
- [ ] Data changes are in a job, not in the migration.
- [ ] You ran it on a copy with realistic size.
- [ ] You know how to undo it.
- [ ] `strong_migrations` is in the Gemfile, so most mistakes are caught for you.

---

## 13. Large tables

### 13.1 Paging

`offset` reads and throws away every row before the page:

| Rows skipped | `offset` | From a cursor |
|---|---|---|
| 0 | 1 ms | 1 ms |
| 100,000 | 81 ms | 2 ms |
| 900,000 | 684 ms | 2 ms |

A cursor remembers the last row and asks for what comes after it:

```ruby
class OrderPage
  Result = Data.define(:orders, :next_cursor)

  def initialize(relation, per: 50)
    @relation = relation
    @per = per
  end

  # The cursor is the last row's time and id. The id breaks ties.
  def call(after: nil)
    scope = @relation.order(placed_at: :desc, id: :desc).limit(@per + 1)
    scope = scope.where("(orders.placed_at, orders.id) < (?, ?)", *decode(after)) if after
    rows = scope.to_a
    orders = rows.first(@per)

    Result.new(orders:, next_cursor: (encode(orders.last) if rows.size > @per))
  end

  private

  def encode(order) = "#{order.placed_at.iso8601(6)}_#{order.id}"

  def decode(cursor)
    time, id = cursor.split("_", 2)
    [Time.iso8601(time), Integer(id, 10)]
  end
end
```

- **It needs an index in the same order:** `add_index :orders, %i[placed_at id]`.
- **Always include a unique column,** or rows with equal times are skipped or repeated.
- **You lose page numbers and "jump to page 50".** Most people never use them.
- **Check a cursor that comes from outside.** A broken one raises `ArgumentError` here, so answer with 400.
- `offset` is fine for admin pages and short lists.

### 13.2 Counting

`count` has to visit every matching row: 43 ms for a million here, and much more when the data is not in memory.

| Need | Use |
|---|---|
| Is there any? | `exists?` |
| "More than 100" | `relation.limit(101).count` |
| Is there a next page? | Ask for one row extra, as `OrderPage` does |
| Roughly how many in the table | `SELECT reltuples::bigint FROM pg_class WHERE oid = 'orders'::regclass` |
| An exact count, shown often | Counter cache or summary table |

### 13.3 Changing or deleting many rows

```ruby
class Backfill
  # Small batches keep locks short. The condition makes it safe to stop and run again.
  def self.call(relation, batch: 1_000, pause: 0.05)
    relation.in_batches(of: batch) do |rows|
      yield rows
      sleep(pause)
    end
  end
end
```

```ruby
Backfill.call(Order.where(region: nil)) { |rows| rows.update_all(region: "IN") }
```

- **Run it as a job, not in a migration.** Handbook 33 shows a job that can continue after a restart.
- **The condition must stop matching rows that are done.** Then it can stop and start again.
- **Watch replica delay,** and slow down if it grows.
- **After a large change,** run `ANALYZE` on the table.

To remove most of a table, it can be faster to copy the rows you keep into a new table. To remove old data regularly, use partitions.

### 13.4 Partitions

A partitioned table is split into parts, usually by month. **The main benefit is deleting old data:** dropping a month is instant and leaves nothing for vacuum.

**Use it when** the table is very large, you delete by date, and nearly every query includes the date. **Skip it when** you hope it will make ordinary queries faster. A good index does that.

```ruby
class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events, primary_key: %i[id occurred_at], options: "PARTITION BY RANGE (occurred_at)" do |t|
      t.bigserial :id, null: false
      t.datetime :occurred_at, null: false
      t.text :kind, null: false
    end
  end
end
```

```ruby
module MonthlyPartitions
  # Run this daily, so next month's table always exists before the first row arrives.
  def self.ensure!(table, months: 0..2, today: Date.current)
    connection = ActiveRecord::Base.lease_connection

    months.map do |offset|
      from = today.beginning_of_month + offset.months
      name = "#{table}_#{from.strftime('%Y_%m')}"
      connection.execute(<<~SQL)
        CREATE TABLE IF NOT EXISTS #{connection.quote_table_name(name)}
        PARTITION OF #{connection.quote_table_name(table)}
        FOR VALUES FROM (#{connection.quote(from)}) TO (#{connection.quote(from + 1.month)})
      SQL
      name
    end
  end
end
```

- **The primary key must include the date.** So must every unique index, which means you cannot enforce "unique in the whole table" on another column.
- **A query without the date searches every partition.** Looking up an event by `id` alone does exactly that.
- **A row with no matching partition is refused.** Create partitions ahead of time, and alert if next month's is missing.
- **Use `structure.sql`** (12.5).
- **Turning an existing table into a partitioned one** is a project of its own. Plan it like 12.4.

---

## 14. JSON, arrays, ranges and search

### 14.1 `jsonb`

**Use it for** data whose shape you do not control: webhook payloads, settings that differ per customer, attributes that differ per product. **Use real columns for** anything you filter, sort or join by often, or that must always be there.

```ruby
# Uses the GIN index: 3 ms
Product.where("details @> ?", { color: "red", stock: 7 }.to_json)

# Same rows, but cannot use that index: 13 ms
Product.where("details->>'color' = ? AND details->>'stock' = ?", "red", "7")
```

- **For one field you query often,** index just that: `add_index :products, "(details->>'color')"`.
- **`jsonb_path_ops`** makes a smaller index that supports only `@>`, which is usually what you need.
- **Keys come back as strings.** `store_accessor :details, :color` gives you methods.
- **Changing one key rewrites the whole value.** Large documents that change often are slow.
- **PostgreSQL knows little about what is inside,** so its row guesses can be far off.

### 14.2 Arrays

Good for short lists of simple values, such as tags. If the items have their own data, or you ask "who else has this?", use a table.

```ruby
Product.where("tags @> ARRAY[?]::text[]", %w[home office])   # has all of these
Product.where("tags && ARRAY[?]::text[]", %w[home office])   # has any of these
```

### 14.3 Ranges that must not overlap

Checking in Ruby cannot stop two bookings at the same moment. This can:

```ruby
class CreateRoomHolds < ActiveRecord::Migration[8.1]
  def change
    enable_extension "btree_gist"

    create_table :room_holds do |t|
      t.bigint :room_id, null: false
      t.tstzrange :during, null: false
      t.exclusion_constraint "room_id WITH =, during WITH &&", using: :gist, name: "room_holds_no_overlap"
      t.check_constraint "NOT isempty(during)", name: "room_holds_has_length"
    end
  end
end
```

```ruby
RoomHold.create!(room_id: 1, during: starts_at...ends_at)   # three dots: the end is not included
RoomHold.where("during @> ?::timestamptz", Time.current)    # held now
```

With three dots, 10:00 to 11:00 and 11:00 to 12:00 do not overlap. A clash raises `ActiveRecord::ExclusionViolation`.

### 14.4 Search

```ruby
class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"

    create_table :products do |t|
      t.text :name, null: false
      t.text :description, null: false, default: ""
      t.text :tags, array: true, null: false, default: []
      t.jsonb :details, null: false, default: {}
      t.virtual :search, type: :tsvector, stored: true,
                         as: "to_tsvector('english', name || ' ' || description)"
      t.index :search, using: :gin
      t.index :name, using: :gin, opclass: :gin_trgm_ops, name: "index_products_on_name_trgm"
      t.index :tags, using: :gin
      t.index :details, using: :gin, opclass: :jsonb_path_ops
    end
  end
end
```

```ruby
class Product < ApplicationRecord
  scope :matching, ->(words) { where("search @@ websearch_to_tsquery('english', ?)", words) }
  scope :best_first, lambda { |words|
    order(sanitize_sql_for_order([Arel.sql("ts_rank(search, websearch_to_tsquery('english', ?)) DESC, id"), words]))
  }
  scope :name_contains, ->(text) { where("name ILIKE ?", "%#{sanitize_sql_like(text)}%") }
end
```

| Need | Use |
|---|---|
| Words, in any form ("stripes" finds "striped") | Full-text search |
| Part of a name, or `ILIKE '%desk%'` | Trigram index |
| Spelling mistakes | `pg_trgm` and `similarity` |
| Starts with | B-tree with `text_pattern_ops` |
| Typo tolerance, facets and ranking over millions of documents | A search engine, fed by an outbox (Handbook 34) |

- **`websearch_to_tsquery` accepts anything a person types,** including quotes and `OR`. `to_tsquery` raises on bad input.
- **Trigrams need at least three characters** to help.

---

## 15. Connections and timeouts

### 15.1 How many connections?

Each PostgreSQL connection is a process that uses memory. The default limit is 100.

```text
web servers × Puma workers × threads
+ job servers × processes × threads
+ consoles, migrations and cron
= must stay below max_connections, with room for a deploy that runs old and new together
```

- **The pool must cover the threads in one process.** `max_connections` in `database.yml` is the pool size. Rails 8.1 renamed it from `pool`. It is not the same as PostgreSQL's own `max_connections`.
- **Solid Queue needs a few more** than its thread count, for its own polling.
- **"Could not obtain a connection from the pool"** means every connection in this process is busy. Usually something is slow or holds a connection too long. Making the pool bigger only moves the wait.
- **In your own threads,** use `ApplicationRecord.with_connection { ... }`, which gives the connection back.
- **More connections do not mean more speed.** A database with 8 cores works on about that many queries at a time.

### 15.2 Timeouts

```yaml
# config/database.yml
production:
  primary:
    adapter: postgresql
    max_connections: <%= ENV.fetch("RAILS_MAX_THREADS", 3) %>
    connect_timeout: 5
    checkout_timeout: 5
    variables:
      statement_timeout: 15s
      lock_timeout: 5s
      idle_in_transaction_session_timeout: 60s
```

| Setting | Stops | Error |
|---|---|---|
| `statement_timeout` | A query that runs too long | `ActiveRecord::QueryCanceled` |
| `lock_timeout` | Waiting too long for a lock | `ActiveRecord::LockWaitTimeout` |
| `idle_in_transaction_session_timeout` | A forgotten open transaction | The connection is closed |
| `checkout_timeout` | Waiting for a connection from the pool | `ActiveRecord::ConnectionTimeoutError` |

**Long work needs its own limits.** Give migrations and reports a different database user, or set a longer limit for one transaction with `SET LOCAL statement_timeout = '5min'`.

### 15.3 PgBouncer

PgBouncer lets many app connections share a few database connections. In transaction mode, you get a different database connection for each transaction, so anything that belongs to a session breaks:

| Breaks | Do this |
|---|---|
| Prepared statements | PgBouncer 1.21 or later with `max_prepared_statements` set, or `prepared_statements: false` |
| `SET`, including `variables:` above | `ALTER ROLE app SET statement_timeout = '15s'` |
| Session advisory locks, which migrations use | Run migrations on a direct connection |
| `LISTEN` | A direct connection |

You need it when you have many app processes. A single server with a few workers does not.

### 15.4 Running queries in the background

`load_async` starts a query while Ruby carries on, which helps a page with several slow, independent queries. It needs `config.active_record.async_query_executor`, and it uses more connections. Fix the slow queries first.

---

## 16. Vacuum, statistics and settings

### 16.1 Dead rows

PostgreSQL never changes a row in place. An update writes a new copy and leaves the old one until vacuum marks its space as free to use again.

In a test, updating every row of a 9 MB table three times made it 36 MB. Vacuum did not make the file smaller, but later updates reused the space and it stayed at 36 MB.

- **Autovacuum does this for you. Never turn it off.** By default it starts when about 20% of a table is dead, which is late for a big table:

```ruby
execute "ALTER TABLE orders SET (autovacuum_vacuum_scale_factor = 0.02, autovacuum_analyze_scale_factor = 0.01)"
```

- **A long transaction stops vacuum in every table,** and so does an unused replication slot. This is the most common cause of bloat.
- **`VACUUM FULL` locks the table completely.** Use `pg_repack`, or `REPACK (CONCURRENTLY)` in PostgreSQL 19.
- **Updating a column that is in an index costs more,** because each index needs a new entry. Do not index a counter that changes all the time without a reason.

### 16.2 Statistics

The planner chooses a plan from samples of your data.

- Run `ANALYZE` after a large import or backfill.
- If two columns depend on each other, such as city and country, tell it: `CREATE STATISTICS orders_place (dependencies) ON city, country FROM orders`.

### 16.3 Settings worth checking

Managed services set most of these well. Check them if you run your own server.

| Setting | Starting point | Note |
|---|---|---|
| `shared_buffers` | 25% of memory | The default is far too small |
| `effective_cache_size` | 50 to 75% of memory | Only a hint. It uses no memory |
| `work_mem` | 4 to 16 MB | **For each sort, in each query.** 64 MB × 100 connections can use all memory |
| `maintenance_work_mem` | 256 MB to 1 GB | Faster index builds and vacuum |
| `random_page_cost` | 1.1 on SSD | The default of 4 is for spinning disks and discourages indexes |
| `log_min_duration_statement` | `500ms` | Logs slow queries |
| `log_lock_waits` | `on` | Logs long waits for locks |

**Change one at a time, and measure.** A missing index costs more than any setting saves.

---

## 17. More than one database

### 17.1 Replicas

```ruby
class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class
  connects_to database: { writing: :primary, reading: :primary_replica }
end
```

```ruby
ApplicationRecord.connected_to(role: :reading) { SalesReport.new.call }
```

- **A replica is a little behind.** Someone who has just saved may not see the change. `bin/rails g active_record:multi_db` sets up a selector that keeps a person on the main database for 2 seconds after a write.
- **That covers only the person who wrote.** Others may still see old data for a moment.
- **Never decide on money, stock or permissions from a replica.**
- **Start with reports and exports.** They give the most benefit at the least risk.
- **Give the replica user read-only rights.** Rails can refuse writes too, with `while_preventing_writes`.

### 17.2 Separate databases

Rails 8 already does this for Solid Queue, Solid Cache and Solid Cable.

- **No joins and no shared transaction** across databases. `disable_joins: true` on a `has_many :through` uses separate queries instead.
- **Connect once, in an abstract class.** Calling `connects_to` in many models multiplies connections.
- **If the queue has its own database,** a job can be enqueued although your transaction rolls back. Set `enqueue_after_transaction_commit` (Handbook 17.2).

### 17.3 Shards

Splitting one table's rows across databases is the last step, not the first. Try, in this order: better queries and indexes, a bigger server, replicas, archiving old data, partitions. Rails supports shards with `connects_to shards:`, but reports across shards, unique values and moving a customer all become your work.

---

## 18. Protecting data

### 18.1 Users and rights

- **The app should not connect as a superuser or as the owner of the tables.** Use one user for migrations and another for the app.
- **Give people read-only access** through a replica, not the app's password.
- **Require TLS** with `sslmode: verify-full` if the network is not private.
- **Test a restore.** Until then you have files, not backups. Know how much data you can lose and how long a restore takes.

### 18.2 Keeping customers apart

**Always start from the owner:** `current_account.orders.find(id)`. Handbook 31 covers this.

If a leak would be severe, add a second barrier in the database. With row-level security, a forgotten `where` returns nothing instead of everything:

```ruby
execute <<~SQL
  ALTER TABLE notes ENABLE ROW LEVEL SECURITY;
  ALTER TABLE notes FORCE ROW LEVEL SECURITY;
  CREATE POLICY own_notes ON notes
    USING (account_id = NULLIF(current_setting('app.account_id', true), '')::bigint);
SQL
```

```ruby
def as_account(account)
  ApplicationRecord.transaction do
    setting = ApplicationRecord.sanitize_sql(["SELECT set_config('app.account_id', ?, true)", account.id.to_s])
    ApplicationRecord.lease_connection.execute(setting)
    yield
  end
end
```

- **Superusers ignore these rules,** and so does the table's owner without `FORCE`. Test with the app's real user.
- **The `true` limits the setting to this transaction.** Without it, the next request on the same connection keeps the old account.
- **Jobs, consoles and reports need the setting too,** or they see nothing.

### 18.3 Encryption

```ruby
class Customer < ApplicationRecord
  encrypts :phone                         # cannot be searched
  encrypts :email, deterministic: true    # can be found by exact value
end
```

- **Prefer the first form.** The second lets someone with the database see which rows have equal values.
- **You lose `LIKE`, sorting and ranges.** `where("email LIKE ?", ...)` finds nothing.
- **Values get longer.** A 6-letter word became 78 characters.
- **Lose the keys and you lose the data.** Keep them apart from the backups.

### 18.4 Deleting

**Soft delete** (`deleted_at`) looks easy, but every query must remember it, unique indexes must exclude deleted rows, and personal data is still there. Prefer a clear status such as `archived`, or move old rows to another table. If the law says delete, delete.

---

## 19. Finding out what is wrong

### 19.1 One page is slow

1. **Count the queries** in the development log, or with `rack-mini-profiler`. Growing with the rows? See 5.2.
2. **Find the slowest one** and get its plan with production-size data (8.1).
3. **Compare rows read with rows returned.** A big gap means a missing or wrong index.
4. **Fast query, slow page?** Ruby is building too many objects. Load fewer columns or rows.
5. **Fast alone, slow under load?** Look for locks and full pools (19.2).

**Find where a query comes from.** In development, `config.active_record.verbose_query_logs = true` prints the line. In production, `config.active_record.query_log_tags_enabled = true` adds the controller and action to each query as a comment. It also turns prepared statements off, so measure the effect.

### 19.2 Everything is slow or stuck

**What is running?** Look for old transactions, and for `idle in transaction`, which means the app opened a transaction and is doing something else.

```sql
SELECT pid, state, wait_event_type, wait_event,
       now() - xact_start  AS transaction_age,
       now() - query_start AS query_age,
       left(query, 100)    AS query
FROM pg_stat_activity
WHERE datname = current_database() AND state <> 'idle' AND pid <> pg_backend_pid()
ORDER BY xact_start NULLS LAST;
```

**Who blocks whom?**

```sql
SELECT waiting.pid                 AS waiting_pid,
       left(waiting.query, 80)     AS waiting_query,
       blocker.pid                 AS blocking_pid,
       blocker.state               AS blocking_state,
       now() - blocker.xact_start  AS blocking_age,
       left(blocker.query, 80)     AS blocking_query
FROM pg_stat_activity AS waiting
JOIN LATERAL unnest(pg_blocking_pids(waiting.pid)) AS b(pid) ON true
JOIN pg_stat_activity AS blocker ON blocker.pid = b.pid;
```

`pg_cancel_backend(pid)` stops the query. `pg_terminate_backend(pid)` closes the connection. Try the first one first, and note the query before you stop it.

| You see | Likely cause | Now | Later |
|---|---|---|---|
| Many sessions waiting on one | A migration or a long transaction | Cancel the blocker | Lock timeout (12.1) |
| `idle in transaction` for minutes | An HTTP call inside a transaction | Terminate it | Move the call out, set the timeout |
| Many copies of one slow query | Missing index, or a changed plan | Cancel them, `ANALYZE` | Index |
| "too many clients" | Too many processes | Stop some workers | 15.1, PgBouncer |
| Queries fast, pool errors | Connections held by slow Ruby code | Restart | Find the code that holds them |
| Disk almost full | WAL kept for a dead replica, or bloat | Check replication slots | Alert at 70% |

### 19.3 Regular checks

**The queries that cost the most in total.** A 5 ms query that runs a million times matters more than a 2 second report. Needs `pg_stat_statements` in `shared_preload_libraries`.

```sql
SELECT round(total_exec_time)              AS total_ms,
       calls,
       round(mean_exec_time::numeric, 2)   AS mean_ms,
       rows / GREATEST(calls, 1)           AS rows_per_call,
       left(query, 120)                    AS query
FROM pg_stat_statements
WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
ORDER BY total_exec_time DESC
LIMIT 20;
```

**Table health:** dead rows, last vacuum, and how the table is read.

```sql
SELECT relname, n_live_tup, n_dead_tup,
       round(100.0 * n_dead_tup / GREATEST(n_live_tup + n_dead_tup, 1), 1) AS dead_percent,
       last_autovacuum, last_autoanalyze, seq_scan, idx_scan,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 20;
```

**Indexes nobody uses,** since statistics were last reset:

```sql
SELECT s.relname AS table_name, s.indexrelname AS index_name, s.idx_scan,
       pg_size_pretty(pg_relation_size(s.indexrelid)) AS size
FROM pg_stat_user_indexes AS s
JOIN pg_index AS i ON i.indexrelid = s.indexrelid
WHERE s.idx_scan = 0 AND NOT i.indisunique AND NOT i.indisexclusion
ORDER BY pg_relation_size(s.indexrelid) DESC;
```

**Foreign keys without an index:**

```sql
SELECT c.conrelid::regclass AS table_name, c.conname AS foreign_key
FROM pg_constraint AS c
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index AS i
    WHERE i.indrelid = c.conrelid AND i.indisvalid AND i.indpred IS NULL
      AND (i.indkey::int2[])[0:cardinality(c.conkey) - 1] @> c.conkey
  );
```

**Indexes left broken by a failed build:**

```sql
SELECT indexrelid::regclass AS index_name, indrelid::regclass AS table_name
FROM pg_index
WHERE NOT indisvalid;
```

**Primary keys that are running out:**

```sql
SELECT t.relname AS table_name, a.attname AS column_name,
       format_type(a.atttypid, NULL) AS column_type,
       s.last_value,
       round(100.0 * s.last_value / CASE a.atttypid
         WHEN 'int2'::regtype THEN 32767
         WHEN 'int4'::regtype THEN 2147483647
         ELSE 9223372036854775807 END, 2) AS percent_used
FROM pg_sequences AS s
JOIN pg_class AS q ON q.oid = format('%I.%I', s.schemaname, s.sequencename)::regclass
JOIN pg_depend AS d ON d.objid = q.oid AND d.classid = 'pg_class'::regclass AND d.deptype IN ('a', 'i')
JOIN pg_class AS t ON t.oid = d.refobjid
JOIN pg_attribute AS a ON a.attrelid = t.oid AND a.attnum = d.refobjsubid
WHERE s.last_value IS NOT NULL
ORDER BY percent_used DESC;
```

**Transaction age.** Act if it passes 1 billion; PostgreSQL stops accepting writes near 2 billion:

```sql
SELECT datname, age(datfrozenxid) AS transactions_since_freeze
FROM pg_database
ORDER BY 2 DESC;
```

The `pghero` gem shows most of this on a page.

### 19.4 What to alert on

- Connections above 80% of the limit
- A transaction open for more than 5 minutes
- Replica delay
- Disk above 70%
- The number of deadlocks and lock timeouts
- The 95th percentile of query time, not the average
- The age of the last successful backup **and** of the last tested restore

---

## 20. Active Model: models without a table

Active Model gives a plain class the parts of a model you need: attributes with types, validations, errors, and support for `form_with`.

### 20.1 A filter form

```ruby
class OrderFilter
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :status, :string
  attribute :from, :date
  attribute :to, :date

  validates :status, inclusion: { in: Order.statuses.keys }, allow_blank: true
  validates :to, comparison: { greater_than_or_equal_to: :from }, if: -> { from && to }

  def results
    return Order.none if invalid?

    scope = Order.all
    scope = scope.where(status:) if status.present?
    scope = scope.where(placed_at: from.in_time_zone..) if from
    scope = scope.where(placed_at: ...(to + 1).in_time_zone) if to
    scope
  end
end
```

- **Values are converted for you.** The string `"2026-03-01"` becomes a `Date`. A bad date becomes `nil`, so check for that if it matters.
- **`Order.none`** returns an empty relation, so the caller never needs an `if`.
- **The end date is included** by asking for everything before the next day.

Handbook 44 has a form that saves two models.

### 20.2 Your own type

A type converts a value on the way in and out of the database:

```ruby
Money = Data.define(:cents, :currency) do
  def to_s = format("%s %.2f", currency, cents / 100r)
end

class MoneyType < ActiveRecord::Type::Value
  def type = :money_text

  def cast(value)
    return value if value.nil? || value.is_a?(Money)

    cents, currency = value.to_s.split(" ", 2)
    Money.new(cents: Integer(cents, 10), currency:)
  end

  def serialize(value) = value && "#{value.cents} #{value.currency}"
end
```

```ruby
class LineItem < ApplicationRecord
  attribute :price, MoneyType.new        # the column is text, such as "1050 INR"
end

LineItem.where(price: Money.new(cents: 1050, currency: "INR"))
```

**This is for showing the idea.** With text you cannot sum or sort prices in SQL. For real money, use a `bigint` column and a currency column, and build the value from both (Patterns 9.4).

### 20.3 Which piece do you need?

| Need | Use |
|---|---|
| A form or filter | `ActiveModel::Model` and `ActiveModel::Attributes` |
| Typed attributes only | `ActiveModel::Attributes` |
| To know what changed | `ActiveModel::Dirty` |
| JSON output | `ActiveModel::Serializers::JSON` |
| A small unchanging value | `Data.define`. You do not need Active Model |

### 20.4 Active Support pieces used here

| Piece | Use with the database |
|---|---|
| `ActiveSupport::Notifications` | `sql.active_record` fires for every query. Section 21.2 counts them |
| `ActiveSupport::Concern` | One ability shared by several models (Handbook 13.6) |
| `Time.current`, `in_time_zone`, `all_day` | Right times in `where` (5.6) |
| `Rails.cache.fetch` | Saving a slow result (Handbook 32) |

---

## 21. Testing

**Use PostgreSQL in tests.** SQLite accepts things PostgreSQL refuses, and has no `jsonb`, ranges or row locks.

### 21.1 What to test

| Thing | Test |
|---|---|
| Constraint | Save with `validate: false` and expect the database error |
| Query object | Real rows: some that match, some that do not, and one with `NULL` |
| Raw SQL | Every branch. A typo in SQL is found only when it runs |
| Paging | Rows with equal times, the last page, an empty list |
| Lock or unique rule | Threads, as below |
| Number of queries | Same count for 2 rows and 20 |
| Migration on a big table | On a copy of production, with a timer |

### 21.2 Two specs to copy

```ruby
require "rails_helper"

RSpec.describe MoneyTransfer do
  # Real commits are needed here, so this file must not run inside a test transaction.
  after { Account.delete_all }

  def in_threads(count)
    count.times.map do |i|
      Thread.new { ActiveRecord::Base.connection_pool.with_connection { yield i } }
    end.map(&:value)
  end

  it "never spends the same money twice" do
    payer = Account.create!(name: "Ada", balance_cents: 1_000)
    payee = Account.create!(name: "Bo")

    results = in_threads(8) do
      described_class.call(from: payer, to: payee, cents: 300)
      :paid
    rescue MoneyTransfer::NotEnough
      :refused
    end

    expect(results.tally).to eq(paid: 3, refused: 5)
    expect([payer.reload.balance_cents, payee.reload.balance_cents]).to eq([100, 900])
  end
end

RSpec.describe "Query count" do
  def queries_during
    seen = []
    counter = lambda do |event|
      seen << event.payload[:sql] unless event.payload[:cached] || %w[SCHEMA TRANSACTION].include?(event.payload[:name])
    end
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
    seen
  end

  it "does not grow with the number of customers" do
    load = ->(count) { Customer.preload(:orders).order(:id).limit(count).each { |customer| customer.orders.to_a } }

    expect(queries_during { load.call(2) }.size).to eq(queries_during { load.call(20) }.size)
  end
end
```

- **Threads need real commits.** Transactional tests put every thread on one connection, which hides the problem. In a Rails app, set `self.use_transactional_tests = false` for that group and clean up yourself.
- **See it fail first.** Remove the lock and run the spec. If it still passes, it proves nothing.

---

## 22. Reviewing, and working with AI agents

### 22.1 Review checklist

**Schema**

- [ ] Required columns are `null: false`. Unique rules have a unique index.
- [ ] Every foreign key has a constraint and an index.
- [ ] Types follow 4.1. Money is not a float.

**Queries**

- [ ] The number of queries does not grow with the rows.
- [ ] New queries on large tables come with a plan.
- [ ] No input inside an SQL string.
- [ ] Lists have a limit.

**Writes**

- [ ] Read-then-write is protected (11.6).
- [ ] Transactions contain no HTTP calls or mail, and use `!` methods.
- [ ] Bulk changes run in batches and can be repeated.

**Migrations**

- [ ] Safe while the old code runs. Large changes follow 12.2.
- [ ] Indexes on existing tables are concurrent.

### 22.2 Block for AGENTS.md or CLAUDE.md

```markdown
## Database rules

- PostgreSQL and Active Record. Tests run on PostgreSQL, never SQLite.
- Required columns are null: false. Uniqueness, foreign keys and simple limits are
  database constraints as well as validations.
- Index every foreign key. Composite index order: equality columns, then range or sort.
- Before adding an index, show the query and its EXPLAIN (ANALYZE, BUFFERS) plan.
- No queries inside loops, views or serializers. Use preload, or joins to filter only.
- Never interpolate input into SQL. Allow-list sort columns.
- Read-then-write needs an atomic update, a row lock or a unique index. Lock in id order.
- No HTTP calls, mail or sleeps inside a transaction. Use save!, create! and update!.
- Do not rescue database errors inside a transaction. Rescue outside it.
- Migrations: concurrent indexes, validate: false then validate, a lock timeout, and no
  data changes. Never rename or change the type of a column in one step.
- Change many rows in batches from a job that can be run again.
- Page large lists with a cursor, not offset.
- Do not claim a query is faster without before and after numbers.
```

---

## A. PostgreSQL versions

On 30 December 2026, versions 15 to 19 are supported. Each gets five years of fixes.

| Version | Supported until | Useful for Rails developers |
|---|---|---|
| 19 | November 2031 | `REPACK (CONCURRENTLY)` removes bloat without blocking. `ON CONFLICT DO SELECT` returns the existing row. `WAIT FOR LSN` lets a replica catch up before you read |
| 18 | November 2030 | `uuidv7()`. Skip scan. `EXPLAIN ANALYZE` includes buffers. `OLD` and `NEW` in `RETURNING`. Upgrades keep planner statistics |
| 17 | November 2029 | Faster `IN` lists on B-tree indexes. Vacuum uses less memory. `JSON_TABLE` |
| 16 | November 2028 | The version tested here |
| 15 | November 2027 | `NULLS NOT DISTINCT` |

- **Generated columns:** from version 18, PostgreSQL makes them virtual unless told otherwise, and a virtual column cannot be indexed. Write `stored: true`, as section 14.4 does.
- **Install minor updates promptly.** They hold only fixes.
- **For a major upgrade,** rehearse on a copy, and run `ANALYZE` afterwards if you upgrade to a version before 18.
- Rails may not have methods for the newest features yet. Use raw SQL for those.

## B. Where to look in the Rails guides

This document covers judgment and traps. For every option of a method, use the official guides at `guides.rubyonrails.org`:

| Guide | Look there for | Here |
|---|---|---|
| Active Record Basics | Naming rules | 4 |
| Active Record Migrations | Every migration method, reversible migrations | 12 |
| Active Record Validations | All validators and options | 4.3 |
| Active Record Callbacks | The full order of callbacks | 6.5 |
| Active Record Associations | All association options | 5.2 |
| Active Record Query Interface | Every query method | 5, 7 |
| Active Model Basics | All modules | 20 |
| Active Record and PostgreSQL | Column types, deferrable constraints | 4, 14 |
| Multiple Databases | Setup, replicas, shards | 17 |
| Active Record Encryption | Keys, rotation, old plain data | 18.3 |
| Composite Primary Keys | Associations and forms | 4.2 |
| Tuning Performance for Deployment | Puma workers and threads | 15.1 |
| Configuring Rails Applications | Every setting | 15 |

**One detail to add to a guide:** the Query Interface guide warns that `find_or_create_by` can race, and tells you to add a unique index. With that index in place, Rails 8.1 also finds the row the other request created, so you do not have to rescue the error (6.3).

## C. Glossary

| Term | Meaning |
|---|---|
| **Atomic** | Happens completely or not at all, and nobody sees the middle |
| **Bloat** | Space taken by old row versions |
| **Buffer** | One 8 kB page of data that PostgreSQL read |
| **Cardinality** | How many rows, or how many different values |
| **Constraint** | A rule the database enforces |
| **Cursor** | A marker for where the next page starts |
| **Deadlock** | Two transactions waiting for each other |
| **Isolation level** | How much a transaction sees of others |
| **N+1** | One query for a list, then one more for each row |
| **Partition** | One part of a table that is split by a rule |
| **Plan** | The steps PostgreSQL chose for a query |
| **Pool** | The connections one process keeps ready |
| **Replica** | A copy of the database that follows the main one |
| **Savepoint** | A point inside a transaction you can go back to |
| **Selectivity** | How small a part of the table a condition matches |
| **Vacuum** | The clean-up of old row versions |
| **WAL** | The log of every change, used for recovery and replicas |

## D. Upkeep and credits

- Review this at each Rails minor release and each PostgreSQL major release.
- If you add a claim about speed, add the numbers and how you measured them.

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-30 | First edition |

**Credits.** Written from the official Rails 8.1 guides and the PostgreSQL and PgBouncer websites, then checked against running code. The text and code are original to this document.

*Pro Active Record* by Kevin Marshall, Chad Pytel and Jon Yurek (2007) was used for topic coverage. It was written for the Rails of 2007, so none of its code is used. *Ruby on Rails in-depth with ActiveSupport*, slides by Mahmoud Bakr, helped choose section 20.4.
