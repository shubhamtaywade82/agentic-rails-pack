# AGENTS.md — Guardrails for AI Coding Agents

**Stack: Ruby / Rails.** Read this before writing any code. Rules marked **[VERIFY]** require checking the codebase before you write a line.

**Sources** (cited in brackets): the four clean-code books — [Martin] Clean Code / Clean Coder · [DiLeo] Clean Ruby · [Silen] Clean Code Principles and Patterns · [BK] Ben Khalfallah — and the five Ruby/Rails guides — [HB] handbook · [PP] design patterns · [PG] PostgreSQL · [PR] production · [AR] architecture. Full book evidence: research docs 1–4 in `download/`.

---

## 0. Meta rules — before writing anything

- **Write only the code the task requires.** No speculative features, options, flags or "future-proofing". [DiLeo; HB S1]
- **One kind of change per diff.** Never mix feature + refactor + dependency bumps. [Silen §5.12; HB S5]
- **Don't code from a spec you don't understand.** If the requirement is ambiguous or contradicts the domain, say so before coding. ["the worst kind of unprofessional behavior to simply code from a spec without understanding why" — Clean Coder; HB 27.3]
- **[VERIFY] Read before writing:** the surrounding code, `db/schema.rb`, existing helpers/concerns/services, routes. Search Ruby core, Active Support and this repo before writing any helper. [Silen §3.8; HB §11]
- **A new dependency is a stop-and-ask**, never a silent addition. [BK; HB 18.3]
- **Match the file's existing conventions** — don't import a new house style mid-file. [Martin G24; HB 1.5]
- **Delete, don't comment out.** Git remembers. [Martin C5; HB §9]

## 1. Validate once, at the trust boundary

Rails is one pipeline: **params → `params.expect` → attribute casting → model validations → DB constraints → raising methods.** Each layer trusts the previous one.

- **[VERIFY] Before adding ANY nil/blank/format/type/uniqueness check: name the layer that already guarantees the value.** If a validation, a schema constraint (`NOT NULL`, unique index, FK, `CHECK`) or a raising method already guarantees it — do not add the check. [Silen §7.4.14; DiLeo p.75; Martin G9; HB 10.3]
- **`find`, `find_by!`, `create!`, `save!`, `update!` raise on failure.** No boolean re-check after a bang method; no rescue-then-check. [HB 10.2]
- **Uniqueness under concurrency:** unique index + `rescue ActiveRecord::RecordNotUnique` (or `create_or_find_by!`) — never `exists?`-then-create. [HB 10.4; PG 6.3]
- **Required, unique and foreign-key rules get a database constraint as well as the model validation** — the validation gives the person a message, the constraint holds when two requests race. [HB D1/D2; PG §2]
- **Genuinely untrusted input** (params at the edge, ENV, files, webhooks, API responses): validate once where it enters — one guard clause — then the rest of the code trusts it. [DiLeo; HB §10]
- **Use `&.` only where `nil` is a legitimate value.** [HB 10.6]
- **Never convert an exception into `nil`, `[]` or `0`.** A failed read is not an empty result. [HB 30.1; Martin Ch.7]

## 2. Rails conventions — don't restate the framework

- **Don't re-declare generated defaults:** explicit `id` primary keys, hand-written `created_at` handling, `foreign_key:` where convention infers it, `validates :user, presence: true` on `belongs_to`, custom `table_name` without reason. [HB §11]
- **Don't reinvent framework machinery:** CSRF, sessions, password hashing (`has_secure_password`, the authentication generator), pagination, serializers. [Silen §3.8; HB §11]
- **[VERIFY] Before creating any Manager/Utils/Service class:** does a framework slot exist (model, job, mailer, concern, scope) or an existing helper already do this? `Manager`/`Utils` names are the grab-bag smell — name the actual responsibility. [DiLeo; HB 12.3]
- **Skinny controllers:** load, authorize, call one domain method, respond. ["putting business rule methods in [Active Records] creates a hybrid… the worst of both worlds" — Martin, naming Active Record; HB 12.2]
- **Workflow objects only when several models or an external system are involved.** Name after the operation (`BookingPayment`), never `*Service`/`*Manager`; don't wrap a single `Model.create!`. One public method. [HB 12.3]
- **No mail, HTTP or cross-model writes in callbacks.** `normalizes` over `before_validation`. [HB 13.3]
- **PRG:** `render` (422) on failed validation, `redirect_to` on success.

## 3. Naming

