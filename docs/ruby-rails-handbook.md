# The Ruby and Rails Handbook

How to write Ruby and Rails code that is correct, easy to read and no more complex than it needs to be. It works for any project: full-stack or API-only, new or old, one developer or many.

**Defaults:** Ruby 3.3+, Rails 8.1, PostgreSQL, RSpec. Section 1.2 shows what changes for other setups.

## Contents

**Part I: Ruby**

1. [How to use and adapt this handbook](#1-how-to-use-and-adapt-this-handbook)
2. [The core rules](#2-the-core-rules)
3. [Naming](#3-naming)
4. [Methods](#4-methods)
5. [Conditionals](#5-conditionals)
6. [Classes and objects](#6-classes-and-objects)
7. [Modules, blocks and metaprogramming](#7-modules-blocks-and-metaprogramming)
8. [Errors and failure](#8-errors-and-failure)
9. [Comments and formatting](#9-comments-and-formatting)

**Part II: Rails**

10. [Validation: check once, in the right layer](#10-validation-check-once-in-the-right-layer)
11. [Convention over configuration](#11-convention-over-configuration)
12. [Where code goes](#12-where-code-goes)
13. [Models](#13-models)
14. [Controllers and JSON APIs](#14-controllers-and-json-apis)
15. [Queries](#15-queries)
16. [Migrations](#16-migrations)
17. [Jobs, transactions and idempotency](#17-jobs-transactions-and-idempotency)
18. [External services and configuration](#18-external-services-and-configuration)
19. [Concurrency](#19-concurrency)
20. [Security](#20-security)
21. [Logging and observability](#21-logging-and-observability)
22. [Views and helpers](#22-views-and-helpers)

**Part III: Practice**

23. [Testing](#23-testing)
24. [Refactoring and patterns](#24-refactoring-and-patterns)
25. [Performance](#25-performance)
26. [Worked example: a booking app](#26-worked-example-a-booking-app)
27. [Working with AI coding agents](#27-working-with-ai-coding-agents)
28. [Review checklist](#28-review-checklist)
29. [React and TypeScript clients](#29-react-and-typescript-clients)
30. [Lessons from real applications](#30-lessons-from-real-applications)

**Part IV: Playbooks**

31. [Authorization](#31-authorization)
32. [Caching](#32-caching)
33. [Jobs in production](#33-jobs-in-production)
34. [Events and the outbox](#34-events-and-the-outbox)
35. [Real-time data and long-running processes](#35-real-time-data-and-long-running-processes)
36. [Hotwire and view components](#36-hotwire-and-view-components)
37. [Growing an application](#37-growing-an-application)
38. [Writing a gem](#38-writing-a-gem)
39. [Types](#39-types)
40. [Legacy code](#40-legacy-code)
41. [Testing in depth](#41-testing-in-depth)
42. [CI, deployment and upgrades](#42-ci-deployment-and-upgrades)

**Part V: Everyday features**

43. [Dates and time zones](#43-dates-and-time-zones)
44. [Forms](#44-forms)
45. [Login and accounts](#45-login-and-accounts)
46. [Email](#46-email)
47. [File uploads](#47-file-uploads)
48. [Text and translations](#48-text-and-translations)

**Appendices**

- [A. Decisions on debated points](#a-decisions-on-debated-points)
- [B. Common mistakes](#b-common-mistakes)
- [C. RuboCop baseline](#c-rubocop-baseline)
- [D. Smell index](#d-smell-index)
- [E. Starter kit](#e-starter-kit)
- [F. Glossary](#f-glossary)
- [G. Keeping this handbook useful](#g-keeping-this-handbook-useful)
- [H. Credits](#h-credits)

---

# Part I: Ruby

## 1. How to use and adapt this handbook

### 1.1 Reading it

| You want to | Go to |
|---|---|
| Learn the essentials | Section 2. It is the only part to read in full |
| Write code | The section for the layer you are touching (10 to 22) |
| Solve a specific problem | A playbook (31 to 42) or an everyday feature (43 to 48) |
| Review a pull request | Section 28 |
| Set up a project or an AI agent | Appendix E and section 27.3 |
| Look up a term | Appendix F |

You should be comfortable with basic Ruby and have built a small Rails app.

### 1.2 Fitting it to your project

| If you use | What changes |
|---|---|
| **MySQL** | No exclusion constraints or partial indexes. Schema changes do not roll back, so keep one change per migration. `CHECK` works from 8.0.16. Large tables need online schema change tools |
| **SQLite** | One writer at a time, and no row locks: `with_lock` still gives you a transaction. Partial indexes and `CHECK` work. Changing a column rebuilds the table |
| **Minitest** | The rules in 23 and 41 hold. Appendix E.6 maps the syntax |
| **API only** | Skip 22, 36 and 44. Use token login (45.4) and the error format in 14.5 |
| **Sidekiq or another queue** | Section 17 holds. Replace the Solid Queue settings in 33. Pass ids and simple values if you do not use Active Job |
| **Ruby without Rails, or a gem** | Sections 2 to 9, 23, 24, 38 and 39 |

| If you are on | Not available yet |
|---|---|
| **Rails 8.0** | `ActiveJob::Continuable`, `Rails.event`, `deprecated:` associations, `bin/ci` |
| **Rails 7.2** | Also `params.expect` and the authentication generator. Use `require(...).permit(...)` |
| **Rails 7.1** | Also `rate_limit` and `enqueue_after_transaction_commit` |
| **Rails 7.0** | Also `normalizes`, `generates_token_for`, `Rails.env.local?` and exclusion constraint helpers |

**Match the ceremony to the size.** A solo project needs the Must rules and a few request specs. A team adds the Should rules and the review checklist. An old codebase starts with 1.4.

### 1.3 Changing a rule

Every project differs, so change rules openly instead of ignoring them. Keep a short table in your repository:

| Rule | Our version | Why | Date |
|---|---|---|---|
| R6 | Lines up to 100 characters, not 120 | We review on small screens | 2027-01-10 |

- **Must** rules prevent data loss, security holes or silent failures. Change one only with a written reason.
- **Should** rules are the default. Break one when you can say why.
- **Prefer** rules are taste. Follow the repository.

### 1.4 Adopting it in an existing app

1. Copy the kit in appendix E. Run `rubocop --auto-gen-config`, so old offenses are recorded and only new code is checked.
2. Fix Must problems first: security, missing constraints, swallowed errors.
3. Apply the Should rules to code you are already changing. Do not start a cleanup project.
4. Review the table in 1.3 every few months.

### 1.5 When rules conflict

1. Correct behavior and data integrity.
2. The conventions already in the repository.
3. Rails conventions.
4. This handbook.

## 2. The core rules

Each rule has an ID to use in reviews, a level (1.3), the way it is checked, and the section that shows an example.

### Readable

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| R1 | Should | **Name things by meaning.** If a name needs a comment, change the name | Reviewer | 3 |
| R2 | Should | **One method, one job,** at one level of detail | RuboCop, reviewer | 4.1 |
| R3 | Should | **Put checks first** and keep the main path flat | RuboCop | 4.4 |
| R4 | Should | **Return one kind of thing.** Not a `User` or a `Hash` depending on luck | Reviewer | 4.3 |
| R5 | Should | **Comment on why,** never on what | Reviewer | 9 |
| R6 | Prefer | **Leave formatting to the tool** | RuboCop | 9 |

### Simple

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| S1 | Should | **Write only what is needed today.** No options or layers for imagined futures | Reviewer | 2 |
| S2 | Should | **Use Ruby and Rails before writing your own** | Reviewer | 11 |
| S3 | Should | **Put a rule on the object that owns the data** | Reviewer | 6.7, 12 |
| S4 | Should | **Add a class when it has a name and a reason to change,** not to move lines around | Reviewer | 12.3 |
| S5 | Should | **Make one kind of change at a time** | Reviewer | 24 |

### Correct

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| C1 | Must | **Never hide a failure.** No empty rescue, and no `nil`, `[]` or `0` because a call failed | RuboCop, reviewer | 8, 30.1 |
| C2 | Must | **Raise on states that should be impossible** | Test | 5, 13.4 |
| C3 | Should | **Check each fact once,** in the layer that owns it | Reviewer | 10 |
| C4 | Must | **Never ignore the result of `save`, `update` or `destroy`** | RuboCop | 14.3 |

### Safe data

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| D1 | Must | **Put required, unique and reference rules in the database too** | Database | 10.4 |
| D2 | Must | **Use a constraint or a lock when two requests can race** | Test with threads | 19, 26.1 |
| D3 | Must | **Every migration works with the old and the new code** | Reviewer | 16 |
| D4 | Must | **No HTTP call or email inside a transaction** | Reviewer | 17.2 |
| D5 | Must | **Every job is safe to run twice** | Test | 17, 26.4 |
| D6 | Must | **Do not blindly retry an action that costs money or cannot be undone.** Look it up first | Test | 8.4, 26.4 |

### Secure

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| X1 | Must | **Load records through their owner,** and test with two users | Test | 14.1, 31 |
| X2 | Must | **List the fields you accept and the fields you return** | Test, reviewer | 14.2 |
| X3 | Must | **Never put user input into SQL, HTML, a shell command or a method name** | Brakeman | 15.3, 20 |
| X4 | Must | **A missing security setting stops the app.** It never turns security off | Boot | 30.8 |

### Proven

| ID | Level | Rule | Checked by | See |
|---|---|---|---|---|
| T1 | Must | **Test failures and limits,** not only success | Reviewer | 23.3 |
| T2 | Should | **List the cases before writing the code** | Reviewer | 23.2 |
| T3 | Must | **Never skip a failing test to get a green build** | CI | 23.6 |
| T4 | Must | **Understand why the code works** before you merge it | Reviewer | 27 |

### Simplicity gate

Before adding a class, layer, option or pattern, ask:

1. Which problem does it solve today?
2. Can a plain model, controller or job do it?
3. Can a new reader follow the main path through about three files?
4. Would removing it make the code easier to follow? If so, remove it.

When two versions are correct, choose the one that is easier to read, even if it is longer.

## 3. Naming

| Rule | Avoid | Prefer |
|---|---|---|
| Name the meaning, not the value | `user = "Ada"` | `first_name = "Ada"` |
| Drop filler suffixes | `PlayerManager`, `user_info`, `data` | `PlayerSpawner`, `profile` |
| No conjunctions; they signal two jobs | `score_and_count` | `score`, `count` |
| Do not encode a value that can change | `gst_18_rate` | `gst_rate` |
| Do not encode types | `users_array`, `str_name` | `users`, `name` |
| Methods are verbs | `account.money(100)` | `account.pay_bill(100)` |
| Longer scope, longer name | `r` as an instance variable | `retry_policy` |
| One word per concept | `fetch_x`, `get_y`, `load_z` | `fetch_*` throughout |
| Reveal side effects | `account` that also creates one | `find_or_create_account` |
| State units | `timeout = 30` | `timeout_seconds = 30` or `30.seconds` |
| Name at the level of intent | `delete_page_and_references_and_key` | `delete(page)` |

### Ruby conventions

- `snake_case` for methods and variables, `CamelCase` for classes and modules, `SCREAMING_SNAKE_CASE` for other constants.
- **Predicates end in `?`** and return a boolean. Skip `is_`, `has_` and `check_` prefixes.
- **`!` marks the more surprising variant of a pair**: `save` / `save!`, `sort` / `sort!`. Do not add it to every method that mutates. `Array#delete` mutates and has no bang.
- **No `get_` or `set_` prefixes.** Use `email` and `email=`.
- Class names are concepts (`Invoice`) or roles (`OverdueInvoiceQuery`). Verb phrases belong in method names.

## 4. Methods

### 4.1 Size and focus

Method length is a signal, not a limit. Look twice above about ten lines (RuboCop stops you at 15, appendix C), and ask: can I describe this method in one sentence without "and then"?

Split when a method mixes abstraction levels, has comment-labelled sections, or nests more than two deep.

```ruby
# Avoid: file handling, parsing and persistence in one body
def import_accounts(path)
  # read file
  lines = File.readlines(path, chomp: true)
  # create accounts
  lines.each do |line|
    name, email = line.split(",")
    Account.create!(name: name.strip, email: email.strip)
  end
end
```

```ruby
# Prefer: each comment became a name, and CSV replaces hand parsing
def import_accounts(path)
  account_rows(path).each { |attributes| Account.create!(attributes) }
end

def account_rows(path)
  CSV.foreach(path, headers: %i[name email], strip: true).map(&:to_h)
end
```

Extraction can go too far. A one-line private method that only renames another call adds a jump and no information.

From Ruby 3.4, `csv` is no longer a default gem, so add it to the `Gemfile`.

### 4.2 Parameters

- Zero to two positional parameters is normal. At three, use keywords.
- **Use keyword arguments when order is not obvious.** `login(password, username)` runs without error and never works.
- **Group parameters that travel together into a value object.** It validates once and is reused.
- **No boolean flags that select behavior.** Write two methods.
- **Do not mutate arguments.** Return a new object.

```ruby
GameConfig = Data.define(:player_count, :rounds, :network) do
  def initialize(player_count:, rounds: 1, network: false)
    max_players = network ? 64 : 4
    unless (1..max_players).cover?(player_count)
      raise ArgumentError, "player_count must be between 1 and #{max_players}"
    end

    super
  end
end

GameConfig.new(player_count: 4)
```

### 4.3 Return values

Pick one contract and keep it.

| Situation | Contract | Rails example |
|---|---|---|
| Absence is normal | value or `nil`, documented by the name | `find_by` |
| Absence is a bug or a 404 | value, or raise | `find`, `find_by!` |
| Many results | always a collection, possibly empty | `where` |
| Failure is expected and has details | a result object, or a record with `errors` | `save` + `errors` |
| "Nothing" has sensible behavior | null object | see 6.6 |

Never return `nil` where a caller expects a collection.

### 4.4 Guard clauses

Put preconditions first so the main path stays flat.

```ruby
def publish(article)
  return if article.published?
  raise NotApproved, "article #{article.id}" unless article.approved?

  article.update!(published_at: Time.current)
end
```

A guard must represent a real decision. `return if article.nil?` at the top of every method hides the caller's bug and is the most common form of redundant defense. See section 10.

### 4.5 Command or query

A method either changes state or answers a question. A method named like a query must not write.

### 4.6 Make call order visible

If step B needs step A, pass A's result to B. Order that exists only in someone's head will be broken.

```ruby
def generate(period)
  entries = load_entries(period)
  totals = summarize(entries)
  render(totals)
end
```

## 5. Conditionals

- **Name compound conditions.** `respawn(player) if player.ready_to_respawn?`
- **State conditions positively.** Avoid `unless !x` and predicates like `not_found?`.
- **`unless` only for one simple condition, never with `else`.** Otherwise write `if`.
- **Ternaries only when both branches are short,** and never nested.
- **Only `nil` and `false` are falsy.** `0`, `""` and `[]` are truthy, so `if items` does not test for emptiness.
- **Use `&&`, not `&`,** for boolean logic. `&` does not short-circuit and binds tighter than `==`.
- **Keep short-circuit order when extracting.** `admin = user.admin?` on its own line raises if `user` can be `nil`.
- **Avoid `and` / `or` for logic.** Their precedence is lower than `=`.

### Make unhandled cases loud

A `case` without `else` returns `nil` when a new value appears. Raise instead.

```ruby
def fee_rate(plan)
  case plan
  when :basic then 0.03
  when :pro   then 0.01
  else raise ArgumentError, "unknown plan: #{plan.inspect}"
  end
end
```

`Hash#fetch` gives the same protection in one line:

```ruby
FEE_RATES = { basic: 0.03, pro: 0.01 }.freeze

def fee_rate(plan) = FEE_RATES.fetch(plan)
```

If the same `case` appears in a second place, replace both with polymorphism or a lookup.

## 6. Classes and objects

### 6.1 One reason to change

A class should have one reason to change. Signs that it has more:

- You need "and" to describe it.
- Some instance variables are used by only some methods. That subset is another class.
- Unrelated teams or features edit it.

The brake: if the class is complete and nothing is about to change, leave it alone.

### 6.2 Layout

Order: constants, macros and `attr_*`, class methods, `initialize`, public methods, private methods in the order they are called.

### 6.3 Construction

- `initialize` assigns and validates. It does no I/O.
- Reject arguments that would produce a broken object, so the rest of the class needs no checks.
- Pass collaborators in with a default, so tests and other environments can replace them.

```ruby
class StatementExport
  def initialize(account:, storage: FileStorage.new)
    @account = account
    @storage = storage
  end

  def call
    @storage.write("statements/#{@account.id}.csv", rows)
  end

  private

  def rows
    @account.entries.map(&:to_csv).join
  end
end
```

Ruby does not need a dependency injection container. A default keyword argument is enough.

### 6.4 Visibility and state

- Start private. Make a method public when something outside needs it.
- Prefer no accessor, then `attr_reader`, then `attr_accessor`. An accessor for every field exposes the implementation.
- `private` allows `self.foo` since Ruby 2.7. `protected` is for comparing instances of the same class, and rarely for anything else.
- Avoid class variables (`@@x`). They are shared with subclasses and across threads.
- Do not hand out mutable internals. Return a frozen or duplicated collection.

### 6.5 Value objects

Use a value object when a primitive carries rules: money, a percentage, an email address, a date range. The rule is then enforced at construction instead of in every method.

```ruby
Money = Data.define(:amount, :currency) do
  def initialize(amount:, currency:)
    raise ArgumentError, "currency is required" if currency.to_s.empty?

    super(amount: BigDecimal(amount.to_s), currency: currency.to_s.upcase.freeze)
  end

  def +(other)
    raise ArgumentError, "currency mismatch" unless currency == other.currency

    with(amount: amount + other.amount)
  end
end

Money.new(amount: "10.50", currency: "inr") + Money.new(amount: 2, currency: "INR")
```

`Data` prevents reassignment, but it is shallow. An array stored inside can still be mutated, so freeze it. Prefer `Data` to `OpenStruct`, and to `Struct` unless you need mutation. Never use `Float` for money.

### 6.6 Null objects

When "nothing" has clear behavior, give it a class instead of scattering `nil` checks.

```ruby
class GuestUser
  def name = "Guest"
  def admin? = false
end

def current_user = @current_user || GuestUser.new
```

Do not use one to hide a failure. A missing record that should exist must raise.

### 6.7 Tell, don't ask

If a method reads several fields of another object and computes a result, that method belongs on the other object.

```ruby
# Avoid
total = order.items.sum { |item| item.price * item.quantity } - order.discount

# Prefer
total = order.total
```

**Law of Demeter:** `order.customer.address.city` ties the caller to three structures. Ask the direct collaborator: `order.shipping_city`. Chains that return the same kind of object, such as `Order.working.recent.limit(10)`, are fine.

### 6.8 Composition and inheritance

- "Has a" or "uses a" means composition. "Is a" means inheritance, and only if the subclass honors the whole contract.
- Keep hierarchies to three levels at most.
- Do not inherit to share code or constants.
- **Substitution test:** if a subclass must raise or ignore an inherited method, it is not a subtype.

### 6.9 SOLID in Ruby terms

| Principle | In Ruby |
|---|---|
| Single responsibility | One reason to change per class |
| Open/closed | Add a class or a lookup entry instead of another `elsif` |
| Liskov substitution | Subclasses and duck types keep the same arguments, returns and errors |
| Interface segregation | Small roles; do not make implementers stub methods they do not need |
| Dependency inversion | Depend on a message (`storage.write`), not a vendor class |

Do not create an abstract base class for a single implementation. Duck typing already provides the interface.

### 6.10 Class methods

Use them for alternative constructors (`Invoice.from_order(order)`) and for operations on the whole set. Anything that works on one instance is an instance method.

## 7. Modules, blocks and metaprogramming

### Modules

| Need | Use |
|---|---|
| Shared instance behavior ("-able") | `include` |
| Shared class methods | `extend`, or `class_methods` in a concern |
| Wrap an existing method and call `super` | `prepend` |
| Stateless functions | `module_function` or `extend self` |
| Avoid name clashes | module as namespace |

- When two included modules define the same method, the last one included wins, with no warning. Avoid generic names such as `email` or `process`.
- A module that needs six things from its host is a class waiting to be extracted.
- Do not name a module after a core constant. Defining `module Math` reopens Ruby's own `Math`.

### Blocks, procs and lambdas

- A lambda checks its arguments, and `return` leaves only the lambda. A proc is lenient, and its `return` leaves the enclosing method. Use lambdas for stored callables.
- Use the block form for resources, so they close on error: `File.open(path) { |file| ... }`.
- Prefer `map`, `select`, `sum`, `tally`, `group_by` and `each_with_object` to manual accumulation.

### Metaprogramming

Use the least powerful tool that works:

1. A plain method.
2. A hash lookup.
3. `define_method` over a fixed list.
4. `method_missing`, only for truly open-ended names, always with `respond_to_missing?` and `super`.

- Do not monkey-patch core classes in application code. The change applies to the whole process. If you must patch a gem, isolate it in one file with the version and the reason, or use a refinement.
- Never pass user input to `send`, `constantize`, `eval` or `instance_variable_set`. Use `public_send` with an allowlist.

## 8. Errors and failure

### 8.1 Raise or return?

- **Raise** when the caller cannot sensibly continue, or when the state should be impossible.
- **Return** when failure is an ordinary outcome that the caller must branch on, such as a failed form validation.

Do not turn an exception into `nil` or `false`. That moves the failure somewhere harder to debug.

### 8.2 Rescue rules

1. Rescue the most specific class you can handle.
2. Never `rescue Exception`. It catches `SignalException`, `SystemExit` and `NoMemoryError`. A bare `rescue` catches `StandardError`, which is still too broad outside a top-level boundary.
3. Never leave a rescue empty. Handle it, translate it, or let it go.
4. Keep the `begin` body small, so you know which call failed.
5. Catch-all handling belongs in one outer place: `rescue_from`, the job runner, or a process main loop. It must log.
6. Avoid inline `rescue`: `Integer(x) rescue 0` hides everything.

### 8.3 Error classes

Give each component a base error, and make specific errors inherit from it. Callers can rescue one or all, and new errors do not break them.

```ruby
class PaymentGateway
  class Error < StandardError; end
  class Unavailable < Error; end
  class Declined < Error; end

  def initialize(http:)
    @http = http
  end

  def charge(amount)
    @http.post("/charges", amount:)
  rescue Net::OpenTimeout, Net::ReadTimeout => e
    raise Unavailable, "charge timed out: #{e.message}"
  end
end
```

Raising inside `rescue` sets `cause` automatically, so the original backtrace is kept.

### 8.4 Retry only when it is safe

| Failure | Action |
|---|---|
| Timeout, connection reset, 5xx | Outcome unknown. Retry only if the operation is idempotent; otherwise look it up first |
| 429 | Retry after the delay the server gives |
| Validation error, 4xx | Do not retry. Surface it |
| Bug (`NoMethodError`, `KeyError`) | Do not retry. Let it reach error tracking |

Always bound the attempts and add backoff with jitter.

## 9. Comments and formatting

**Write a comment to explain why.** A provider quirk, an external constraint, a surprising rule, a safety assumption.

```ruby
# The provider redelivers events for 24 hours, so this write must be idempotent.
event.process_once!
```

**Delete comments that:**

- repeat the code (`# find user` above `User.find`)
- label sections of a long method; extract methods instead
- record history or authorship; Git does that
- mark banners or closing `end`s
- disable code; delete the code
- no longer match the code

Public gem APIs deserve full documentation.

**Formatting** is the tool's job. Configure RuboCop once and stop discussing it in review. Match the file you are editing. Keep related lines together, separate concepts with a blank line, and declare variables next to their use.

---

# Part II: Rails

## 10. Validation: check once, in the right layer

This is the most common source of unnecessary code, so it gets the most detail.

### 10.1 The rule

Validate data where it enters, then trust it. Before adding a `nil?`, `blank?` or `present?` check, **name the layer that already guarantees the value.** If you can name one, the check is dead code.

### 10.2 What each layer actually guarantees

Each guarantee is narrower than it first appears. A model validation alone is not a complete guarantee.

| Layer | Guarantees | Does not guarantee |
|---|---|---|
| Routes | The path segment exists | That the record exists |
| `params.expect` | Expected keys and shape; otherwise 400 | Types or values. `quantity: "abc"` passes |
| Attribute casting | The Ruby type | That the input made sense. `"abc"` becomes `0` in an integer column |
| Model validation | The record was valid when saved through a validating method | Old rows, rows written with `update_all`, `insert_all` or `update_column`, or unsaved instances |
| `NOT NULL`, `CHECK`, unique index, foreign key | The invariant holds for every row, whatever wrote it | A helpful error message |
| `find`, `create!`, `save!` | You have a record, or an exception was raised | |

Methods that skip validations include `update_all`, `update_column(s)`, `update_attribute`, `insert_all`, `upsert_all`, `increment!`, `toggle!`, `touch` and `save(validate: false)`.

### 10.3 Is this check redundant?

Take `user.email.blank?`, where the model has `validates :email, presence: true`:

| Situation | Verdict |
|---|---|
| Persisted record, column is `NOT NULL`, validation present | **Redundant.** Delete the check |
| Persisted record, validation present, column nullable | **Fix the schema.** Backfill, add `NOT NULL`, then delete the check |
| Unsaved record in a form flow | **Call `valid?` or `save`,** not a second hand-written check |
| Raw params, webhook payload, CSV row, ENV, API response | **Needed.** This is the boundary |
| Column is legitimately optional | **Needed.** `nil` is a real case |

`NOT NULL` still allows `""`. If blank strings matter and writers can bypass the model, add a `CHECK` constraint.

### 10.4 Which checks go in the database as well?

Two layers are not duplication when they do different jobs. The model produces a message for a person. The database protects the data.

- **Always in the database:** required columns, uniqueness, foreign keys, and any invariant that would corrupt money or state.
- **Uniqueness needs the index.** `validates :x, uniqueness: true` runs a query first, so two concurrent requests can both pass.
- **Model only:** formats, lengths, conditional rules, and rules that depend on configuration.

Business rules in stored procedures are hard to maintain. That is not a reason to skip constraints.

### 10.5 Before and after

```ruby
# Avoid: every check repeats a guarantee
def deactivate(user_id)
  return if user_id.blank?
  user = User.find(user_id)
  return if user.nil?                    # find raises; this never runs
  return unless user.email.present?      # NOT NULL plus validation

  if user.update!(active: false)         # update! never returns false
    UserMailer.goodbye(user).deliver_later if user.email.present?
  end
rescue StandardError => e                # hides bugs
  Rails.logger.error(e.message)
  nil
end
```

```ruby
# Prefer
def deactivate(user)
  user.update!(active: false)
  UserMailer.goodbye(user).deliver_later
end
```

### 10.6 Safe navigation is a claim

`user&.account&.plan` says that both `user` and `account` may legitimately be `nil`. If they may not, `&.` turns a clear error here into a confusing one later. Use it only where `nil` is a real case.

## 11. Convention over configuration

Rails already decided most of this. Restating a default is noise, and overriding it needs a reason.

| Do not write | Because Rails does it |
|---|---|
| `self.table_name = "orders"` in `Order` | Inferred |
| `foreign_key: :user_id` on `belongs_to :user` | Inferred |
| `validates :user, presence: true` on `belongs_to :user` | Required by default since Rails 5 |
| Hand-written `created_at` handling | `t.timestamps` |
| Seven hand-written routes | `resources :orders` |
| `render :show` in `show` | Implicit |
| Hand-made CSRF, sessions or password hashing | Built in: `protect_from_forgery`, `has_secure_password`, the authentication generator |
| Hand-edited `db/schema.rb` | Generated by migrations |
| Custom date, inflection or blank helpers | Active Support |

Before writing a helper, search three places in order: Ruby core, Active Support, this repository.

## 12. Where code goes

### 12.1 Placement table

Work down the list and stop at the first match.

| The code is about | Put it in |
|---|---|
| HTTP: params, status, headers, authentication | Controller |
| One record's data, rules or state changes | Model |
| A reusable query fragment | Scope |
| A complex or multi-table read | Query object |
| A concept with rules but no table | Value object or plain Ruby class in `app/models` |
| A workflow that spans several models or touches an external system | Workflow object in `app/models` (12.3) |
| Talking to a vendor | Adapter in `app/gateways` or `app/clients` |
| Slow or retryable work | Job, which calls one of the above |
| Formatting for HTML | Helper, partial or presenter |
| Formatting for JSON | Serializer or an explicit attribute list |
| The same behavior in several models | Concern, if it is one cohesive capability |

### 12.2 Fat model or service objects?

Two common positions: thin controllers with fat models, or data-only models with all logic in services.

**Decision:** Active Record objects are meant to carry domain behavior, so start in the model.

Keep a method **in the model** when it uses mostly that record's own data and would change for the same reason as the record: `order.total`, `subscription.expired?`, `booking.cancel`.

**Move it out** when any of these holds:

- it talks to an external system
- it coordinates several aggregates
- it has its own state or lifecycle
- it changes for a different reason, as licensing, reporting and billing do for `User`

Extract by concept (`License`, `BookingPayment`), not by layer (`UserService`, `OrderManager`).

### 12.3 Workflow objects

Use one when a business operation spans models or systems. Do not wrap a single `Model.create!` in one.

- Name it after the operation: `BookingPayment`, `UserRegistration`.
- One public method. `call` is common; the choice matters less than using the same one everywhere.
- Inject collaborators through keywords.
- Return one consistent thing. Raise for exceptional failures.
- It coordinates. The rules stay in the models it calls.

```ruby
class UserRegistration
  def initialize(mailer: UserMailer)
    @mailer = mailer
  end

  # Returns the user. Check user.persisted?, or user.errors on failure.
  def call(attributes)
    user = User.new(attributes)
    @mailer.welcome(user).deliver_later if user.save
    user
  end
end
```

Two mistakes to avoid here: re-checking `email.empty?` before `save!`, which repeats the model validation, and sending mail with `deliver_now`, which blocks the request and fails the registration when the mail server is down.

For long workflows with many failure points, a step pipeline such as `Dry::Transaction` is reasonable. For two or three steps it is overhead.

## 13. Models

### 13.1 Layout

Use a fixed order: constants, `enum`, associations, `normalizes`, validations, callbacks, scopes, class methods, public methods, private methods.

### 13.2 Associations

- Decide `dependent:` on every `has_many`. Use `:restrict_with_exception` when children must not disappear silently.
- Back every `belongs_to` with a foreign key constraint.
- Prefer `has_many :through` to `has_and_belongs_to_many`. The join almost always gains attributes later.
- The side with the foreign key column has `belongs_to`; the other has `has_one` or `has_many`.

### 13.3 Callbacks

Callbacks run on every save, in an order that is easy to break and hard to see.

| Acceptable | Avoid |
|---|---|
| Setting or normalizing the record's own attributes | Sending mail, calling APIs, enqueuing business workflows |
| `after_commit` for technical concerns such as cache expiry or search indexing | Changing other models |
| | `before_save` chains that depend on each other |

```ruby
# Avoid: importing old users, fixing a record in the console and every test all send mail
class User < ApplicationRecord
  after_create :send_welcome_email
end

# Prefer: the one place that means "someone signed up" sends it
UserRegistration.new.call(attributes)
```

Prefer `normalizes :email, with: ->(e) { e.strip.downcase }` to a `before_validation` callback. Put business side effects in the workflow object, where the caller can see them.

### 13.4 State

Model a lifecycle as an explicit state machine: a string enum, a transition table, and one method that enforces it. Avoid combinations of booleans such as `paid`, `shipped`, `cancelled`, which allow impossible states. Section 26 has a complete example.

```ruby
# Avoid: four flags allow sixteen combinations, most of them nonsense
order.update!(paid: true, shipped: false, cancelled: true, refunded: false)

# Prefer: one state, and only allowed moves
order.transition_to!("refunded")
```

```ruby
enum :status, { draft: "draft", approved: "approved", published: "published" }, validate: true
```

- Use string-backed enums. Integer enums break if someone reorders the list.
- The keyword form `enum status: { ... }` was removed in Rails 8.
- `validate: true` gives a validation error instead of an `ArgumentError` on assignment.

### 13.5 Scopes

- A scope returns a relation, always. If it might return `nil` or a record, write a class method.
- Keep one idea per scope and compose them.
- Avoid `default_scope`. It affects every query and also sets attributes on new records.

### 13.6 Concerns

A concern should be a capability you can name: `Archivable`, `Searchable`. Splitting a large model into `UserMethods` and `UserMoreMethods` only hides its size.

## 14. Controllers and JSON APIs

### 14.1 Shape

A controller action does four things: load, authorize, call one domain method, respond. If it does more, move the rest down.

```ruby
# Avoid: finds anyone's order, holds the rules and talks to a vendor
def refund
  order = Order.find(params[:id])
  if order.status == "paid" && order.paid_at > 30.days.ago
    Stripe::Refund.create(charge: order.charge_id)
    order.update(status: "refunded")
  end
  redirect_to order
end

# Prefer: OrderRefund holds the workflow, and the order knows if it is refundable
def create
  order = current_user.orders.find(params.expect(:order_id))

  if OrderRefund.new(order:).call
    redirect_to order, notice: t(".refunded")
  else
    redirect_to order, alert: t(".not_refundable")
  end
end
```

- Stick to the seven REST actions. A new verb often means a new resource: `POST /orders/1/cancellation` instead of `POST /orders/1/cancel`.
- Load through the owner: `current_user.orders.find(params.expect(:id))`. This also enforces access.
- Use `before_action` for authentication and loading, then do not re-check inside the action.
- Handle errors once, with `rescue_from` in `ApplicationController`.

### 14.2 Parameters

```ruby
def order_params
  params.expect(order: %i[product_id quantity note])
end
```

`params.expect` (Rails 8) returns 400 for malformed input. With `require(...).permit(...)`, sending `order=text` raises `NoMethodError` and returns 500.

Never call `permit!`. Never permit `role`, `status`, `user_id` or `admin` from user input.

### 14.3 Never ignore the result of `save`

If you call `create` and redirect whatever happened, a failed save looks like success. Branch on the result, or use the bang method with a central handler.

```ruby
def create
  @review = current_user.reviews.build(review_params)

  if @review.save
    redirect_to @review, notice: "Review saved"
  else
    render :new, status: :unprocessable_content
  end
end
```

Turbo needs the 422 status to display the form errors.

### 14.4 Status codes

| Case | Status |
|---|---|
| Read or updated, with body | 200 |
| Created | 201 |
| Accepted for background work | 202 |
| Deleted, or updated without body | 204 |
| Malformed request | 400 |
| Not authenticated | 401 |
| Authenticated but not allowed | 403, or 404 to avoid confirming the record exists |
| Not found | 404 |
| Duplicate or stale version | 409 |
| Failed validation | 422 |
| Rate limited | 429 |
| Dependency down | 503 |

### 14.5 API rules

- **Plural nouns** in paths; versioned namespace (`/api/v1`).
- **One error format** across the API: a stable machine-readable code plus details. No stack traces or library names.
- **Allowlist output fields.** Never `render json: user`. A new sensitive column would be exposed automatically.
- **Paginate every collection** and cap the page size. Prefer cursor pagination for large or changing sets.
- **Allowlist sort and filter fields.** They cannot be bound as SQL parameters.
- **Make creation retry-safe.** Accept a client-generated key backed by a unique index.
- **Detect lost updates** with `lock_version`, and return 409 on `ActiveRecord::StaleObjectError`.
- **Send decimals as strings.** JSON numbers become floats in JavaScript. Rails does this by default.
- **Document with OpenAPI,** and test responses against it.

## 15. Queries

### 15.1 N+1

```ruby
# Avoid: one query per order
Order.limit(50).each { |order| puts order.customer.name }

# Prefer
Order.includes(:customer).limit(50).each { |order| puts order.customer.name }
```

- `preload` runs separate queries, `eager_load` uses one join, and `includes` chooses between them.
- `strict_loading` raises on lazy loads. Turn it on for hot paths, or in tests with `config.active_record.strict_loading_by_default`.
- Do not query inside a loop, a view or a serializer.

### 15.2 Let the database do the work

| Avoid | Prefer |
|---|---|
| `User.all.select(&:active?)` | `User.where(active: true)` |
| `users.map(&:email)` when only emails are needed | `users.pluck(:email)` |
| `orders.to_a.sum(&:total)` | `orders.sum(:total)` |
| `orders.count > 0` | `orders.exists?` |
| `Order.all.each` | `Order.find_each` |
| 1,000 `create!` calls | `insert_all!` in batches, with constraints in place |

- `count` always queries, `length` loads the records, and `size` picks the cheaper one.
- `present?` on a relation loads it. Use `exists?` unless you need the records next.

### 15.3 SQL safety

```ruby
SORTABLE = { "created" => :created_at, "total" => :total }.freeze

def sorted_orders(sort_param)
  Order.order(SORTABLE.fetch(sort_param, :created_at) => :desc)
end

Order.where("total > ?", 100)   # bound
Order.where(total: 100..)       # better: no SQL string
```

Never interpolate input into `where`, `order`, `pluck`, `joins` or `find_by_sql`.

### 15.4 Indexes

- Index foreign keys and the columns you filter, join or sort by.
- In a composite index, put equality columns first, then the range or sort column.
- Use a partial index for a small hot subset, such as open orders.
- Check with `EXPLAIN (ANALYZE, BUFFERS)` on realistic data. An unused index still costs every write.
- Normalize to third normal form first. Denormalize only for a measured reason.

### 15.5 Query objects

Use one for a read that is too large for a scope. Accept a relation so it composes, and return a relation so callers can continue.

```ruby
class InactiveUsersQuery
  def initialize(relation = User.all)
    @relation = relation
  end

  def call(since: 6.months.ago)
    @relation.where(paid_account: false, last_login_at: ..since)
  end
end
```

## 16. Migrations

- One schema concern per migration. Never edit one that has run elsewhere.
- Make it reversible, or define `down` as `raise ActiveRecord::IrreversibleMigration`.
- Do not use application models inside a migration. They will change and the migration will break. Use SQL, or define a minimal class in the file.
- Separate schema changes from data backfills. Run large backfills as batched jobs.
- Old code runs during a deploy, so every step must work with both versions.

### Adding a required column to a live PostgreSQL table

Each step ships separately.

1. Add the column as nullable. Deploy code that writes it.
2. Backfill in batches.
3. Add the constraint without scanning the table, then validate it, then set `NOT NULL`.

```ruby
class AddRegionCheckToOrders < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :orders, "region IS NOT NULL", name: "orders_region_present", validate: false
  end
end
```

```ruby
class RequireRegionOnOrders < ActiveRecord::Migration[8.1]
  def up
    validate_check_constraint :orders, name: "orders_region_present"
    change_column_null :orders, :region, false
    remove_check_constraint :orders, name: "orders_region_present"
  end

  def down
    add_check_constraint :orders, "region IS NOT NULL", name: "orders_region_present", validate: false
    change_column_null :orders, :region, true
  end
end
```

PostgreSQL 12 and later use the validated constraint to skip the full scan when setting `NOT NULL`.

### Adding an index without blocking writes

```ruby
class IndexOrdersOnRegion < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :orders, :region, algorithm: :concurrently
  end
end
```

### Removing a column

1. Deploy `self.ignored_columns += ["legacy_code"]`.
2. Drop the column in the next deploy.
3. Remove the `ignored_columns` line.

The `strong_migrations` gem catches most of these mistakes in development.

## 17. Jobs, transactions and idempotency

### 17.1 Jobs

- **Assume every job runs at least twice.** Make the second run harmless.
- Pass records or ids, not large payloads. Reload state inside the job.
- Keep the job thin. It calls one domain method and declares its retry policy.
- `retry_on` named transient errors with an attempt limit. Use `discard_on ActiveJob::DeserializationError` when a deleted record makes the job meaningless.
- Split long jobs into batches. Rails 8.1 adds `ActiveJob::Continuable` for resumable steps.

### 17.2 Transactions

- Wrap writes that must succeed together.
- **No HTTP calls, mail or sleeps inside a transaction.** They hold locks and connections, and cannot be rolled back.
- **Enqueue after commit.** Otherwise a worker may look for a row that does not exist yet. Set `self.enqueue_after_transaction_commit = true` in `ApplicationJob`; it is `false` by default in Rails 8.1.
- A crash between commit and enqueue loses the job. If that matters, use a queue in the same database, an outbox table, or a sweeper for stuck records.
- In PostgreSQL, any error aborts the transaction. Rescue `RecordNotUnique` outside the transaction, not inside.

### 17.3 Idempotency

Choose the mechanism by the operation:

| Operation | Mechanism |
|---|---|
| Insert from a client or event | Unique index on an external key |
| State change | Transition table plus a row lock |
| External call | Idempotency key sent to the vendor, plus a lookup before any retry |
| Upsert | `upsert_all` with `unique_by` |

### 17.4 Work across several systems

There is no shared transaction. Give each step a compensating action, persist progress so that another process can resume, and put irreversible steps such as email last.

## 18. External services and configuration

### 18.1 One adapter per vendor

Vendor names, payload formats and error classes stay inside a single class. The rest of the application sees your method names, your value objects and your errors.

The adapter must:

- set open and read timeouts explicitly
- translate vendor errors into your own
- validate and convert the response, because it is untrusted input
- log the request id, duration and outcome, never credentials

Write a few contract tests against recorded or sandbox responses, so a vendor change is caught by a test.

### 18.2 Configuration

- Read `ENV` in one place: `config/` or a single settings class.
- Use `ENV.fetch("KEY")` so that a missing required value stops the boot.
- Convert types there: `Integer(ENV.fetch("MAX_RETRIES", "5"))`.
- Keep secrets in Rails credentials or the platform's secret store.
- Do not add a setting until a second value exists.

### 18.3 Dependencies

Before adding a gem: check whether Rails already does it, whether it is maintained, and whether you need more than a small part of it. Commit `Gemfile.lock`, run `bundler-audit` in CI, and treat `0.x` versions as unstable.

## 19. Concurrency

Puma and Solid Queue run threads, so ordinary Rails code is concurrent code.

- **No mutable global state.** That includes class variables, class-level instance variables and `||=` on a class. Use `ActiveSupport::CurrentAttributes` for per-request data.
- **Check-then-act is a race.** `find_by` followed by `create`, or reading a balance and then saving it, needs a unique index or a lock.
- **Prefer atomic SQL:** `Account.where(id:).where("balance >= ?", amount).update_all(["balance = balance - ?", amount])`. It returns the number of rows changed; `0` means the money was not there.
- **Lock rows** with `with_lock`, briefly, and always in the same order to avoid deadlocks.
- **Size the pool:** the database pool must cover all threads in the process.
- **Assume a library is not thread-safe** unless its documentation says so.
- **The GVL does not protect you.** It keeps the interpreter consistent, not your logic. Threads help with I/O; use processes for CPU work.
- **Handle `SIGTERM`** in long-running processes: stop taking work, finish or release the current item, then exit.
- **Keep threading code separate** from business logic, and test the logic without threads.

## 20. Security

- [ ] Every action authenticates and authorizes. Records load through the owner's scope.
- [ ] Input is allowlisted with `params.expect`. Output fields are allowlisted.
- [ ] No string interpolation in SQL, and no user input in `send`, `constantize`, `eval` or `redirect_to`.
- [ ] No `html_safe` or `raw` on user content. Use `sanitize`.
- [ ] Shell commands use the array form: `system("convert", input, output)`.
- [ ] Tokens are compared with `ActiveSupport::SecurityUtils.secure_compare`.
- [ ] Webhooks verify a signature before parsing.
- [ ] String length is checked before a regex runs.
- [ ] Regexes use `\A` and `\z`, not `^` and `$`, which match per line in Ruby.
- [ ] Numbers have an upper bound. Arrays and page sizes are capped.
- [ ] Uploads have a type allowlist, a size limit and a server-generated filename.
- [ ] Rate limits apply to login, password reset and expensive endpoints (`rate_limit`).
- [ ] Logs contain no passwords, tokens, session ids or personal data. Check `filter_parameters`.
- [ ] `brakeman` and `bundler-audit` run in CI.
- [ ] The application's database user has only the rights it needs.

## 21. Logging and observability

| Level | Use for |
|---|---|
| `debug` | Detail for development; off in production |
| `info` | Business events: booking confirmed, job finished |
| `warn` | Unexpected but handled: retry, fallback, stale event |
| `error` | An operation failed and someone may need to act |
| `fatal` | The process cannot continue |

- Log to standard output and let the platform collect it.
- Log an event name with fields, not a sentence: `event=booking_confirmed booking_id=42 duration_ms=118`.
- Carry a request id or correlation id through jobs and outgoing calls.
- Log an error once, where it is handled. Logging and re-raising at every level creates duplicates.
- Report handled exceptions with `Rails.error.report(e)`.
- Alert on metrics that reflect user impact: error rate, latency, queue delay.

For debugging, use the `debug` gem (`binding.break`), which ships with Rails. It replaces `byebug`.

## 22. Views and helpers

```erb
<%# Avoid: queries and rules in the template %>
<% Order.where(user_id: @user.id).each do |order| %>
  <% if order.status == "pending" && order.created_at > 1.hour.ago %>
    <%= button_to "Cancel", order_cancellation_path(order) %>
  <% end %>
<% end %>

<%# Prefer: the controller loads, the model decides, a partial draws %>
<%= render partial: "order", collection: @orders %>
```

- No queries in views. Load data in the controller.
- No business decisions in views. Ask the model: `order.cancellable?`.
- Put repeated markup in partials, formatting in helpers, and larger display logic in a presenter or component.
- Pass locals to partials explicitly instead of relying on instance variables.
- Use `render partial: "order", collection: @orders`, which is faster than rendering in a loop.

---

# Part III: Practice

## 23. Testing

### 23.1 What to test where

| Spec type | Covers | Amount |
|---|---|---|
| Model and plain Ruby | Rules, transitions, edge cases | Most |
| Request | Status, response body, authentication, error format | Every endpoint: success plus main failures |
| Job | Retry policy and idempotency | Each job |
| Adapter | Request built, response parsed, errors translated | Each vendor |
| System | Critical user journeys | Few |

Use request specs, not controller specs.

Let model specs use the real database. Constraints, casting and scopes are part of the behavior, and mocking Active Record tests nothing.

### 23.2 Test first

1. List the cases: success, invalid input, boundary values, external failure, repeated call.
2. Write one failing example.
3. Write the simplest code that passes.
4. Refactor while green.

Listing cases first matters most when an agent writes the code. Tests written afterwards tend to confirm whatever the code does, bugs included.

### 23.3 Edge cases to consider

- empty, one, many
- `nil`, blank, whitespace, very long
- zero, negative, minimum, maximum, one past the limit
- decimal rounding
- duplicate delivery, out-of-order delivery, two at once
- timeout before and after the remote side acted
- time zone and daylight saving boundaries

### 23.4 Good examples

```ruby
RSpec.describe Subscription do
  describe "#expired?" do
    it "is false on the last paid day" do
      subscription = described_class.new(paid_until: Date.current)

      expect(subscription).not_to be_expired
    end

    it "is true the day after" do
      subscription = described_class.new(paid_until: Date.yesterday)

      expect(subscription).to be_expired
    end
  end
end
```

- The description states behavior, not the method name repeated.
- Arrange, act, assert, separated by blank lines.
- One concept per example. Several `expect`s are fine if they describe one outcome.
- Setup shows only what matters to this example.
- Test through the public interface. Never `send` a private method.

### 23.5 Doubles

- Mock your own adapter, not the vendor's HTTP client.
- Use `instance_double` and `class_double`. They fail when the real method changes.
- Do not stub the object under test.
- More than five or six stubs means the class has too many collaborators.

### 23.6 Reliability

- Each example runs alone and in any order.
- Freeze time with `travel_to`. Never `sleep`.
- Prefer `let` and inline setup to `let!`. Build records with the fewest attributes.
- Fix or delete a flaky test the day it appears.
- Never skip a failing test to get a green build. A broken main branch stops other work.

### 23.7 Coverage

Treat coverage as a way to find untested branches, not as proof. A covered line with no assertion is untested. Set a floor in CI and raise it. For code that moves money, require every branch.

## 24. Refactoring and patterns

### 24.1 How

Refactoring changes structure without changing behavior.

1. Have tests. If there are none, write characterization tests first.
2. Make one small change. Run the tests. Commit.
3. Keep refactoring commits separate from behavior changes.
4. Leave the file a little better than you found it, within the scope of your task.

| Smell | Refactoring |
|---|---|
| Unclear name | Rename |
| Long method | Extract method |
| Several responsibilities | Extract class |
| Long parameter list | Introduce a value object |
| Repeated `case` on a type | Lookup table or polymorphism |
| Deep nesting | Guard clauses |
| Repeated `nil` checks | Fix the boundary, or null object |
| Reading another object's fields | Move the method |
| Boolean flag argument | Two methods |
| Speculative abstraction | Inline it |

### 24.2 Duplication

Remove duplication of knowledge, not of shape. Two methods that look alike but change for different reasons should stay separate. Merging them creates a method full of flags. Three similar uses are a better trigger than two.

### 24.3 Design patterns in Ruby

Most classic patterns shrink in Ruby.

| Pattern | Ruby and Rails form | Use when |
|---|---|---|
| Strategy | A callable or an injected object | Algorithms are interchangeable |
| Factory | A class method or a `fetch` on a hash of classes | The type depends on data |
| Template method | A base class calling methods that subclasses define | Steps are fixed and details vary |
| Adapter | A class wrapping a vendor client | Always, for external services |
| Facade | One method in front of several objects | Callers need a simple entry point |
| Decorator | `SimpleDelegator`, or `prepend` | Adding behavior without editing a class |
| Observer | `ActiveSupport::Notifications` | Several independent technical listeners |
| Command | A job, or an object with `call` | Work is queued, logged or undone |
| State | Enum plus transition table; classes only if behavior differs greatly | Lifecycles |
| Chain of responsibility | Rack middleware, `before_action` | Cross-cutting request handling |
| Null object | A small class with safe defaults | "Nothing" has real behavior |
| Singleton | A module or `config.x`; not a hand-written singleton | Rarely |
| Iterator | `include Enumerable` and define `each` | Custom collections |
| Builder | Keyword arguments | Rarely needed |

Introduce a pattern when the problem appears. A pattern applied in advance is speculative code.

## 25. Performance

1. **Measure first.** Use `rack-mini-profiler`, `EXPLAIN ANALYZE`, `stackprof` or your APM.
2. **Fix in this order:** queries, then algorithm, then allocation, then caching.
3. **Optimize only code that runs often.** Startup code rarely matters.
4. **Measure again** and keep the change only if it helped.

- Use `Set` or a hash for membership tests in loops, not `Array#include?`.
- Index in-memory data once with `index_by` or `group_by` instead of calling `find` in a loop.
- Memoize with `||=` only when the value is truthy; use `defined?(@x)` when `nil` or `false` is valid.
- Cache last. Every cache needs an owner, a key that includes a version, and an expiry.

## 26. Worked example: a booking app

A small full-stack Rails 8.1 app. People sign in, book a room, pay and can cancel. It shows most of the core rules in about 15 short files.

**What was tested.** The files below ran on Ruby 3.3.6, Rails 8.1.4 and PostgreSQL 16 with 21 passing examples, including two that race real threads. Login comes from `bin/rails generate authentication`. `FakePaymentGateway` accepts everything. Page templates, locale text and the mail specs are left out here to save space.

```text
form -> BookingsController#create -> Booking#reserve   (database refuses overlaps)
                                          |
                                     PayBookingJob -> BookingPayment -> PaymentGateway
                                          |
                    pending -> paying -> confirmed | failed
                    pending or confirmed -> cancelled
```

### 26.1 Schema: rules that must always hold

```ruby
class CreateRoomsAndBookings < ActiveRecord::Migration[8.1]
  def change
    enable_extension "btree_gist"

    create_table :rooms do |t|
      t.string  :name,              null: false
      t.string  :time_zone,         null: false
      t.integer :hourly_rate_cents, null: false
      t.timestamps
    end

    create_table :bookings do |t|
      t.references :room, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.datetime :starts_at,   null: false
      t.datetime :ends_at,     null: false
      t.string   :status,      null: false, default: "pending"
      t.integer  :price_cents, null: false
      t.string   :reference,   null: false, index: { unique: true }
      t.string   :payment_id
      t.timestamps

      t.check_constraint "ends_at > starts_at", name: "bookings_end_after_start"
      t.exclusion_constraint "room_id WITH =, tsrange(starts_at, ends_at) WITH &&",
                             using: :gist, name: "bookings_no_overlap",
                             where: "status IN ('pending', 'paying', 'confirmed')"
    end
  end
end
```

The exclusion constraint is the only check for double booking. A query in the model could not promise it, because another request can insert between the query and the save. On MySQL or SQLite, lock the room row, query for an overlap and then insert.

### 26.2 Models

`app/models/booking.rb`

```ruby
class Booking < ApplicationRecord
  class InvalidTransition < StandardError; end

  TRANSITIONS = {
    "pending"   => %w[paying cancelled],
    "paying"    => %w[confirmed failed],
    "confirmed" => %w[cancelled],
    "cancelled" => [],
    "failed"    => []
  }.freeze

  enum :status, TRANSITIONS.keys.index_by(&:itself), validate: true

  belongs_to :room
  belongs_to :user

  has_secure_token :reference

  validates :starts_at, :ends_at, presence: true
  validates :starts_at, comparison: { greater_than: -> { Time.current } }, on: :create, allow_nil: true
  validates :ends_at, comparison: { greater_than: :starts_at }, allow_nil: true, if: :starts_at

  before_create :set_price

  scope :by_start, -> { order(:starts_at) }

  # Saves the booking and returns true or false. The database decides whether the slot is free, because
  # a query made here could be out of date by the time we insert.
  def reserve
    save!
    true
  rescue ActiveRecord::RecordInvalid
    false
  rescue ActiveRecord::ExclusionViolation
    errors.add(:base, :taken)
    false
  end

  def cancellable?
    (pending? || confirmed?) && starts_at.future?
  end

  def cancel
    with_lock do
      next false unless cancellable?

      transition_to!("cancelled")
    end
  end

  # Returns true for exactly one caller, however many workers race for it.
  def claim_for_payment!
    with_lock do
      next false unless pending?

      transition_to!("paying")
    end
  end

  def transition_to!(new_status, **attributes)
    unless TRANSITIONS.fetch(status).include?(new_status)
      raise InvalidTransition, "booking #{id}: #{status} -> #{new_status}"
    end

    update!(status: new_status, **attributes)
  end

  private

  def set_price
    self.price_cents = room.price_cents_for(ends_at - starts_at)
  end
end
```

`app/models/room.rb`

```ruby
class Room < ApplicationRecord
  has_many :bookings, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :time_zone, inclusion: { in: ->(_room) { ActiveSupport::TimeZone.all.map(&:name) } }
  validates :hourly_rate_cents, numericality: { only_integer: true, greater_than: 0 }

  def price_cents_for(duration)
    Rational(duration.to_i * hourly_rate_cents, 1.hour.to_i).round
  end
end
```

`before_create :set_price` is a good use of a callback: it sets the record's own data. The price is stored, so a later rate change does not alter old bookings.

### 26.3 Payment gateway: one class per vendor

`app/gateways/payment_gateway.rb`

```ruby
# The only payment class the rest of the application knows.
# Adapters translate vendor errors into the classes below.
class PaymentGateway
  class Error < StandardError; end

  # Outcome unknown: timeout, 5xx, dropped connection.
  class Unavailable < Error; end

  # The provider answered and refused.
  class Declined < Error; end

  Receipt = Data.define(:payment_id)

  def self.current
    Rails.configuration.x.payment_gateway.constantize.new
  end

  def charge(reference:, amount_cents:)
    raise NotImplementedError, "#{self.class}#charge"
  end

  # Returns a Receipt, or nil when the provider has no such charge.
  def lookup(reference)
    raise NotImplementedError, "#{self.class}#lookup"
  end
end
```

`app/gateways/fake_payment_gateway.rb`

```ruby
class FakePaymentGateway < PaymentGateway
  def charge(reference:, **)
    lookup(reference)
  end

  def lookup(reference)
    Receipt.new(payment_id: "fake-#{reference}")
  end
end
```

The base class looks like the single-implementation abstraction that 6.9 warns about. It earns its place because it holds the errors and `Receipt` that every adapter shares.

### 26.4 Charge at most once

`app/models/booking_payment.rb`

```ruby
# Charges a booking at most once. A retry never charges again: it asks the
# provider whether the first attempt went through.
class BookingPayment
  class Unreconciled < StandardError; end

  def initialize(booking:, gateway: PaymentGateway.current)
    @booking = booking
    @gateway = gateway
  end

  def call
    if @booking.claim_for_payment!
      confirm(@gateway.charge(reference: @booking.reference, amount_cents: @booking.price_cents))
    elsif @booking.paying?
      confirm(find_existing_charge)
    end
  rescue PaymentGateway::Declined
    @booking.transition_to!("failed")
  end

  private

  def find_existing_charge
    @gateway.lookup(@booking.reference) ||
      raise(Unreconciled, "booking #{@booking.id}: no charge for its reference")
  end

  def confirm(receipt)
    @booking.transition_to!("confirmed", payment_id: receipt.payment_id)
    BookingMailer.confirmed(@booking).deliver_later
  end
end
```

`app/jobs/pay_booking_job.rb`

```ruby
class PayBookingJob < ApplicationJob
  retry_on PaymentGateway::Unavailable, BookingPayment::Unreconciled,
           wait: :polynomially_longer, attempts: 5

  def perform(booking)
    BookingPayment.new(booking:).call
  end
end
```

A timeout does not mean the payment failed. The retry therefore looks the charge up and never charges again. If the provider still has no record after five attempts, the job fails and a person decides.

### 26.5 Controllers

`app/controllers/bookings_controller.rb`

```ruby
class BookingsController < ApplicationController
  before_action :set_room, only: %i[new create]
  around_action :use_room_time_zone, only: %i[new create]

  def index
    @bookings = Current.user.bookings.includes(:room).by_start
  end

  def show
    @booking = Current.user.bookings.find(params.expect(:id))
  end

  def new
    @booking = @room.bookings.build
  end

  def create
    @booking = @room.bookings.build(booking_params.merge(user: Current.user))

    if @booking.reserve
      PayBookingJob.perform_later(@booking)
      redirect_to @booking, notice: t(".created")
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_room
    @room = Room.find(params.expect(:room_id))
  end

  # A form sends "10:00" without a zone. It means 10:00 at the room.
  def use_room_time_zone(&)
    Time.use_zone(@room.time_zone, &)
  end

  def booking_params
    params.expect(booking: %i[starts_at ends_at])
  end
end
```

`app/controllers/cancellations_controller.rb`

```ruby
class CancellationsController < ApplicationController
  def create
    booking = Current.user.bookings.find(params.expect(:booking_id))

    if booking.cancel
      redirect_to booking, notice: t(".cancelled")
    else
      redirect_to booking, alert: t(".too_late")
    end
  end
end
```

Cancelling is its own resource, so the controller has one standard action instead of a custom verb.

### 26.6 Configuration

`config/initializers/payments.rb`

```ruby
Rails.application.configure do
  config.x.payment_gateway =
    Rails.env.local? ? ENV.fetch("PAYMENT_GATEWAY", "FakePaymentGateway") : ENV.fetch("PAYMENT_GATEWAY")
end
```

Staging and production do not boot without a real gateway, so nobody gets a free booking because of a missing setting.

### 26.7 Specs

`spec/support/bookings_helper.rb`

```ruby
module BookingsHelper
  def create_user(email: "ada@example.com")
    User.create!(email_address: email, password: "correct horse")
  end

  def create_room(**overrides)
    Room.create!({ name: "Blue Room", time_zone: "London", hourly_rate_cents: 2_000 }.merge(overrides))
  end

  def build_booking(room: create_room, user: create_user, from: 1.day.from_now, hours: 2, **)
    Booking.new(room:, user:, starts_at: from, ends_at: from + hours.hours, **)
  end

  def create_booking(**)
    build_booking(**).tap(&:save!)
  end

  def sign_in(user)
    post session_path, params: { email_address: user.email_address, password: "correct horse" }
  end
end

RSpec.configure { |config| config.include BookingsHelper }
```

`spec/models/booking_spec.rb`

```ruby
require "rails_helper"

RSpec.describe Booking do
  include ActiveSupport::Testing::TimeHelpers

  describe "#reserve" do
    it "stores the price at the time of booking" do
      booking = build_booking(hours: 3)

      expect(booking.reserve).to be(true)
      expect(booking.price_cents).to eq(6_000)
    end

    it "refuses a slot that overlaps another booking" do
      first = create_booking
      second = build_booking(room: first.room, user: first.user, from: first.starts_at + 1.hour)

      expect(second.reserve).to be(false)
      expect(second.errors).to be_of_kind(:base, :taken)
    end

    it "allows a booking that starts when another ends" do
      first = create_booking
      second = build_booking(room: first.room, user: first.user, from: first.ends_at)

      expect(second.reserve).to be(true)
    end

    it "frees the slot when a booking is cancelled" do
      first = create_booking
      first.cancel
      second = build_booking(room: first.room, user: first.user, from: first.starts_at)

      expect(second.reserve).to be(true)
    end

    it "rejects times that are missing, reversed or past" do
      expect(build_booking(hours: 0)).not_to be_valid
      expect(build_booking(room: Room.last, user: User.last, from: 1.hour.ago)).not_to be_valid
      expect(described_class.new).not_to be_valid
    end
  end

  describe "#cancel" do
    it "refuses once the booking has started" do
      booking = create_booking

      travel_to(booking.starts_at + 1.minute) do
        expect(booking.cancel).to be(false)
      end
    end
  end

  it "raises on an impossible transition" do
    booking = create_booking
    booking.cancel

    expect { booking.transition_to!("confirmed") }
      .to raise_error(described_class::InvalidTransition, /cancelled -> confirmed/)
  end
end
```

`spec/models/booking_concurrency_spec.rb`

```ruby
require "rails_helper"

RSpec.describe Booking do
  self.use_transactional_tests = false

  after { [described_class, Room, User].each(&:delete_all) }

  def race(count, &)
    Array.new(count) { Thread.new { ActiveRecord::Base.connection_pool.with_connection(&) } }.map(&:value)
  end

  it "gives a slot to exactly one of several simultaneous requests" do
    room = create_room
    user = create_user
    start = 1.day.from_now

    results = race(4) { build_booking(room:, user:, from: start).reserve }

    expect(results.count(true)).to eq(1)
  end

  it "lets exactly one worker claim a payment" do
    id = create_booking.id

    claims = race(4) { described_class.find(id).claim_for_payment! }

    expect(claims.count(true)).to eq(1)
  end
end
```

`spec/models/booking_payment_spec.rb`

```ruby
require "rails_helper"

RSpec.describe BookingPayment do
  include ActiveJob::TestHelper

  subject(:payment) { described_class.new(booking:, gateway:) }

  let(:booking) { create_booking }
  let(:gateway) { instance_double(PaymentGateway) }
  let(:receipt) { PaymentGateway::Receipt.new(payment_id: "p-1") }

  it "confirms the booking and sends one email" do
    allow(gateway).to receive(:charge).with(reference: booking.reference, amount_cents: 4_000).and_return(receipt)

    expect { 2.times { payment.call } }.to have_enqueued_mail(BookingMailer, :confirmed).once
    expect(booking.reload).to have_attributes(status: "confirmed", payment_id: "p-1")
  end

  it "marks the booking as failed when the card is declined" do
    allow(gateway).to receive(:charge).and_raise(PaymentGateway::Declined)

    payment.call

    expect(booking.reload).to be_failed
  end

  context "when the first attempt timed out" do
    before do
      allow(gateway).to receive(:charge).and_raise(PaymentGateway::Unavailable)
      suppress(PaymentGateway::Unavailable) { payment.call }
    end

    it "adopts the charge the provider already has" do
      allow(gateway).to receive(:lookup).with(booking.reference).and_return(receipt)

      payment.call

      expect(booking.reload).to be_confirmed
      expect(gateway).to have_received(:charge).once
    end

    it "refuses to charge again when the provider has no record" do
      allow(gateway).to receive(:lookup).and_return(nil)

      expect { payment.call }.to raise_error(described_class::Unreconciled)
      expect(gateway).to have_received(:charge).once
    end
  end
end
```

`spec/requests/bookings_spec.rb`

```ruby
require "rails_helper"

RSpec.describe "Bookings", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create_user }
  let(:room) { create_room(time_zone: "Tokyo") }

  def book(starts_at:, ends_at:)
    post room_bookings_path(room), params: { booking: { starts_at:, ends_at: } }
  end

  it "sends a visitor to the login page" do
    get bookings_path

    expect(response).to redirect_to(new_session_path)
  end

  context "when signed in" do
    before { sign_in(user) }

    it "reads the times in the room's time zone" do
      day = 2.days.from_now.to_date

      expect { book(starts_at: "#{day}T10:00", ends_at: "#{day}T12:00") }.to have_enqueued_job(PayBookingJob)
      expect(Booking.last.starts_at).to eq(Time.utc(day.year, day.month, day.day, 1))
    end

    it "shows the form again when the slot is taken" do
      taken = create_booking(room:, user:)

      book(starts_at: taken.starts_at.in_time_zone("Tokyo"), ends_at: taken.ends_at.in_time_zone("Tokyo"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("already booked")
    end

    it "returns 400 for a malformed form" do
      post room_bookings_path(room), params: { booking: "nope" }

      expect(response).to have_http_status(:bad_request)
    end

    it "cancels the user's own booking" do
      booking = create_booking(room:, user:)

      post booking_cancellation_path(booking)

      expect(response).to redirect_to(booking)
      expect(booking.reload).to be_cancelled
    end

    it "hides another user's booking" do
      other = create_booking(room:, user: create_user(email: "eve@example.com"))

      get booking_path(other)
      expect(response).to have_http_status(:not_found)

      post booking_cancellation_path(other)
      expect(other.reload).to be_pending
    end

    it "renders every page" do
      booking = create_booking(room:, user:)

      [root_path, bookings_path, booking_path(booking), new_room_booking_path(room)].each do |path|
        get path
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
```

### 26.8 Gaps to close before real use

- **Abandoned bookings.** A crash before the job is enqueued, or a payment nobody resolves, blocks the slot. Add a scheduled job that expires old `pending` bookings and reports old `paying` ones.
- **Refunds.** Cancelling a paid booking does not return the money. Refund it with the same claim-then-lookup steps.
- **Lost email.** A crash between confirming and enqueuing loses the message. Use an outbox (34) if that matters.
- **Changing clocks.** The form accepts a local time that does not exist, and Rails moves it (43).

## 27. Working with AI coding agents

### 27.1 Typical failures

| Failure | What it looks like | Correction | Section |
|---|---|---|---|
| Redundant defense | `return if user.nil?` after `find` | Name the guarantee, delete the check | 10 |
| Swallowed errors | `rescue => e; nil` | Rescue specific errors, or none | 8 |
| Speculative code | Unused options, base class for one subclass | Delete until required | 2 |
| Reinvention | New `slugify` beside `parameterize` | Search core, Active Support, repo | 11 |
| Service object for everything | `CreateUserService` wrapping `User.create!` | Call the model | 12 |
| Vague names | `DataManager`, `process`, `handle_data` | Name the role | 3 |
| Narrating comments | `# save the user` | Delete | 9 |
| Side effects in callbacks | `after_create :send_email` | Workflow object | 13 |
| Ignored results | `save` without checking | Branch, or `save!` | 14 |
| Lazy loading | N+1 in a serializer | `includes` | 15 |
| Outdated APIs | `enum status: {}`, `deliver_now` in requests | Check the installed version | 13 |
| Tests that mirror code | Expected values copied from output | Write cases from the requirement | 23 |
| Muted tests | `skip`, `xit`, loosened assertions | Fix the cause | 23 |
| Scope creep | Refactor, feature and upgrades in one diff | One change per diff | 24 |
| False completion | "Done" without running anything | Require command output | 28 |

Under-defense happens too: missing timeouts, unhandled error responses, and uniqueness without an index. Documentation examples usually show only the success path. The goal is checks in the right place, not fewer checks.

### 27.2 Working method

1. Give the requirement and its reason. The agent should question a spec that contradicts the domain.
2. Ask for the list of test cases first, and review that.
3. Ask for one change at a time.
4. Read every line. If you cannot explain it, do not merge it.
5. Require evidence: the commands that ran and their output.

### 27.3 Block for AGENTS.md or CLAUDE.md

```markdown
## Ruby and Rails rules

Scope
- Implement only what was asked. No extra options, layers or config.
- One kind of change per diff. Do not mix refactoring with features.
- Match the conventions of the file and repository you are editing.
- Search Ruby core, Active Support and this repo before writing a helper.

Validation
- Before adding a nil/blank/type check, name the layer that already guarantees
  the value. If one exists, do not add the check.
- Validate untrusted input once, where it enters: params, ENV, files, webhooks,
  API responses.
- Required, unique and foreign-key rules need a database constraint as well as
  a model validation.
- Use `&.` only where nil is a legitimate value.

Errors
- A failed read is not an empty result. Never return [], 0 or nil because a call failed.
- Never rescue Exception. Never leave a rescue empty. Do not turn errors into nil.
- Rescue specific classes. Catch-all handling lives in rescue_from or the job runner.
- Raise on unknown case branches.

Structure
- Controllers: load, authorize, call one domain method, respond.
- Business rules live in the model that owns the data.
- Create a workflow object only when several models or an external system are
  involved. Name it after the operation, never *Service or *Manager.
- No mail, HTTP or cross-model writes in callbacks.
- Vendor code lives behind one adapter with explicit timeouts.

Data
- No N+1 queries. No string interpolation in SQL.
- No HTTP or mail inside a transaction. Enqueue jobs after commit.
- Jobs must be safe to run twice.
- Accepted is not done. Wait for confirmation before the final state.
- Scope every query to its owner. Test with two owners.
- Migrations: reversible, one concern, no application models.

Style
- No comments that restate code. Comments explain why.
- No boolean flag arguments. Keyword arguments from three parameters up.
- Predicates end in ?. One return type per method.

Tests and completion
- Write the list of cases first: success, invalid, boundary, failure, repeat.
- Never skip, delete or weaken a failing test to get a green run.
- Do not report completion without running the specs and RuboCop. Show the output.
- If the request conflicts with the code or the domain, say so before coding.
- When reviewing, cite the rule ID (for example D2) and the line.
```

## 28. Review checklist

Let tools check formatting, style and known vulnerabilities first. Review what they cannot see.

**Giving feedback:** cite the rule ID, explain the effect, and say how strongly you mean it. "X1: this loads any user's invoice. Must fix." is useful. "I would do this differently" is not. Must rules block a merge, Should rules need an answer, and Prefer rules are suggestions.

**Purpose**
- [ ] The change does what was asked, and nothing else.
- [ ] The author can explain why it works.
- [ ] It is one kind of change.

**Correctness**
- [ ] Tests cover failures and boundaries, not only success.
- [ ] Repeated and concurrent calls are safe.
- [ ] Unknown cases raise.
- [ ] No result of `save`, `update` or `destroy` is ignored.

**Design**
- [ ] Each piece of code is in the right layer (12.1).
- [ ] No check repeats an existing guarantee (10.3).
- [ ] Every new class earns its place.
- [ ] Nothing duplicates Rails or existing code.
- [ ] Names say what things mean.

**Data**
- [ ] Constraints and indexes match the model.
- [ ] Migrations are safe during a deploy.
- [ ] No N+1, no unbounded query.
- [ ] No external call inside a transaction.

**Safety**
- [ ] Authorization is enforced through scoping or a policy.
- [ ] Input and output are allowlisted.
- [ ] No secrets or personal data in code or logs.
- [ ] External calls have timeouts and defined failure behavior.

**Done means**
- [ ] Specs, RuboCop, Brakeman and `bundler-audit` pass in CI.
- [ ] The behavior was exercised in a running application.
- [ ] Documentation and API schema are updated.
- [ ] Someone other than the author reviewed it.

**Estimates.** Give a range, not a date. With optimistic (O), nominal (N) and pessimistic (P) values, the expected duration is (O + 4N + P) / 6 and the deviation is (P − O) / 6. An estimate is not a commitment; say which one you are giving.

## 29. React and TypeScript clients

Short, because this handbook is about Ruby.

- The client improves feedback. **The server enforces the rules.**
- Parse API responses once, at the fetch layer, into typed values. Components then trust them, the same rule as section 10.
- Turn on `strict`. Avoid `any`; use `unknown` and narrow it.
- Use `?.` and `??` for values that are really optional. `||` also replaces `0` and `""`.
- Keep state close to where it is used. Reach for `useMemo` and `memo` after profiling.
- Clean up timers, listeners and requests in effects.
- Wrap major screens in error boundaries.
- Sanitize any HTML passed to `dangerouslySetInnerHTML`.
- Use semantic elements, labelled inputs, visible focus and keyboard access.
- Check bundle cost before adding a package.
- Handle money as strings or integer minor units, never floats.

---

## 30. Lessons from real applications

These mistakes were found by reviewing working Rails apps. Several had passing tests. The examples are rewritten to be general.

### 30.1 A failed read is not an empty result

If the stock service is down, `0` says "sold out". Later code then acts on a false fact.

```ruby
# Avoid
def stock_level(product)
  Warehouse.stock(product.sku)
rescue StandardError => e
  Rails.logger.error(e.message)
  0
end

# Prefer: let it raise, and let the caller decide what to show
def stock_level(product)
  Warehouse.stock(product.sku)
end
```

Return `0` or `[]` only when the source answered and had nothing.

### 30.2 Accepted is not done

A provider that accepts a refund has not paid it yet. An accepted email is not a delivered one. Keep a separate state for "sent, waiting for confirmation", and move to the final state only on confirmation.

```ruby
# Avoid: marks the money as returned because the request was accepted
response = gateway.refund(payment)
payment.refunded! if response.accepted?

# Prefer: claim before sending, so a crash or a second worker cannot refund twice
return unless payment.claim_for_refund!

response = gateway.refund(payment)
payment.record_refund_request!(response.refund_id)
# refunded! runs when the provider's webhook arrives; a rejection reopens the payment
```

### 30.3 Do not assume an API is idempotent

Teams often retry a payment or an order because "the provider removes duplicates". Some do, with a specific header. Others only store your reference for searching. Read the documentation, link it in a comment, and look the request up before sending it again (8.4, 26.4).

### 30.4 Do what the caller asked

```ruby
# Avoid: asked to refund 50, refunds the full 150
amount = payment.captured? ? payment.amount : requested_amount

# Prefer: refuse, or offer a separate method for refunding everything
raise ArgumentError, "only #{payment.amount} was paid" if requested_amount > payment.amount
```

### 30.5 A limit must not block the way out

A credit limit should stop new purchases, not repayments. A full mailbox should still allow deleting. Before applying a limit, check whether the action makes the situation better.

### 30.6 A safety net must be running

A cleanup or reconciliation class with good specs protects nothing if no schedule calls it. For each safety job, test that it is scheduled, and alert when it has not run recently.

### 30.7 Disabled means the same everywhere

When a feature is switched off, every operation must say so in the same way. If a disabled charge returns `nil` but a disabled refund returns a fake success, callers record a refund that never happened. Return an explicit `:disabled` result.

### 30.8 Authentication fails closed

```ruby
# Avoid: a missing variable turns security off
before_action :verify_token, if: -> { ENV["API_TOKEN"].present? }

# Prefer: only development and test get a default; staging and production need the variable
config.x.api_token = Rails.env.local? ? ENV.fetch("API_TOKEN", "dev-token") : ENV.fetch("API_TOKEN")
```

An account id in a header is not authentication. Anyone can send one.

### 30.9 Scope every query to its owner

```ruby
# Avoid: adds up every customer's invoices
Invoice.for_year(year).sum(:total)

# Prefer
current_account.invoices.for_year(year).sum(:total)
```

Test it with two users. A one-user test cannot find this bug.

### 30.10 Replace data inside a transaction

```ruby
def replace_prices!(rows)
  @product.transaction do
    @product.prices.destroy_all
    rows.each { |row| @product.prices.create!(row) }
  end
end
```

Without the transaction, one bad row deletes the old prices and leaves half of the new ones.

### 30.11 One implementation of each rule

When the same calculation or workflow exists in several classes, fixes reach only some of them. Before adding another, find the existing one and extend or replace it. Delete the version that nothing calls.

### 30.12 Patterns worth copying

- **Strict parsing in one place:** an object that accepts a positive whole number and raises on everything else.
- **Constraints that state the rule:** ranges, either/or columns and no overlaps, enforced by the database.
- **Login that refuses when its key is missing.**
- **Changes applied under a row lock,** with a check that they still make sense.
- **A comment that explains a dangerous choice,** such as why a payment is never retried.

---

# Part IV: Playbooks

Open a playbook when you have the problem it describes. Each one starts with the simplest option and says when to go further. The outbox, consumer and gem client code (34, 35, 38) was also run with specs.

## 31. Authorization

**Start with scoping.** Most access rules are "users see their own records", and a scoped query enforces that without extra code.

```ruby
def set_booking
  @booking = current_account.bookings.find(params.expect(:id))
end
```

**Add a policy object** when the rule depends on role or state.

```ruby
class BookingPolicy
  def initialize(user, booking)
    @user = user
    @booking = booking
  end

  def cancel?
    (@booking.user == @user || @user.manager?) && @booking.cancellable?
  end
end
```

**Add Pundit or a similar gem** when you have many policies and want scopes, helpers and missing-check detection. Do not add it for three rules.

Rules:

- Authentication says who. Authorization says whether they may. Do both on every request.
- Deny by default. A forgotten rule must block, not allow.
- Keep the record's state in the model (`cancellable?`) and the person's rights in the policy.
- Jobs, channels, exports and admin pages need the same checks as controllers.
- **Test with two users.** For each endpoint, one spec proves that user B gets 404 for user A's record.

**Multi-tenant apps:** put `account_id` on every tenant table, scope through the account, and include it in unique indexes. If a leak would be severe, add PostgreSQL row-level security as a second barrier.

## 32. Caching

Try in this order. Stop when it is fast enough.

1. Fix the query or add an index.
2. Store the result in a column (`counter_cache`, a summary table).
3. HTTP caching with `fresh_when` or `stale?`.
4. Fragment caching in views.
5. `Rails.cache.fetch`.

```ruby
def summary(account)
  Rails.cache.fetch([account, "summary", 2], expires_in: 10.minutes, race_condition_ttl: 10.seconds) do
    AccountSummary.new(account).to_h
  end
end
```

- **Put a version in the key.** The record supplies `updated_at`; the number changes when the format does. If the value depends on child records, add `touch: true` to their `belongs_to`, or the parent's `updated_at` will not move.
- Prefer keys that change to manual deletion. Forgotten deletions are the usual source of stale data.
- Cache plain data, not Active Record objects.
- Do not cache a failure as if it were a result.
- **Never decide money, permissions or stock levels from a cache.** Read the source.
- The app must work, only slower, when the cache is empty.
- A cache is not a lock or a database. For uniqueness use an index; for counters use atomic `increment`, not read then write.

## 33. Jobs in production

**Name queues by how long they may wait,** not by feature: `within_30_seconds`, `within_5_minutes`, `within_1_hour`. Then alert when a queue breaks its promise.

- Keep slow jobs away from urgent ones with separate workers.
- Solid Queue can limit overlap:

```ruby
class SyncAccountJob < ApplicationJob
  limits_concurrency to: 1, key: ->(account) { account }, duration: 5.minutes

  def perform(account)
    AccountSync.new(account).call
  end
end
```

`duration` is a safety limit, not a guarantee. If the job runs longer, a second one may start. The job must still be safe to run twice.

- **Failed jobs:** Solid Queue keeps them until someone acts. Review them daily, and alert on the count.
- **Killed jobs:** if a worker process dies, its jobs are marked failed and are not retried automatically.
- **Shutdown:** workers get about 5 seconds by default. Keep jobs short, raise `SolidQueue.shutdown_timeout`, or use resumable steps:

```ruby
class ImportRowsJob < ApplicationJob
  include ActiveJob::Continuable

  def perform(import)
    step :rows do |step|
      import.rows.find_each(start: step.cursor) do |row|
        row.import!
        step.advance! from: row.id
      end
    end

    step(:finish) { import.finish! }
  end
end
```

**Prove that safety jobs are scheduled:**

```ruby
require "rails_helper"

RSpec.describe "Recurring jobs" do
  let(:tasks) { YAML.load_file(Rails.root.join("config/recurring.yml"), aliases: true).fetch("production") }

  it "schedules every safety job" do
    expect(tasks.values.pluck("class")).to include("RelayOutboxJob")
  end

  it "refers only to jobs that exist" do
    classes = tasks.values.filter_map { |task| task["class"] }

    expect(classes.map(&:constantize)).to all(be < ActiveJob::Base)
  end
end
```

Also alert when a job has not finished recently. A spec shows that it is scheduled, not that it is running.

## 34. Events and the outbox

**Start with a method call.** If one thing must happen after another in the same app, call it or enqueue a job. Events help when several independent consumers react, or when the consumer is another system. They cost you a readable call path.

| Need | Use |
|---|---|
| Metrics or logging on something that happened | `ActiveSupport::Notifications` or `Rails.event.notify` |
| Follow-up work in this app | A job enqueued after commit |
| An event that must not be lost, or that leaves this app | Outbox |
| Full history as the source of truth | Event sourcing. Rare; most apps need only an audit table |

**The problem the outbox solves:** saving to the database and publishing to a message broker are two separate writes. A crash between them loses the event or announces something that never happened. The outbox saves the event in the same transaction and publishes it afterwards.

```ruby
class CreateOutboxEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :outbox_events do |t|
      t.string   :name,    null: false
      t.integer  :version, null: false, default: 1
      t.jsonb    :payload, null: false
      t.datetime :published_at
      t.timestamps

      t.index :id, where: "published_at IS NULL", name: "index_outbox_events_unpublished"
    end
  end
end
```

```ruby
class OutboxEvent < ApplicationRecord
  scope :unpublished, -> { where(published_at: nil).order(:id) }

  # Call inside the transaction that changes the data.
  def self.record!(name, payload, version: 1)
    create!(name:, payload:, version:)
  end

  # Delivers at least once. SKIP LOCKED lets several relays run side by side.
  def self.relay(publisher, limit: 100)
    transaction do
      unpublished.limit(limit).lock("FOR UPDATE SKIP LOCKED").each do |event|
        publisher.publish(id: event.id, name: event.name, version: event.version, payload: event.payload)
        event.update!(published_at: Time.current)
      end.size
    end
  end
end
```

```ruby
class RelayOutboxJob < ApplicationJob
  def perform
    OutboxEvent.relay(EventPublisher.new)
  end
end
```

`EventPublisher` is your adapter for the message broker or webhook. Schedule the job in `config/recurring.yml`:

```yaml
production:
  relay_outbox:
    class: RelayOutboxJob
    schedule: every minute
```

```ruby
Booking.transaction do
  booking.transition_to!("confirmed")
  OutboxEvent.record!("booking.confirmed", { booking_id: booking.id, room_id: booking.room_id })
end
```

What this does and does not promise:

- **At least once.** If publishing works and the commit fails, the event is sent again. Consumers must ignore an id they have already processed.
- **Order is not guaranteed,** even with one relay. Ids are assigned before commit, so event 5 can commit after event 6 was sent. Events for one record stay in order only if every writer locks that record first and one relay runs. Otherwise put a sequence number or cumulative values in the payload.
- **A failing event blocks the ones behind it,** and rolls back its batch, so earlier events in the batch are sent again. Alert on the age of the oldest unpublished event.
- **The table grows.** Delete published rows on a schedule.
- **Open transaction while publishing.** This is a deliberate exception to 17.2. Keep batches small and the publish timeout short.

**Event design**

- Name facts in the past tense: `booking.confirmed`, not `confirm_booking`.
- Include the data consumers need, not a whole record.
- Adding a field is safe. Renaming or removing one needs a new `version`, with both published until consumers move.
- Replaying old events must not repeat side effects such as emails or payments.

## 35. Real-time data and long-running processes

### 35.1 Consuming a stream

This applies to WebSocket feeds, message queues and device data.

**Run it in its own process,** with its own entry in the `Procfile`. A thread inside Puma is duplicated for each worker and dies with each deploy.

```ruby
# Reads one feed until asked to stop. Run it in its own process, not in Puma.
class FeedConsumer
  MAX_BACKOFF_SECONDS = 30

  def initialize(feed:, handler:, sleeper: Kernel, logger: Rails.logger)
    @feed = feed
    @handler = handler
    @sleeper = sleeper
    @logger = logger
    @stopping = false
  end

  # Safe to call from a signal handler: it only sets a flag.
  def stop
    @stopping = true
  end

  def run
    failures = 0

    until @stopping
      begin
        consume { failures = 0 }
      rescue Feed::Disconnected => e
        failures += 1
        delay = backoff_seconds(failures)
        @logger.warn("event=feed_disconnected failures=#{failures} retry_in=#{delay} error=#{e.message}")
        wait(delay)
      end
    end
  end

  private

  # Resyncs after every connect, because messages were missed while offline.
  # Feed#each_message must yield nil at a short interval when the feed is quiet,
  # so that a stop request is noticed.
  def consume
    @feed.connect
    @handler.resync

    @feed.each_message do |message|
      break if @stopping
      next if message.nil?

      @handler.call(message)
      yield
    end

    raise Feed::Disconnected, "feed ended" unless @stopping
  ensure
    @feed.close
  end

  # Sleeps in short steps, so that a stop request is not delayed by the backoff.
  def wait(seconds)
    seconds.times do
      break if @stopping

      @sleeper.sleep(1)
    end
  end

  def backoff_seconds(failures)
    [2**failures, MAX_BACKOFF_SECONDS].min
  end
end
```

`Feed` is your adapter for the vendor's socket. It raises `Feed::Disconnected` for connection errors, and `close` must be safe to call when `connect` failed.

Rules for any feed:

- **Resync after every reconnect.** Messages were missed. Fetch a snapshot, then continue.
- **Do as little as possible per message.** Parse, store the latest value, hand off slow work.
- **Limit every buffer.** For readings such as a temperature or a price, keep only the newest value. For events such as payments, never drop: save first, then process.
- **Expect duplicates and reordering.** Use ids and sequence numbers.
- **Rescue connection errors only.** A bug in the handler should stop the process, so the supervisor restarts it and you get an alert.
- **Watch for silence.** A connected feed that sends nothing at a busy time is a failure.
- Add random jitter to the backoff when many processes reconnect together.

### 35.2 Stale data

Keep the time with the value, and check it where the decision is made.

```ruby
Reading = Data.define(:value, :received_at) do
  def fresh?(max_age:, now: Time.current)
    now - received_at <= max_age
  end
end
```

```ruby
class StaleReading < StandardError; end

raise StaleReading, "reading is too old" unless reading.fresh?(max_age: 30.seconds)
```

No reading and an old reading both mean "unknown". Neither is zero.

### 35.3 Pushing to browsers

- Use Action Cable or Turbo Streams for small updates. Use polling if a few seconds of delay is fine; it is simpler.
- Authorize in `subscribed`, and `reject` unknown users.
- Broadcast after commit.
- **Treat a broadcast as a hint.** Clients miss messages, so they refetch when they reconnect.
- Limit how often you broadcast. A person cannot read 50 updates a second.

## 36. Hotwire and view components

1. Start with a normal page and form.
2. Turbo Drive makes it fast without code.
3. Add a Turbo Frame when one part of the page changes by itself.
4. Add a Turbo Stream when one action changes several parts.
5. Add Stimulus for behavior in the browser only.
6. Use React when the screen holds a lot of client state, such as an editor or a planning board.

```erb
<%# A frame around one row. Editing replaces only that row, with no JavaScript. %>
<%= turbo_frame_tag dom_id(@room) do %>
  <%= @room.name %>
  <%= link_to t(".edit"), edit_room_path(@room) %>
<% end %>
```

The edit page wraps its form in a frame with the same id. Turbo finds it and swaps it in.

- Every feature should still work as a full page load.
- Keep Stimulus controllers small and general: `clipboard`, `toggle`, not `bookings_page`.
- Use a partial until it needs logic or its own tests. Then a ViewComponent is worth it.

## 37. Growing an application

Move to the next step only when the current one hurts.

| Step | When |
|---|---|
| 1. Plain Rails folders | Default |
| 2. Namespaces by domain (`Billing::Invoice`) | Folders are hard to scan |
| 3. Each domain exposes a few public methods; others do not touch its models | Changes in one area break another |
| 4. Packwerk to enforce those limits | People keep crossing them by accident |
| 5. Engine | A part needs its own routes, tests and release |
| 6. Separate service | It needs separate scaling, deployment or a different team |

A separate service adds network failures, versioned contracts and distributed data. Being large is not a reason by itself.

**Signs of too much structure:** more service classes than models, several classes for one rule, or folders named after patterns instead of the business. Merge before you add.

## 38. Writing a gem

### 38.1 API client example

```ruby
require "json"
require "net/http"

module Acme
  class Error < StandardError; end

  # Outcome unknown. For a write, look it up before sending it again.
  class ConnectionError < Error; end

  class ResponseError < Error
    attr_reader :status, :body

    def initialize(status:, body:)
      @status = status
      @body = body
      super("Acme responded with #{status}")
    end
  end

  class Client
    DEFAULT_BASE_URL = "https://api.example.com".freeze
    CONNECTION_ERRORS = [
      Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse
    ].freeze

    def initialize(token:, base_url: DEFAULT_BASE_URL, open_timeout: 2, read_timeout: 5)
      raise ArgumentError, "token is required" if token.to_s.empty?

      @token = token
      @base_uri = URI(base_url.chomp("/"))
      @open_timeout = open_timeout
      @read_timeout = read_timeout
    end

    def order(id)
      get("/orders/#{URI.encode_uri_component(id)}")
    end

    # Keeps the token out of logs and error reports.
    def inspect
      "#<#{self.class} base_url=#{@base_uri}>"
    end

    private

    def get(path)
      request = Net::HTTP::Get.new("#{@base_uri.path}#{path}", "Authorization" => "Bearer #{@token}")
      handle(connection.request(request))
    rescue *CONNECTION_ERRORS => e
      raise ConnectionError, "#{e.class}: #{e.message}"
    end

    def connection
      Net::HTTP.new(@base_uri.host, @base_uri.port).tap do |http|
        http.use_ssl = @base_uri.scheme == "https"
        http.open_timeout = @open_timeout
        http.read_timeout = @read_timeout
        http.max_retries = 0
      end
    end

    def handle(response)
      raise ResponseError.new(status: response.code.to_i, body: response.body) unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body, symbolize_names: true)
    rescue JSON::ParserError
      raise ResponseError.new(status: response.code.to_i, body: response.body)
    end
  end
end
```

`max_retries = 0` matters. `Net::HTTP` retries idempotent requests such as `GET` by itself, so without it the caller cannot see how often a request was sent. Leave retry decisions to the caller.

### 38.2 Rules

- **Configuration on the instance,** not only global. Two accounts in one process should work.
- **Your own error classes,** with one base error. Do not leak the HTTP library's exceptions.
- **Few dependencies.** Each one can conflict with the host app. Do not depend on Rails unless it is a Rails gem.
- **No side effects on `require`:** no connections, threads or `ENV` checks.
- **Keep secrets out of `inspect`, logs and errors.**
- **Say what is thread-safe.**
- Log through an injected logger that is silent by default.

### 38.3 Releases

- Follow semantic versioning. Removing or renaming anything public is a major version.
- Deprecate first: warn in one minor release, remove in the next major.
- Keep a changelog written for users.
- Test against every Ruby version you claim, and set `required_ruby_version`.
- Turn on MFA for RubyGems and publish from CI with trusted publishing, so no API key is stored.
- Document each public method with an example.

## 39. Types

Ruby works well without static types. Add them where they pay off, not everywhere.

1. Clear names, keywords and value objects.
2. Checks at boundaries (section 10).
3. RBS signatures for the public API of a gem.
4. Sorbet or Steep for a large codebase with many contributors, starting with the core.

Types do not replace validation. Data from outside can still be wrong at runtime.

## 40. Legacy code

**Before changing code without tests:**

1. Find the smallest part you need to change.
2. Write a characterization spec that records what it does now, even if that looks wrong.
3. Make it testable with the smallest edit: extract a method or inject a collaborator.
4. Change behavior in a separate commit.

**Replacing a large class**

1. Put one new method in front of the old behavior.
2. Move callers to it.
3. Rewrite behind it, one path at a time.
4. Compare old and new results on real inputs before switching.
5. Delete the old code. The work is not finished until then.

**Deleting unused code**

1. Search for the constant, and for its name as a string in YAML, routes, jobs and views.
2. If unsure, log a warning when it is called and wait for a full business cycle, such as month end.
3. Delete it with its specs. Specs for dead code make it look alive.

For associations, Rails 8.1 can report remaining uses: `has_many :posts, deprecated: true`.

**Do not rewrite an application** because it is untidy. Fix the parts you change often. Untidy code that never changes costs little.

## 41. Testing in depth

### 41.1 Factories

- The default factory creates the smallest valid record.
- Name variations with traits: `create(:booking, :confirmed)`.
- State the values the example depends on, even if they match the default.
- Use `build` when the database is not needed.
- Avoid factories that create many associated records. They are the usual reason a suite is slow.

### 41.2 Adapter contracts

Run the same examples against every implementation, so the fake cannot drift from the real one.

```ruby
RSpec.shared_examples "a payment gateway" do
  it "returns nil for an unknown reference" do
    expect(gateway.lookup("missing")).to be_nil
  end

  it "finds a charge it made" do
    receipt = gateway.charge(reference: "test-1", amount_cents: 100)

    expect(gateway.lookup("test-1")).to eq(receipt)
  end
end
```

Run it against the fake on every build, and against the vendor's test environment on a schedule. `FakePaymentGateway` in section 26 keeps no records and would fail the first example, which is the kind of gap this finds.

### 41.3 Concurrency

- Turn off transactional tests for the example, start several threads, and check the final state (26.7).
- Clean up by hand afterwards.
- Test the rule, such as "one claim succeeds", not the timing.

### 41.4 System specs

- Cover a few journeys that would cost money if they broke.
- Find elements by label or role, as a user would.
- Wait for visible content, never for a number of seconds.

### 41.5 A slow suite

Profile with `rspec --profile`. Fix in this order: factories that create too much, system specs that could be request specs, real sleeps and network calls. Then run in parallel.

## 42. CI, deployment and upgrades

### 42.1 CI

Rails 8.1 keeps the steps in `config/ci.rb` and runs them with `bin/ci`, so your machine and the server run the same checks. Appendix E has the file and a GitHub workflow.

- Keep it under ten minutes, or people stop waiting for it.
- A red main branch comes before other work.
- Scan for committed secrets. If one gets in, **rotate it first**, then clean the history.

### 42.2 Deployment

- Release small changes often.
- Each release must work with the previous database schema and the next one (section 16).
- Turn risky features on with a flag, and remove the flag once it is settled.
- Give the load balancer a health check that does not depend on outside services. Report those separately.
- Know how to roll back before you deploy, and practise it.
- Test restoring a backup. An untested backup is a guess.

### 42.3 Upgrading Rails

1. Upgrade to the latest patch of your current version and fix every deprecation warning.
2. Update gems first, separately.
3. Move one minor version at a time.
4. Run `bin/rails app:update` and review each change.
5. Keep the old `config.load_defaults`, deploy, then turn on new defaults one by one.
6. Read the official upgrade guide for that version.

Stay on supported Ruby and Rails versions, and apply security patches promptly.

---

# Part V: Everyday features

Most apps need these. The time zone, form, email and login code here comes from the tested app in section 26 or from Rails' own generators.

## 43. Dates and time zones

**Store UTC, think in a named zone, show local time.** Rails already stores UTC.

```ruby
# Avoid: the server's zone decides what "today" means
Booking.where(starts_at: Date.today.beginning_of_day..)
Time.now + 86_400

# Prefer: the app's zone decides
Booking.where(starts_at: Time.zone.today.beginning_of_day..)
Time.current + 1.day
```

- **Decide whose time it is.** A meeting room uses the room's zone. A reminder uses the user's zone. A report uses the company's zone. Store that zone's name with the record.
- **Set the zone for a block** with `Time.use_zone(zone) { ... }`. Never assign `Time.zone` without resetting it, because threads are reused.
- **`1.day` is not `24.hours`.** When clocks change, `1.day` keeps the wall-clock time and `24.hours` does not.
- **Some local times do not exist or happen twice.** Rails moves a missing time forward without telling you.
- **For future events that people attend, also keep the local time and zone they chose.** Governments change clock rules, and the stored UTC would then be wrong.
- **Use a `date` column for dates** such as birthdays. A time at midnight moves to another day in another zone.
- Send times in APIs as ISO 8601 with an offset: `time.iso8601`.
- Test with `travel_to`, once in a zone far from yours.

## 44. Forms

```erb
<%# Avoid: no label, no errors, and a decision in the view %>
<%= form_with url: "/bookings" do |form| %>
  Start <%= form.text_field :starts_at %>
  <% if current_user.role == "admin" || current_user.role == "manager" %>
    <%= form.text_field :price %>
  <% end %>
<% end %>
```

```erb
<%# Prefer: bound to the model, labelled, and errors are announced %>
<%= form_with model: [@room, @booking] do |form| %>
  <%= render "shared/errors", record: @booking %>

  <%= form.label :starts_at %>
  <%= form.datetime_local_field :starts_at, required: true %>

  <%= form.submit %>
<% end %>
```

- **On failure, render the form again with status 422,** so the person keeps what they typed. On success, redirect.
- Browser checks such as `required` help people. The server still decides.
- **One form, several models:** use a form object with `ActiveModel::Model` when `accepts_nested_attributes_for` becomes hard to follow.

```ruby
class SignupForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :company_name, :string
  attribute :email_address, :string
  attribute :password, :string

  validates :company_name, :email_address, :password, presence: true

  # Returns true or false, like a model.
  def save
    return false if invalid?

    ActiveRecord::Base.transaction do
      company = Company.create!(name: company_name)
      company.users.create!(email_address:, password:)
    end
    true
  rescue ActiveRecord::RecordInvalid => e
    errors.merge!(e.record.errors)
    false
  end
end
```

- **Double clicks happen.** Make a second submit harmless with a unique index or a client key (17.3).
- Every field has a label. Errors say how to fix the problem, not only that there is one.

## 45. Login and accounts

### 45.1 Start with the generator

`bin/rails generate authentication` (Rails 8) gives you sessions, login limits and password reset, in code you can read. Use Devise when you need many of its extra features. Use a hosted provider when customers need single sign-on. Never write your own password hashing.

### 45.2 What the generator leaves to you

- Sign-up and email confirmation.
- **Password rules.** `has_secure_password` accepts one character. Require at least 8 characters, or 15 if there is no second factor. Allow long passphrases, and skip rules about symbols.
- Session expiry. The generated cookie is permanent, so delete old `Session` rows on a schedule.
- Two-factor login for admins.

### 45.3 Rules

- **Say the same thing for a wrong email and a wrong password.** Do the same on password reset.
- End all sessions when the password changes.
- Limit attempts on login, reset and sign-up.
- **Only redirect to your own site** after login. Never redirect to a raw URL from params.
- Ask for the password again before changing an email address, password or payout details.
- Every page needs login by default, and public pages opt out. A forgotten line then blocks instead of exposing.

### 45.4 API tokens

- Store a digest, not the token. Show the token once.
- Give each token an owner, a scope, an expiry and a last-used time, and make it easy to revoke.
- Send it in the `Authorization` header, never in the URL.

## 46. Email

```ruby
class BookingMailer < ApplicationMailer
  def confirmed(booking)
    @booking = booking
    @room = booking.room

    mail to: booking.user.email_address, subject: t(".subject", room: @room.name)
  end
end
```

- **Always `deliver_later`,** after the data is committed.
- **Send from the workflow, not from a callback.** Otherwise imports, console fixes and tests send real mail.
- Use `_url` helpers, not `_path`. An email has no current host.
- Write a text version as well as HTML.
- **A retried job can send twice.** If that matters, record that the message was sent.
- Keep receipts and password resets apart from marketing mail, and give marketing mail an unsubscribe link.
- Never put a password or a full token in the subject or in logs.
- Set up SPF, DKIM and DMARC, or your mail lands in spam.
- Add a preview class, so people can check the design without sending.

## 47. File uploads

```ruby
class Room < ApplicationRecord
  PHOTO_TYPES = %w[image/jpeg image/png image/webp].freeze

  has_one_attached :photo

  validate :photo_is_a_small_image, if: -> { photo.attached? }

  private

  def photo_is_a_small_image
    errors.add(:photo, :invalid_type) unless PHOTO_TYPES.include?(photo.content_type)
    errors.add(:photo, :too_large) if photo.blob.byte_size > 5.megabytes
  end
end
```

- **Active Storage has no size or type validation of its own.** Add it, as above, with messages in your locale file.
- **The type is a hint, not proof.** A plain text file named `photo.png` is reported as `image/png`. For images, serve a processed variant instead of the original.
- Keep files in object storage, not on the server's disk, once you have more than one server.
- **Files are often private.** Active Storage links work for anyone who has them. For private files, check access in your own controller and use short-lived links.
- Serve files that users upload from a different domain, or as downloads.
- Upload large files directly from the browser to storage.
- Process files in a job. Scan them for malware if other people will download them.
- Avoid N+1: `Room.with_attached_photo`.
- Remove uploads that were never attached, on a schedule.

## 48. Text and translations

**Put user-facing text in locale files once the app has a second language, or when many people edit the text.** In a small single-language app, plain text in views is fine. Decide once and be consistent.

```erb
<%# Avoid: other languages need another word order and other plurals %>
<%= "You have " + count.to_s + " booking" + (count == 1 ? "" : "s") %>

<%# Prefer %>
<%= t(".bookings", count:) %>
```

```yaml
en:
  bookings:
    index:
      bookings:
        one: "You have %{count} booking"
        other: "You have %{count} bookings"
```

- Use lazy keys (`t(".title")`) that follow the view's path.
- Translate whole sentences. Never join pieces.
- Format with `l(time)`, `number_to_currency` and `number_with_delimiter`.
- Keys ending in `_html` may contain HTML, and Rails still escapes the values you pass in.
- Set `config.i18n.raise_on_missing_translations = true` in development and test.
- **Store codes, not translated text:** `status: "confirmed"`, never `status: "Confirmed!"`.
- Set the language per request with `around_action` and `I18n.with_locale`.

---

# Appendices

## A. Decisions on debated points

| Topic | Decision |
|---|---|
| Business logic in Active Record | Start in the model; extract by concept (12.2) |
| Early return | Guard clauses, which are idiomatic Ruby |
| Comments | Allow comments that explain why |
| Bang methods | Only for the more surprising of a pair |
| `unless` | One simple condition, no `else` |
| Naming methods that raise | Use `!` variants and documented errors. Do not use a `try_` prefix; `try` means something else in Rails |
| Database constraints | Constraints for invariants, model for messages (10.4) |
| Unit test isolation | Real database for models, doubles at vendor boundaries |
| Status for invalid data | 400 for malformed, 422 for failed validation |
| Deleting something already gone | 204 or 404. Either is defensible; pick one per API |
| Method length | A prompt to look, not a limit |
| Defensive code | Defend at entry points, trust inside |
| Test coverage | Floor in CI, every branch for critical code |
| Duplication | Remove duplicated knowledge, not code that only looks alike |

## B. Common mistakes

| Code | Problem | Use instead |
|---|---|---|
| Ending a lookup method with `each` | `each` returns the array, so a miss returns every user and the `nil?` check never matches | `users.find { \|user\| user.name == name }` |
| `.sort(&:last_login)` | `sort` needs a two-argument block and raises `ArgumentError` | `sort_by(&:last_login)`, or `order(:last_login)` in SQL |
| `line.parse(',')` | `String#parse` does not exist | `CSV.foreach`, or `split(",")` |
| `user.role = new_role` and nothing else | Assigns the role but never saves | `user.update!(role: new_role)` |
| `return if user_exists` as a missing-user guard | Inverted: returns when the user exists | `return unless user` |
| Setting `@interest`, reading `@interest_rate` | A misspelled instance variable is `nil`, not an error | Use one name, through `attr_reader` |
| `module Math` in your app | Reopens Ruby's own `Math` | A specific name |
| `last_login: 6.months.ago` | Matches only that exact moment | `last_login: ..6.months.ago` |
| `end_date <= today` for an active trial | True when the trial has ended | `trial_ends_on >= Date.current` |
| `value.to_i` to survive `nil` | Hides bad input, and also truncates decimals | Let it raise |
| `create` then `redirect_to` | Failed saves look like success | Branch on `save` (14.3) |
| `has_one :user` on `Profile` | Puts the foreign key on the wrong side | `User has_one :profile`, `Profile belongs_to :user` |
| `@@roles` | Shared mutable state | A frozen constant |
| Patching `Array#size` | Changes every array in the process | Never patch core methods |
| Repeating model validations in a service, or `deliver_now` in a request | Duplicate rules; a slow request | 12.3 |

## C. RuboCop baseline

`.rubocop.yml`. Style cops you do not care about should be turned off, not argued about.

```yaml
plugins:
  - rubocop-performance
  - rubocop-rails
  - rubocop-rspec

AllCops:
  SuggestExtensions: false
  NewCops: enable
  TargetRubyVersion: 3.3
  TargetRailsVersion: 8.1
  Exclude:
    - "bin/**/*"
    - "db/schema.rb"
    - "vendor/**/*"

Layout/HashAlignment:
  EnforcedHashRocketStyle: table
Layout/LineLength:
  Max: 120

Metrics/MethodLength:
  Max: 15
  Exclude: ["db/migrate/**/*"]
Metrics/BlockLength:
  AllowedMethods: [describe, context, create_table, configure, draw]
Metrics/AbcSize:
  Max: 25

# Core rule C4: a save whose result is ignored must use save!
Rails/SaveBang:
  Enabled: true

Rails/SkipsModelValidations:
  Exclude: ["db/migrate/**/*", "spec/**/*"]

Style/Documentation:
  Enabled: false
Style/FrozenStringLiteralComment:
  Enabled: false
Style/StringLiterals:
  EnforcedStyle: double_quotes

RSpec/ExampleLength:
  Max: 15
RSpec/MultipleExpectations:
  Max: 3
```

## D. Smell index

Look up a smell, then read the section that covers it.

| Smell | Section |
|---|---|
| Obsolete or redundant comments, commented-out code | 9 |
| Too many arguments, flag arguments | 4 |
| Overridden safeties (skipped tests, disabled cops) | 23 |
| Duplication | 24 |
| Interface too wide | 6 |
| Dead code, unused methods, clutter | 2, 10, 40 |
| Several words for one concept | 3 |
| Feature envy | 6 |
| Misplaced responsibility, class method that should be an instance method | 6, 12 |
| Name does not say what it does | 3 |
| Author does not understand the algorithm | 2, 27 |
| Repeated conditionals instead of polymorphism | 5 |
| Magic numbers and strings | 3 |
| Unnamed or negative conditionals | 5 |
| More than one thing, mixed abstraction levels | 4 |
| Hidden call order | 4, 13 |
| Configuration buried in low-level code | 18 |
| Reaching through objects | 6 |
| Name is ambiguous, too short or hides side effects | 3 |
| Missing tests, untested boundaries, no spec for a fixed bug | 23 |

On magic numbers: name a literal when its meaning is not obvious. `24.hours` and `x * 2` do not need constants.

## E. Starter kit

Copy these files into a new app. For an existing app, follow 1.4.

### E.1 Gems

```ruby
group :development, :test do
  gem "brakeman", require: false
  gem "bundler-audit", require: false
  gem "rspec-rails"
  gem "rubocop-performance", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false
end
```

### E.2 Code style

Use `.rubocop.yml` from appendix C.

### E.3 Local checks: `config/ci.rb`

```ruby
CI.run do
  step "Setup", "bin/setup --skip-server"
  step "Style", "bundle exec rubocop"
  step "Security: code", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"
  step "Security: gems", "bin/bundler-audit"
  step "Specs", "bundle exec rspec"
end
```

Run it with `bin/ci` before you push.

### E.4 GitHub: `.github/workflows/ci.yml`

```yaml
name: CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  checks:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_PASSWORD: postgres
        ports: ["5432:5432"]
        options: >-
          --health-cmd pg_isready --health-interval 5s
          --health-timeout 5s --health-retries 10
    env:
      RAILS_ENV: test
      DATABASE_URL: postgres://postgres:postgres@localhost:5432/app_test
    steps:
      - uses: actions/checkout@v6
      - uses: ruby/setup-ruby@v1
        with:
          bundler-cache: true
      - run: bundle exec rubocop
      - run: bin/brakeman --no-pager
      - run: bin/bundler-audit
      - run: bin/rails db:test:prepare
      - run: bundle exec rspec
```

### E.5 Pull requests: `.github/pull_request_template.md`

```markdown
## What and why

## How I checked it

- [ ] Tests cover a failure and a limit, not only success (T1)
- [ ] Records load through their owner (X1)
- [ ] New rules have a database constraint where needed (D1)
- [ ] The migration works with the old and the new code (D3)
- [ ] Jobs are safe to run twice (D5)
- [ ] This is one kind of change (S5)

## Risk and how to undo it
```

For AI agents, copy the block in 27.3 into `AGENTS.md` or `CLAUDE.md`.

### E.6 RSpec and Minitest

| RSpec | Minitest |
|---|---|
| `describe Booking` | `class BookingTest < ActiveSupport::TestCase` |
| `it "expires" do` | `test "expires" do` |
| `expect(a).to eq(b)` | `assert_equal b, a` |
| `expect(x).to be_valid` | `assert_predicate x, :valid?` |
| `expect { ... }.to raise_error(E)` | `assert_raises(E) { ... }` |
| `expect { ... }.to have_enqueued_job(J)` | `assert_enqueued_with(job: J) { ... }` |
| `let(:room) { ... }` | `setup { @room = ... }` |
| `type: :request` | `ActionDispatch::IntegrationTest` |

## F. Glossary

| Term | Meaning |
|---|---|
| **Adapter** | A class that wraps an outside service, so the rest of the app never sees the vendor's details |
| **Allowlist** | A list of what is permitted. Everything else is refused |
| **Backfill** | Filling a new column for rows that already exist |
| **Boundary** | Where data enters your app: a form, an API call, a file, a setting |
| **Constraint** | A rule the database enforces on every row, whatever wrote it |
| **Dead code** | Code that never runs or can never matter |
| **Exclusion constraint** | A PostgreSQL rule that two rows may not overlap, such as two bookings for one room |
| **Fail closed** | When something is missing or broken, refuse. The opposite is to let everyone in |
| **Flaky test** | A test that sometimes passes and sometimes fails with the same code |
| **Idempotent** | Doing it twice has the same effect as doing it once |
| **Invariant** | Something that must always be true, such as "the end is after the start" |
| **N+1** | One query for a list, then one more for each item |
| **Outbox** | A table of events saved with your data and sent afterwards, so none are lost |
| **Race** | A bug that appears only when two things happen at the same time |
| **Row lock** | Makes others wait until you finish changing a row |
| **State machine** | A list of states and the allowed moves between them |
| **Transaction** | A group of writes that all succeed or all fail |
| **Workflow object** | A small class that runs one business operation across several models or systems |

## G. Keeping this handbook useful

- **Size limit.** Section 2 stays at about two pages. A new core rule replaces or joins an old one.
- **Entry test.** Add a rule only if it prevents a real bug or ends an argument that keeps coming back.
- **Disagreement.** Discuss a rule in a pull request to this file, not in someone else's code review.
- **Upkeep.** Name one owner. Review it at each Rails minor release and delete what nobody uses.

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-30 | First general edition |

## H. Credits

Many rules here are well known, and these books shaped the wording and choices. The advice is paraphrased, and the Rails parts also rest on the Rails and Solid Queue documentation and common practice.

- Robert C. Martin, *Clean Code* and *The Clean Coder*
- Carleton DiLeo, *Clean Ruby*
- Akshat Paul, Peter Philips, Dániel Szabó and Cheyne Wallace, *The Ruby Workshop*
- Petri Silen, *Clean Code Principles and Patterns, Python Edition*
- Héla Ben Khalfallah, *Crafting Clean Code with JavaScript and React*