- Name the meaning, not the value. No filler (`Manager`, `Info`, `Data`, `Utils`), no conjunctions (`and` in a name = two jobs), no type prefixes (`str_name`), no numbers encoding values (`gst_18_rate`). [DiLeo; HB §3; Martin]
- Ruby conventions: `?` on predicates, `!` only on the surprising variant of a pair (`save`/`save!`), verbs on methods, no `get_`/`set_`. [HB §3]
- One word per concept, project-wide. [Martin G11]
- If you must read the implementation to know what a name means, rename it. [Martin G20]

## 4. Comments

- A comment says **why** (provider quirk, external constraint, dangerous choice) — never what. Delete narration, journals, banners, `# end` markers, commented-out code. [Martin Ch.4; HB §9]
- A comment explaining a bad name → rename. A comment labelling a block → extract a well-named method. [Silen §5.4; Martin Ch.4]

## 5. Methods

- **One job, one abstraction level.** Look twice above ~10 lines; split when there are comment-labelled sections or nesting deeper than two. [Martin Ch.3; HB 4.1]
- **Guard clauses first** — but each guard must be a real decision, not redundant defense. [HB 4.4]
- **No boolean flag arguments that select behavior** — write two methods. [Martin G15; HB 4.2]
- Keyword arguments from three parameters up; group values that travel together into a value object (`Data.define`). [HB 4.2]
- One return type per method; never `nil` where a collection is expected. [HB 4.3]
- No magic numbers or magic strings. [Martin G25]

## 6. Classes & OOP

- One reason to change per class. If the class is complete and nothing is about to change — leave it alone. [HB 6.1; Martin Ch.10]
- Composition over inheritance, ≤3 levels. Concerns are capabilities you can name (`Archivable`), never `UserMethods`/`UserMoreMethods`. [HB 6.8, 13.6; DiLeo]
- Tell, don't ask; no Demeter chains (`order.customer.address.city` → `order.shipping_city`). [Silen §4.14; HB 6.7]
- Private by default; prefer `attr_reader` over `attr_accessor`. [HB 6.4]
- Value objects (`Data.define`) when a primitive carries rules — money, date ranges, percentages. Never `Float` for money. [HB 6.5]
- **No abstract base class for a single implementation; no interfaces.** Duck typing already provides them. [HB 6.9]
- No metaprogramming (`define_method`, `method_missing`) where a plain method works; never pass user input to `send`, `constantize`, `eval` or `instance_variable_set`. [HB §7]

## 7. Design patterns — only for a real problem

- **No pattern unless two real cases exist now. Say which.** Try in this order: method → hash with `fetch` → block/lambda → class. [PP §2, 14.2]
- Use what Ruby and Rails already provide: `Enumerable`, `Data`, `SimpleDelegator`, Active Job, `ActiveSupport::Notifications`, scopes, `enum`. [PP 14.2]
- **No Singleton with changeable state.** Pass dependencies in as keyword arguments. [PP 5.5]
- **Wrap every outside service in one adapter** with our names, our errors, explicit timeouts. [PP 6.1; HB 18.1]
- Name classes after their job, never after a pattern (`Shipping`, not `ShippingStrategyFactory`). [PP §2]
- **Unknown keys, types and states must raise** — `HASH.fetch`, not a fall-through default. [PP §3; HB §5]
- Refactoring to a pattern: write specs for current behavior first, delete the old code in the same piece of work. [PP 9.2]

## 8. Error handling

- Never `rescue Exception`; never an empty rescue; rescue the most specific class. Catch-alls live in `rescue_from` or the job runner only. [HB 8.2]
- Raise when the caller cannot continue or the state should be impossible; return a failure only when it is an ordinary outcome the caller branches on. [HB 8.1]
- **Raise on unhandled `case`/enum branches** so a new value fails loudly. [Silen §4.5.2; HB §5]
- Each component: a base error class, specific errors inherit from it. [HB 8.3]
- **Retry only when safe.** A timeout means the outcome is unknown — look the request up before sending again; never blindly re-send money. Bound attempts, backoff with jitter. [HB 8.4; D6]
- Returning `nil` is a last resort — raise, or a Null Object when "nothing" has real behavior. [Martin "Don't Return Null"; HB 6.6]

## 9. Database — PostgreSQL + Active Record

- **Two layers are not duplication:** required → `null: false`, uniqueness → unique index, references → foreign key, invariants → `CHECK`. The model produces the message; the database holds the rule under races. [PG §2, 4.3; HB 10.4]
- Tests run on PostgreSQL, never SQLite. [PG §21]
- Index every foreign key. Composite index order: equality columns first, then range/sort. **Show `EXPLAIN (ANALYZE, BUFFERS)` before and after adding an index** — never claim "faster" without numbers. [PG §9, 22.2]
- No queries inside loops, views or serializers — `preload`/`includes`; query count must not grow with rows. [HB 15.1; PG 5.2]
- Never interpolate input into SQL; allow-list sort columns. [HB 15.3; PG 5.7]
- Read-then-write needs an atomic update, a row lock or a unique index. Lock in id order. [HB §19; PG 11.6]
- **No HTTP, mail or sleeps inside a transaction.** Use `save!`/`create!`/`update!`. Don't rescue database errors inside a transaction — one failed statement spoils it. [HB 17.2; PG 10.3]
- **Migrations:** reversible, one concern, concurrent indexes (`algorithm: :concurrently` + `disable_ddl_transaction!`), foreign keys `validate: false` then validate, a lock timeout, no application models inside, no data backfills. Never rename or change a column type in one step. Every step works with the code already running. [HB §16; PG §12]
- Change many rows in batches from a repeatable job. Cursor paging, not `offset`, for large lists. [PG 13; PR 22.2]

## 10. Jobs and idempotency

- **Assume every job runs at least twice.** Make the second run harmless. [HB 17.1]
- Pass ids, not large payloads. Jobs stay thin: one domain call plus retry policy. [HB 17.1]
- `enqueue_after_transaction_commit = true` in `ApplicationJob`. [HB 17.2]
- Idempotency by operation: insert → unique index on the external key; state change → transition table + row lock; external call → idempotency key + lookup before retry; upsert → `unique_by`. [HB 17.3]
- **Accepted is not done:** keep a "sending" state; the final state only on confirmation. [HB 30.2]
- `retry_on` named transient errors with an attempt limit; `discard_on ActiveJob::DeserializationError` when the record is gone. [HB 17.1]

## 11. Production

- **Never run commands against production.** Write the command and say what it does; a person runs it. [PR 22.2]
- Open, read and write timeouts on every HTTP call. [PR 22.2; HB 18.1]
- `find_each`, `pluck`, paging — never load a whole table. [PR 22.2]
- No growing state in constants, class variables or class-level instance variables. [PR 22.2; HB §19]
- Don't swallow errors — `Rails.error.handle` with a named error class, or report and raise. [PR 22.2]
- Log `event=name key=value`; no tokens, passwords, emails or full params in logs. [PR 22.2; HB §21]
- Data repairs: a class with `dry_run: true` as default, batches, saved old values, and a spec. [PR §17, 22.2]
- Debugging: state the evidence first, then the cause. Mark a guess as a guess. [PR 22.2]

## 12. Architecture (when the app has module boundaries)

- Before a feature that stores money or state or calls another system, write down: invariants, owning module, transition table, failure table. Ask about anything undecided. [AR 16.2]
- Other modules only through `app/public`; pass ids and plain values. One module writes each table. No associations or callbacks across modules. [AR §7]
- No HTTP call inside a transaction; a timeout means "unknown" — look up before retrying. [AR §2]
- Do not add to `package_todo.yml` to get a green build; don't raise the ratchet baseline. [AR 16.2]
- Published API responses only gain fields — anything else is a new version. [AR §11]
- Moving code and changing behavior go in separate pull requests. [AR 14.1]

## 13. Tests

- **List the cases first** — success, invalid input, boundary, failure, repeat — and review the list before writing code. Tests written afterwards tend to confirm whatever the code does, bugs included. [HB 23.2; Silen §6.1]
- Test failures and limits, not only success: empty/one/many, nil/blank/whitespace/very long, zero/negative/max/one-past, rounding, duplicate delivery, two at once, timeout before and after the remote side acted. [HB 23.3; Martin T1/T5/T6]
- Request specs, not controller specs. Model specs use the real database — mocked Active Record tests nothing. [HB 23.1]
- Mock your own adapter, never the vendor's client; don't over-mock — mocked collaborators hide the type and order bugs only integration catches. [HB 23.5; Silen §5.6.6]
- **Never skip, delete or weaken a failing test to get a green build.** [HB 23.6; Martin G4]
- Constraints: save with `validate: false` and expect the database error. Races: real threads with real commits (`use_transactional_tests = false`). [PG 21.2]
- **Two users:** one spec proves user B gets 404 for user A's record. [HB §31]

## 14. Process — before claiming done

- **Walk the diff line by line**, asking "what error can this line produce?" Any unhandled one gets handled. [Silen §5.9]
- **Explain the algorithm in plain words.** If you can't, you got it green by plugging in ifs and flags — you're not done. ["You must know that the solution is correct" — Martin G21]
- **Check the diff against the task:** anything in it that wasn't asked for — config edits, unrelated files, renames, dependency changes — remove it or flag it. [Silen §5.12]
- **After green, run the post-green pass (§15):** execute the new code with realistic data, delete the redundant lines the checklist catches, and re-verify the behavior is unchanged.
- **Verify framework APIs against the installed Rails version.** An agent's default is stale idioms (`enum status: {}`, `deliver_now`). [HB 27.1]
- **Do not report completion without running the specs and RuboCop. Show the output.** [HB 27.3]
- Done means: specs/RuboCop/Brakeman pass in CI, the behavior was exercised in a running application, migrations actually run, no unapproved new deps, docs and API schema updated. [HB §28; Silen §11.2]

## 15. Post-green pass — verify, then clean

Green is not done. After the specs pass — and before claiming completion — run this pass, in this order:

1. **Execute the code with realistic data.** A real request, console or script against the real database, with production-shaped rows: long values, unicode, boundary numbers, empty and many rows. Green specs are not execution — code can be "about 95% correct, but it did not work". [Silen §11.2]
2. **Pin the behavior before touching anything.** The output you just observed — response shape, final state, enqueued jobs and mail — is the contract. If no spec already pins it, write the characterization spec now, before deleting. [HB 24.1; PP 9.2; AR 14.6]
3. **Walk the delete table against your own diff.** Every match: delete it, run the specs, continue — one deletion at a time, tests in between. [HB 24.1: make one small change, run the tests, commit]
4. **Re-run the same realistic data.** The end result must still be exactly what the task asked for and what the pre-cleanup run produced: same response, same rows, same state, same side effects. Any difference means you changed behavior — revert that deletion. [HB 24.1: refactoring changes structure, never behavior]
5. **Scope discipline.** This pass covers the code this task wrote. Pre-existing code gets the same treatment only in a separate refactor diff — never mixed into a feature diff. [HB S5; AR 14.1]

**A guard at the trust boundary is not unnecessary defense — it stays** (§1). The table targets checks that duplicate a guarantee some layer already provides.

| If you wrote... | Action |
|---|---|
| A nil/blank/format check already guaranteed by a validation or constraint | Delete it |
| An `exists?` before a create | Unique index + rescue |
| A boolean check after a bang method | Delete it |
| A rescue returning `[]`/`0`/`nil` | Fix the failure path |
| A `case`/hash lookup with a fall-through default | Make it raise |
| Code not required by the task | Remove it |
| A base class or interface with one implementation | Delete it |
| A `*Service`/`*Manager` wrapper around one call | Call the model |
| A test that mirrors your implementation | Rewrite it from the spec |
| Commented-out code or narrating comments | Delete it |
| An `attr_accessor` used only by your own new code | Shrink to reader or none |

### Verification channels — tools that make the pass observable

The pass above needs execution, observation and introspection. These channels turn each into a tool call instead of a discipline — they enforce nothing by themselves, the rules stay the rules. Where none is installed, the pass still runs by hand. Tier them; do not enable all at once (context is a budget):

- **Always on — the harness** (`ask-ruby-harness-mcp`, dev only): `read_model` / `schema_graph` put validations, constraints and associations in context before any §1 [VERIFY] judgment; `run_tests` returns structured failures for steps 3–4 — cite the tool output, not prose; `query_database` (SELECT-only by design) serves step 1's realistic data and step 4's before/after rows. `run_command` is escalation: human approval first, never the default.
- **On demand — the console** (`ruby-console-mcp`): step 1 execution and multi-step investigation with persistent state. It executes immediately with no confirmation step — keep `--sandbox` in the console command unless a write is intended, and never point it at production.
- **On demand — the debugger** (`debug-mcp`): §11's evidence-before-cause — breakpoint, trigger the request, evaluate, with captured SQL and enqueued jobs as evidence rather than a guess. Dev only: the debug socket has no authentication; bind to `127.0.0.1` or a Unix socket, never a shared network.
- **Task-scoped — the gems pair** (`@ruby-mcp/gems-mcp` + `rubygems_mcp`), during dependency or upgrade work only: the former edits the manifest but cannot run `bundle install`, so the lockfile diff reaches the human — §0's stop-and-ask enforced structurally, not behaviorally; the latter supplies changelogs and Ruby maintenance status for §14's version checks.
- **Retired — `rails-mcp-server`:** archived upstream ("read-only and kept for history"); no fixes will ship. The harness covers its introspection — do not adopt it.

A completion claim that cites no channel output is prose, not evidence. [§14]

---

*Condensed from: the four-book clean-code research (docs 1–4 in `download/`) and the five uploaded Ruby/Rails guides — handbook, design patterns, PostgreSQL, production, architecture (each guide's own "Working with AI agents" section: HB 27.3, PP 14.2, PG 22.2, PR 22.2, AR 16.2).*
