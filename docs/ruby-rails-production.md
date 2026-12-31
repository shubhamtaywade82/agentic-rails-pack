# Running Ruby and Rails in Production

What to do when a live application is slow, stuck, growing, or wrong, and what to set up beforehand so that you can find out why.

**Defaults:** Ruby 3.3+, Rails 8.1, Puma, PostgreSQL 16 or later, Solid Queue, Linux. This is a companion to three other files. "Handbook 33" means section 33 of `ruby-rails-handbook.md`, "Patterns 8.4" means `ruby-rails-design-patterns.md`, and "PostgreSQL 19.2" means `ruby-rails-postgresql.md`.

## Contents

1. [How to use this](#1-how-to-use-this)
2. [The core rules](#2-the-core-rules)
3. [The first ten minutes](#3-the-first-ten-minutes)
4. [Find your symptom](#4-find-your-symptom)
5. [Set this up before you need it](#5-set-this-up-before-you-need-it)
6. [Slow requests](#6-slow-requests)
7. [The site does not answer, but the CPU is quiet](#7-the-site-does-not-answer-but-the-cpu-is-quiet)
8. [The CPU is at 100%](#8-the-cpu-is-at-100)
9. [Memory grows](#9-memory-grows)
10. [Errors suddenly rise](#10-errors-suddenly-rise)
11. [Deploys, rollbacks and migrations](#11-deploys-rollbacks-and-migrations)
12. [Jobs are late, stuck or failing](#12-jobs-are-late-stuck-or-failing)
13. [No database connection](#13-no-database-connection)
14. [An outside service is slow or down](#14-an-outside-service-is-slow-or-down)
15. [Cache problems](#15-cache-problems)
16. [The server itself](#16-the-server-itself)
17. [Data is wrong](#17-data-is-wrong)
18. [Working in production safely](#18-working-in-production-safely)
19. [Backups and restoring](#19-backups-and-restoring)
20. [A leaked secret or a break-in](#20-a-leaked-secret-or-a-break-in)
21. [Before and after](#21-before-and-after)
22. [Reviewing, and working with AI agents](#22-reviewing-and-working-with-ai-agents)

**Appendices:** [A. Commands on one page](#a-commands-on-one-page) · [B. If you use something else](#b-if-you-use-something-else) · [C. Glossary](#c-glossary) · [D. Upkeep and credits](#d-upkeep-and-credits)

---

## 1. How to use this

**Something is broken right now?** Go to section 3, then find your symptom in section 4.

**Nothing is broken?** Read sections 2 and 5, then work through the checklist in 21.1. Most of the time lost in an incident is lost because something in section 5 was missing.

Each symptom section has the same four parts: **Check** (what to look at), **Stop the damage** (what to do now), **Find the cause**, and **Prevent it**.

**About the code.** The Ruby classes ran on Rails 8.1.4.1, Puma 8.2.1 and Solid Queue 1.7.2, and have specs. These failures were caused on purpose in a small app, and the output shown is from those runs: all threads busy, an empty connection pool, a memory leak, a busy CPU, a killed job worker, a stop during a request and during a job, a silent HTTP service, and a half-finished migration. Commands for Docker, Kubernetes, `rbspy`, `openssl`, disk space and database restores were **not** run here. Try them on staging first.

**Replace the names.** `/app` is your application folder, `<pid>` is a process number, and the thresholds are starting points to adjust.

---

## 2. The core rules

1. **Stop the damage first, find the cause second.** Users need the site back, not an explanation.
2. **Ask "what changed?"** first: a deploy, a migration, a setting, a data import, a traffic peak, an outside service.
3. **If a recent deploy fits the time, roll back.** Do not debug a release while users wait.
4. **Save evidence before you restart.** A thread dump takes seconds, and a restart destroys it.
5. **Change one thing at a time,** and write down when you did it.
6. **Everything that waits needs a limit:** queries, locks, HTTP calls, pool checkouts, jobs.
7. **A bigger pool, more threads or more retries often make an overload worse.** Find what is slow first.
8. **Never repair data without a dry run, a backup of the old values, and a second person.**
9. **An alert must mean that someone has to act.** Delete the others.
10. **A backup you have not restored is only a hope.**

---

## 3. The first ten minutes

| Minute | Do |
|---|---|
| 0 | **Say it out loud:** "Checkout is failing, I am looking." Name one person who leads. |
| 1 | **How bad?** Who is affected, since when, is money or data at risk? |
| 2 | **What changed?** Look at the last deploy, migration, setting and scheduled job near the start time. |
| 3 | **A likely change?** Roll it back (section 11), or switch the feature off (5.6). |
| 4 | **No likely change?** Look at four numbers: error rate, response time, busy threads, database connections. |
| 5 | **Go to the matching symptom** in section 4. |
| 10 | **Tell people** what is known, what you are doing, and when you will write again. |

**If data is being damaged,** stop the writer now. Pause the queue, switch the feature off, or stop the process. An hour offline costs less than a week of repairs.

**Two people, two jobs.** One person fixes, and another writes messages and notes. If you are alone, post short updates at fixed times.

**Keep a timeline** as you go, with real times. You will not remember it tomorrow:

```text
10:02 alert: error rate 12%
10:04 deploy 4f2a91c went out at 09:58
10:06 rolled back to 88b1d03
10:09 error rate back to 0.1%
```

**If you are stuck for 15 minutes, call someone.** Nobody complains about being called too early.

---

## 4. Find your symptom

| You see | Most likely | Go to |
|---|---|---|
| One page is slow | A query, or many queries | 6 |
| Every page is slow | Database, an outside service, or busy threads | 6, 7 |
| Requests time out, but the CPU is quiet | All threads are waiting for something | 7 |
| The CPU is at 100% | A Ruby loop, a huge page, or a regular expression | 8 |
| Memory grows until the process is killed | Loading too much at once, or a leak | 9 |
| Errors began at a deploy | The release, a missing setting, or a migration | 10, 11 |
| `UndefinedColumn`, `UndefinedTable` | Code and schema do not match | 11.3 |
| A deploy hangs on a migration | It is waiting for a lock | 11.3 |
| Emails or other jobs arrive late | A full queue, or dead workers | 12 |
| A job ran twice | It was stopped and started again | 12.3 |
| `ConnectionTimeoutError` | Connections held too long | 13 |
| `Net::ReadTimeout`, `Net::OpenTimeout` | An outside service is slow or down | 14 |
| Slow after a cache was emptied | Everybody rebuilds the same value | 15 |
| "No space left", certificate errors | The server | 16 |
| Totals or statuses are wrong | A bug that wrote bad data | 17 |
| A key or password has leaked | | 20 |

---

## 5. Set this up before you need it

### 5.1 One log line for each request

Rails writes several lines for a request. During an incident you want one line that you can search, sort and count.

```ruby
# One line for each request, with the numbers you need during an incident.
module RequestLog
  def self.subscribe(logger: Rails.logger)
    ActiveSupport::Notifications.subscribe("process_action.action_controller") do |event|
      fields = request_fields(event.payload).merge(cost_fields(event)).compact
      logger.info("event=request #{fields.map { |key, value| "#{key}=#{value}" }.join(' ')}")
    end
  end

  def self.request_fields(payload)
    {
      method: payload[:method],
      path: payload[:path].to_s.split("?").first, # the query string can hold secrets
      action: "#{payload[:controller]}##{payload[:action]}",
      status: payload[:status] || 500,
      error: payload[:exception]&.first,
      request_id: payload[:request]&.request_id
    }
  end

  def self.cost_fields(event)
    {
      ms: event.duration.round,
      db_ms: event.payload[:db_runtime].to_f.round,
      queries: event.payload[:queries_count].to_i,
      allocations: event.allocations
    }
  end
end
```

```ruby
# config/initializers/request_log.rb
Rails.application.config.after_initialize { RequestLog.subscribe }
```

```text
event=request method=GET path=/nplus action=T#nplus status=200 request_id=4db3127e ms=8 db_ms=2 queries=20 allocations=2702
```

Now each question has a quick answer:

| Question | Look at |
|---|---|
| Which action is slow? | Group by `action`, 95th percentile of `ms` |
| Is it the database? | `db_ms` close to `ms` |
| Is it an N+1? | High `queries` |
| Is it Ruby or an outside call? | High `ms`, low `db_ms` |
| Is it creating too many objects? | High `allocations` |
| What happened to this user? | Search for the `request_id` |

- **Leave the query string out.** Password-reset links and tokens end up there. Rails' own "Started GET" line does include it, filtered only for the names in `config.filter_parameters`. Here a parameter called `token` was logged in full, because that small app had no filter list. New Rails apps come with one. Check yours.
- **Keep `config.log_tags = [:request_id]`,** pass the id to jobs and outgoing calls, and show it on the error page so that support can ask for it.
- What to log and at which level: Handbook 21.

### 5.2 One place for every error

`Rails.error` sends errors to every subscriber you add. Most error services register themselves. This is what a subscriber looks like:

```ruby
# Sends every error, handled or not, to one place. Replace the logger with your error service.
class ErrorLog
  def initialize(logger: Rails.logger)
    @logger = logger
  end

  def report(error, handled:, severity:, context:, source: nil)
    @logger.error(
      "event=error class=#{error.class} handled=#{handled} severity=#{severity} source=#{source} " \
      "message=#{error.message.truncate(200).inspect} context=#{context.except(:controller, :job).inspect} " \
      "at=#{error.backtrace&.first}"
    )
  end
end
```

```ruby
Rails.error.subscribe(ErrorLog.new)
```

| Method | The error | Use it for |
|---|---|---|
| `Rails.error.handle { }` | Reported, then swallowed | Extras that may fail, with `fallback:` |
| `Rails.error.record { }` | Reported, then raised again | Adding context to a failure |
| `Rails.error.report(e)` | Reported | Inside your own `rescue` |
| `Rails.error.unexpected("...")` | Raised in development and test, reported in production | "This should never happen" |

```ruby
recommendations = Rails.error.handle(Faraday::Error, fallback: -> { [] }) { client.recommendations_for(user) }
```

- **Name the error class.** Without one, `handle` swallows every `StandardError`, including your own typos.
- **Set who and where once:** `Rails.error.set_context(user_id: Current.user&.id)` in a `before_action`. Send ids, not names or emails.
- **`rescue_from` hides errors.** Rails reports only what nobody rescued. If you rescue and render a page, report it yourself.

### 5.3 Two health checks

| | Question | On failure | Checks |
|---|---|---|---|
| **Live** | Is this process running? | Restart it | Nothing else. Rails' own `/up` |
| **Ready** | Can it serve users? | Send no traffic for now | The database |

```ruby
class ReadyCheck
  # Can this process do its job? Only checks things that every request needs.
  def self.call
    ApplicationRecord.with_connection { |connection| connection.select_value("SELECT 1") }
    true
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.warn("event=not_ready error=#{e.class}")
    false
  end
end
```

- **Never put the database in the live check.** If the database is down for a minute, every process is restarted, and the restarts hit the database as it comes back.
- **Do not check payment or email services in either.** Their failure would take your whole site offline.
- **If every process fails "ready" at once,** some load balancers answer with a bare error page. Decide if that is better than your own error page.
- **Both checks need a free thread.** In the test, a check that does nothing got no answer within 2 seconds while all threads were busy. So a failed live check can mean "overloaded", and restarting an overloaded server makes it worse. Allow several failures in a row before a restart.

### 5.4 The numbers to collect

Send these to your metrics service every 10 to 30 seconds:

```ruby
# What one process holds right now. Works in web and job processes.
module ProcessStats
  def self.call
    pool = ActiveRecord::Base.connection_pool.stat

    { db_pool: pool[:size], db_busy: pool[:busy], db_waiting: pool[:waiting], memory_mb: }
  end

  # Linux only.
  def self.memory_mb = File.read("/proc/self/status")[/VmRSS:\s+(\d+)/, 1].to_i / 1024
end
```

Puma's thread numbers exist only in its main process. If you ask inside a worker, you get `nil`, so collect them from `config/puma.rb`:

```ruby
# Thread use for each Puma worker. Only Puma's main process knows these numbers.
module PumaStats
  def self.lines(stats = Puma.stats_hash)
    workers = stats[:worker_status]&.map { |worker| [worker[:index], worker[:last_status]] } || [[0, stats]]

    workers.map do |index, status|
      "event=puma worker=#{index} threads=#{status[:max_threads]} " \
        "busy=#{status[:busy_threads]} waiting=#{status[:backlog]}"
    end
  end

  def self.log_every(seconds, out: $stdout)
    Thread.new do
      loop do
        sleep seconds
        lines.each { |line| out.puts(line) }
      rescue StandardError => e
        out.puts("event=puma_stats_failed error=#{e.class}")
      end
    end
  end
end
```

```ruby
# config/puma.rb
require_relative "../lib/puma_stats"
after_booted { PumaStats.log_every(15) }
```

```text
event=puma worker=0 threads=3 busy=3 waiting=0
event=puma worker=1 threads=3 busy=6 waiting=3
```

**`busy` counts waiting requests too,** so 6 busy with 3 threads means that 3 are working and 3 are waiting.

And one place, such as a job every minute, reports the queues:

```ruby
module QueueHealth
  # Waiting time matters more than the number of jobs: it is what people feel.
  def self.call(now: Time.current)
    waiting = SolidQueue::ReadyExecution.group(:queue_name)

    {
      waiting: waiting.count,
      oldest_seconds: waiting.minimum(:created_at).transform_values { |time| (now - time).round },
      failed: SolidQueue::FailedExecution.count,
      running: SolidQueue::ClaimedExecution.count,
      overdue: SolidQueue::ScheduledExecution.where(scheduled_at: ...(now - 1.minute)).count,
      workers: SolidQueue::Process.where(kind: "Worker", last_heartbeat_at: (now - 2.minutes)..).count
    }
  end
end
```

### 5.5 Alerts

| Wake someone up | Look at it tomorrow |
|---|---|
| Error rate above 2% for 5 minutes | A new kind of error |
| 95th percentile response time above 2 s for 10 minutes | One page became slower |
| Requests waiting for a thread for 5 minutes | Busy threads often above 70% |
| Oldest job waits longer than its queue promises | Failed jobs above 0 |
| No worker has sent a heartbeat for 5 minutes | Memory higher each day |
| Disk above 90% | Disk above 70%, certificate ends in 21 days |
| No payments in an hour that normally has some | Backup older than 24 hours |

- **Alert on what users feel,** not on every cause. High CPU with fast pages is not an emergency.
- **Watch for silence.** An alert on errors says nothing when the traffic, the scheduler or the worker has stopped. Watch that good things still happen.
- **Check from outside too.** A monitor on your own server dies with the server.
- **Each alert links to a section of this file** or to your own notes. Database alerts: PostgreSQL 19.4.

### 5.6 Limits and switches

**Every wait has a limit, and inner limits are shorter than outer ones:**

```text
browser or load balancer 30 s  >  statement_timeout 15 s  >  HTTP call 5 s  >  lock_timeout, pool checkout 5 s or less
```

If the outer limit is shorter, the user has already left while your server keeps working for nobody. Database limits: PostgreSQL 15.2. HTTP limits: section 14.

**Puma does not limit how long a request may take.** Its worker timeout only notices a process that is completely stuck. `rack-timeout` can stop a long request, but it raises an error at any line, even halfway through a change. Use it as a last net, set well above your other limits, and restart the process after it fires.

**A switch turns a feature off without a deploy:**

```ruby
class KillSwitch < ApplicationRecord
  # Rows exist only for things that are switched off, so a missing row means "on".
  def self.off?(name)
    Rails.cache.fetch(["kill_switch", name], expires_in: 10.seconds) { exists?(name:) }
  end

  def self.turn_off!(name, reason:)
    find_or_create_by!(name:) { |switch| switch.reason = reason }
  end

  def self.turn_on!(name) = where(name:).delete_all
end
```

```ruby
unless KillSwitch.off?("recommendations")
  @recommendations = Recommendations.for(user)
end
```

- Put a switch on everything that is **new, heavy, or depends on someone else**.
- The cache delays a change by up to 10 seconds. In exchange, the check costs no query.
- This one lives in the database, so it cannot help when the database is down. Keep an environment variable for those cases.
- Test the "off" side. A switch nobody has tried may not work.

---

## 6. Slow requests

**Check.** Is it one action or all of them? Did it start at a certain time? Then compare `ms` with `db_ms`:

| Pattern | Meaning | Next |
|---|---|---|
| `db_ms` is most of `ms`, few queries | One slow query | PostgreSQL 19.1 |
| Many queries, each fast | N+1 | PostgreSQL 5.2 |
| `db_ms` low, `allocations` high | Too many objects in Ruby | 8 |
| `db_ms` low, `allocations` low | Waiting for something outside | 14 |
| `ms` is fine but users wait | Waiting for a free thread | 7 |
| All of it is fine | Network, browser, images, JavaScript | The browser's tools |

The fifth row is easy to miss. **Rails starts its clock when a thread picks up the request.** Time spent waiting before that is not in your Rails log. Compare with the time at the load balancer.

**Stop the damage.** Switch off the slow part, show fewer rows, or cache the result for a minute. If a query plan suddenly changed, run `ANALYZE` on the table.

**Find the cause.** Take one slow `request_id` and read everything it logged. Reproduce it with data of production size: a page that is fast with 50 rows tells you nothing about 500,000.

**Prevent it.** Add a query-count spec for important pages (Handbook 23), and keep paging limits on every list.

---

## 7. The site does not answer, but the CPU is quiet

All threads are waiting: for the database, a lock, or an outside service.

**Check.** `waiting` above 0 in the Puma line, for minutes. Then ask Puma what every thread is doing. On Linux this does not stop the process:

```bash
kill -PWR <pid>      # with several workers, use a worker's pid, not the main one
```

Puma prints the stack of each thread to its output. The lines are very long, so keep only your own code:

```bash
grep '\[" ' puma.log | tr ',' '\n' | grep -oE '/app/(app|lib)/[^"]+' | sort | uniq -c | sort -rn
```

In the test, three stuck threads all pointed to the same line:

```text
3 /home/claude/ops/app/boot.rb:21:in `sleep'
3 /home/claude/ops/app/boot.rb:21:in `slow'
```

**Take two or three dumps, a few seconds apart.** A line that stays is the problem. A line that appears once is just normal work.

**No thread dump possible?** Look at the database: PostgreSQL 19.2 lists what runs and who blocks whom.

| Threads are waiting in | Cause | Now |
|---|---|---|
| `net/http`, `openssl`, your gateway | A slow outside service | Switch it off (14) |
| `exec_params`, `pg` | A slow or blocked query | Cancel the blocker (PostgreSQL 19.2) |
| `connection_pool` | The pool is empty | 13 |
| `Mutex`, `Monitor` | A lock in Ruby code | Restart, then fix the code |
| Nothing, all idle | Requests do not arrive | Load balancer, DNS, certificate (16) |

**Stop the damage.** Save a dump, then restart **a few processes at a time**. If the cause is still there, the new ones fill up within minutes, so remove the cause first when you can.

**Do not simply add threads.** More threads give a slow database more to do. They help only when the threads wait for an outside service that can take more requests.

**Prevent it.** Limits on every wait (5.6). Move outside calls into jobs. Give a slow, less important part its own processes.

---

## 8. The CPU is at 100%

**Check.** Which process, and which thread?

```bash
top -H -p <pid>
```

In one Ruby process, only one thread runs Ruby code at a time. So **one thread in a loop slows every request in that process.**

**Find the cause.** While it is happening, a few thread dumps (section 7) usually show the line. `rbspy top --pid <pid>` shows it live, and it needs no change to your app.

If you can repeat it, measure it with the `stackprof` gem:

```ruby
report = StackProf.run(mode: :wall, raw: true) { InvoicePdf.new(invoice).render }
StackProf::Report.new(report).print_text(false, 10)
```

```text
     TOTAL    (pct)     SAMPLES    (pct)     FRAME
       147  (99.3%)          40  (27.0%)     T#busy_loop
        36  (24.3%)          36  (24.3%)     Math.sqrt
```

**TOTAL** includes everything the method calls. **SAMPLES** is the method itself. Look down from the top TOTAL for the first method that you wrote. Use `mode: :wall` for "why is it slow" and `mode: :cpu` for "why is the CPU busy".

| Common cause | Fix |
|---|---|
| `include?` or `find` on an array inside a loop | `Set`, `index_by` (Handbook 25) |
| Building thousands of records to add numbers | Let SQL do it |
| Rendering a huge list or JSON | Paging |
| A regular expression on long user input | `Regexp.timeout`, limit the length |
| Parsing a large file in a request | A job, in pieces |
| Garbage collection | Create fewer objects (section 9) |

**Stop the damage.** Switch off the feature, or block the one client that causes it.

**Prevent it.** Rails sets `Regexp.timeout` to 1 second with the defaults of 8.0 and later. Check that yours is not empty: `Regexp.timeout` in a console.

---

## 9. Memory grows

**Check the shape of the line first:**

| Shape | Meaning |
|---|---|
| Rises after start, then stays flat | Normal. Ruby keeps memory for later use |
| Jumps at certain moments | One request or job loads too much |
| Rises steadily, never flat | A leak |
| Killed with signal 9 (exit code 137) | The system ran out of memory |

**A jump is much more common than a leak.** Ruby rarely gives memory back, so one big request leaves the process large until it restarts.

**Stop the damage.** Restart the processes one after another. A regular restart is an acceptable plaster while you look, not a cure. Do not run more Puma workers than the memory allows: count each at its size after a day, not at start.

**Find a jump.** Look for the request with the highest `allocations`, or the job that ran at that time:

| Avoid | Prefer |
|---|---|
| `Order.all.each` | `Order.find_each` |
| `Order.all.map(&:email)` | `Order.pluck(:email)` |
| `File.read(big_file)` | `File.foreach`, `CSV.foreach` |
| Building a whole export in one string | Write it to a file in pieces |

**Find a leak.** Usually it is something that lives as long as the process and only grows: a constant, a class-level `@cache`, a class variable, or a subscriber added on every request.

```ruby
require "objspace"

# Counts live objects by the line that created them. Compare two snapshots to find what grows.
module HeapSnapshot
  def self.start = ObjectSpace.trace_object_allocations_start

  def self.take
    GC.start
    counts = Hash.new(0)
    ObjectSpace.each_object do |object|
      file = ObjectSpace.allocation_sourcefile(object)
      counts["#{file}:#{ObjectSpace.allocation_sourceline(object)} #{object.class}"] += 1 if file
    end
    counts
  end

  def self.growth(before, after, limit: 10)
    after.map { |place, count| [place, count - before.fetch(place, 0)] }
         .select { |_place, grown| grown.positive? }
         .max_by(limit) { |_place, grown| grown }
  end
end
```

```ruby
HeapSnapshot.start
before = HeapSnapshot.take
500.times { get_the_suspect_page }
HeapSnapshot.growth(before, HeapSnapshot.take)
# => [["exp.rb:2 String", 5001], ...]     the test added 5,000 strings on that line
```

**Run it on staging, or on one process without traffic.** Recording where objects are created makes everything slower and needs memory itself. For a single piece of code, `MemoryProfiler.report { ... }.pretty_print` from the `memory_profiler` gem is easier: look at **retained**, not at allocated.

**Objects do not grow, but memory does?** Then it is outside Ruby's objects. Try these in order: `MALLOC_ARENA_MAX=2`, or `jemalloc` (the Dockerfile made by new Rails apps already includes it), then update gems with C code, such as image and XML libraries.

```ruby
# Avoid: grows for ever, and each process has its own copy
class Rates
  def self.for(date) = (@rates ||= {})[date] ||= fetch(date)
end

# Prefer: has a limit and an end
class Rates
  def self.for(date) = Rails.cache.fetch(["rates", date], expires_in: 1.day) { fetch(date) }
end
```

**Prevent it.** Set a memory limit for the container, and alert at 80% of it.

---

## 10. Errors suddenly rise

**Check.**

1. **One error or many different ones?** Many at once point to something shared: database, cache, a setting.
2. **When did it start?** Put deploys on the same graph.
3. **Who sees it?** Everyone, one customer, one browser, one server?
4. **The first error, not the loudest.** Later errors are often results of the first.

| Error | Usual cause |
|---|---|
| `NoMethodError ... for nil` | Data your code did not expect. Which record? |
| `KeyError` from `ENV.fetch` | A setting is missing in this environment |
| `UndefinedColumn` | Migration not run, or a column dropped too early (11.3) |
| `ActiveRecord::Deadlocked` | Two paths lock in a different order (PostgreSQL 11.3) |
| `InvalidAuthenticityToken` | Pages cached with a form, or changed cookie settings |
| `ActiveJob::DeserializationError` | The record was deleted before the job ran |
| `NameError` only in production | Code that is loaded differently: run `bin/rails zeitwerk:check` in CI |

**Only one server?** Take it out of the load balancer, keep it running, and look at it in peace.

**Stop the damage.** Roll back, or switch the feature off.

**Find the cause.** Read the message, then the first line of the stack that is in **your** code, then the record it was about. Write a failing spec from that record before you fix it (Handbook 23).

**Prevent it.** Deal with new errors in the same week. When 40 known errors are ignored, nobody sees number 41.

---

## 11. Deploys, rollbacks and migrations

### 11.1 A safe deploy

1. CI is green, and the change is small.
2. The migration works with the **old** code, because both run together for a while.
3. You know how to undo it, and have written it down.
4. You watch errors and response time for 15 minutes afterwards.
5. You do not deploy just before you go home.

**For riskier changes,** send 5% of the traffic to the new version first, or put it behind a switch.

### 11.2 Rolling back

**Roll back the code, not the database.** Going back should mean starting the previous release again, and should take a few minutes. Practise it.

| The release contains | Can you just roll back? |
|---|---|
| Only code | Yes |
| A new table or nullable column | Yes. Leave it there |
| A new required column | Not safely. Old code does not fill it in |
| A dropped or renamed column | No. The old code needs it. This is why you do it in steps |
| Changed data | Old code must understand the new data. Check first |
| Jobs with new arguments | Old workers will fail on them. Pause the queue first |
| New cache content | Change the key's version, or clear only those keys |

**Do not run `db:rollback` in a hurry.** It runs `down`, and `down` on an "add column" deletes the column with everything users have entered since.

**Roll forward** when the fix is small, obvious and tested, or when rolling back would lose data.

### 11.3 A migration fails or hangs

**It hangs.** It waits for a lock, and every query behind it waits too, so the whole site can stop (PostgreSQL 12.1). **Cancel the migration now.** Find the blocker later. Then run it again with a short `lock_timeout`.

**It fails.** What is left behind depends on one line:

| The migration | After a failure |
|---|---|
| Normal | Nothing changed. Everything was in one transaction |
| `disable_ddl_transaction!` | **The steps before the error stay** |

This was tested with two `add_column` steps and a mistake in the second:

```text
-- add_column(:half, :a, :text)
-- add_column(:half, :b, :nope_type)
NoMethodError
columns after failure: ["id", "a"]
```

A normal migration with the same mistake left only `id`. The version is not recorded, so the next run starts again and stops at "column already exists". So:

- Do **one thing** in a migration that uses `disable_ddl_transaction!`, and add `if_not_exists: true`.
- After a failed concurrent index, drop the invalid one before you try again (PostgreSQL 12.3).
- Check the real schema before you fix anything: `\d table_name` in `psql`.
- Never edit `schema_migrations` by hand, unless you have compared the schema and a second person agrees.

**`UndefinedColumn` after a deploy.** Either the migration did not run (`bin/rails db:migrate:status`), or a column was dropped while old code still used it. Add the column back to stop the errors, then remove it in steps: `ignored_columns` in one release, the drop in the next (PostgreSQL 12.4).

### 11.4 Stopping a process

On a deploy, the platform sends `TERM`, waits, then sends `KILL`.

| | On `TERM` | Tested |
|---|---|---|
| **Puma** | Takes no new requests, finishes the current ones | A 3-second request finished normally, a new one was refused |
| **Solid Queue** | Waits 5 seconds, then stops | A 30-second job was stopped and put back in the queue |

- **Your platform must wait longer than your longest request.** Docker waits 10 seconds by default, and Kubernetes 30.
- **Puma waits for ever by default.** The platform's `KILL` is the real limit, unless you set `force_shutdown_after`.
- **The load balancer must stop sending first.** On Kubernetes, a short `preStop` sleep covers the gap. Otherwise some users see errors at every deploy.
- **Your process must receive the signal.** Start it with `exec` in shell scripts. Otherwise the shell gets `TERM`, and your app gets only `KILL`.

---

## 12. Jobs are late, stuck or failing

### 12.1 Check

Run `QueueHealth.call` (5.4) in a console:

| You see | Meaning | Do |
|---|---|---|
| `workers: 0` | No worker is running | Start one. Read its last log lines |
| Old jobs waiting, `running` at the maximum | Workers are busy | What are they running? Add workers, or pause the slow kind |
| Old jobs waiting, `running` low | Wrong queue name, a paused queue, or a concurrency limit | Compare with `config/queue.yml` |
| `overdue` above 0 | The dispatcher is not running | Start it |
| `failed` rising | A bug or an outside service | 12.2 |
| Nothing waiting, nothing done | The scheduler or the code that adds jobs has stopped | Check `config/recurring.yml` |

**`workers` can be wrong for a few minutes.** It counts recent heartbeats. After every process was killed at once, the count still said 2 workers. The code above ignores heartbeats older than 2 minutes. Solid Queue itself waits 5 minutes before it calls a process dead.

**What is running now, and since when?**

```ruby
SolidQueue::ClaimedExecution.includes(:job).order(:created_at).limit(20).map do |claimed|
  [claimed.job.class_name, claimed.job_id, claimed.created_at]
end
```

### 12.2 Stop the damage, then repair

```ruby
SolidQueue::Queue.find_by_name("default").pause     # new jobs wait, running ones finish
SolidQueue::Queue.find_by_name("default").resume

failed = SolidQueue::FailedExecution.joins(:job).where(solid_queue_jobs: { class_name: "SyncJob" })
failed.count
failed.first.message
failed.find_each(&:retry)
```

- **Before you retry many jobs,** ask three questions. Is the cause fixed? Can the job run twice safely? Is it still wanted? Nobody needs yesterday's "your table is ready" message.
- **Retry one, look at the result, then 10, then the rest.**
- **One job that always fails must not block others.** Limit attempts with `retry_on ..., attempts: 5`, and use growing waits.
- **`discard`** removes a failed job for good. Save its arguments first.

### 12.3 A job ran twice, or never finished

This is normal, and your code must allow for it. The tests showed:

| What happened | Solid Queue did |
|---|---|
| `TERM` during a 30-second job | Stopped it after 5 seconds and put it back. **It then started again from the beginning** |
| One worker process was killed | Marked the job failed: `ProcessExitError` |
| The whole server was lost (simulated with an old heartbeat) | It stayed "running" until another Solid Queue process noticed, after 5 minutes or more. Then failed: `ProcessPrunedError` |

**A failed job of the last two kinds does not run again by itself.** Someone, or a job of yours, has to retry it. An out-of-memory kill looks like this too: if `ProcessExitError` appears, look at memory (section 9).

**Prevent it.** Jobs that are safe to repeat (Handbook 17). Long jobs in steps with `ActiveJob::Continuable` (Handbook 33). Queues named after how long they may wait, with an alert for each.

---

## 13. No database connection

| Message | Where the limit is |
|---|---|
| `could not obtain a connection from the pool` | In your process: all its connections are in use |
| `too many clients already` | In PostgreSQL: too many processes in total |
| `could not connect to server`, `connection refused` | The database is down or cannot be reached |

In the test, a pool of 1 served 3 requests that each held the connection for 5 seconds. One succeeded, and two failed after the 2-second limit:

```text
status=500 ms=2001 db_ms=0 queries=0 error=ActiveRecord::ConnectionTimeoutError
```

**`db_ms=0` next to this error** means the request never reached the database. The database may be perfectly healthy.

**Check.** `db_waiting` above 0. Is the pool at least as large as the number of threads? Do you start threads of your own? What do the threads do while they hold a connection (section 7)?

**Stop the damage.** Restart the affected processes. For `too many clients`, stop something less important, such as extra job workers or open consoles.

**Find the cause.** Usually an outside call or slow Ruby code runs inside a transaction:

```ruby
# Avoid: one connection is held for as long as the payment service takes
Order.transaction do
  order.update!(status: "paying")
  gateway.charge(order)
end

# Prefer
order.update!(status: "paying")
result = gateway.charge(order)
order.update!(status: result.success? ? "paid" : "failed")
```

If the process stops between those steps, the order stays "paying". Handle that with an idempotency key and a job that checks old ones (Handbook 17 and 26).

**Prevent it.** Count connections as in PostgreSQL 15.1, including the time when old and new releases run together.

---

## 14. An outside service is slow or down

**Slow is worse than down.** An error comes back at once. A slow answer holds a thread, and soon all of them.

**Check your real limits.** Ruby's `Net::HTTP` waits 60 seconds by default, **and tries again once** for requests such as `GET`. With a service that never answers, tested:

```text
{:read_timeout=>1}                      Net::ReadTimeout after 2.0s
{:read_timeout=>1, :max_retries=>0}     Net::ReadTimeout after 1.0s
```

So a forgotten setting can hold a thread for two minutes.

```ruby
Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                open_timeout: 2, read_timeout: 5, write_timeout: 5, max_retries: 0) do |http|
  http.get(uri.request_uri)
end
```

**`read_timeout` is the wait for each piece, not for the whole answer.** A service that sends one byte every 4 seconds never reaches a limit of 5.

**Stop the damage.** Switch the feature off. Show the page without it. Put the work in a job for later.

**Do not retry harder.** If 3 parts of your system each try 3 times, one click becomes 27 requests to a service that is already struggling. Retry in **one** place, with growing and slightly random waits, and stop after a few. Rules: Handbook 8.4. To stop calling for a while after repeated failures: Patterns 8.4.

**When it comes back,** the waiting jobs all start at once. Let them out slowly, or it goes down again.

**Prevent it.** For each service, write down what your app does without it:

| Service | Without it |
|---|---|
| Recommendations | Show nothing |
| Email | Keep in the queue, send later |
| Exchange rates | Use yesterday's, and say so |
| Payment | Say clearly that payment is not possible now. Never guess the result |

---

## 15. Cache problems

| You see | Cause | Now |
|---|---|---|
| The database is overloaded after a cache restart or clear | Every request rebuilds everything | Let traffic back in slowly |
| Short, regular peaks | A popular key ends, and many requests rebuild it together | `race_condition_ttl` |
| Someone sees another person's data | The key does not include the user | **Switch it off at once.** Section 20 |
| Old data stays | The key does not change with the data | Change the key's version |

```ruby
Rails.cache.fetch("front_page", expires_in: 5.minutes, race_condition_ttl: 10.seconds) { build_front_page }
```

- **Do not run `Rails.cache.clear` in production to fix one value.** Delete that key. A full clear can cause the first problem in the table, and it may also remove rate limits and switches that live there.
- **Can your app start with an empty cache under full traffic?** If not, the cache is not an extra. It is a part you cannot lose, so treat it like a database.
- Rails' Redis cache treats a lost connection as "not in the cache" instead of raising. The site keeps working, but the database gets all the load.
- How to choose keys and expiry: Handbook 32.

---

## 16. The server itself

| Problem | Check | Now | Prevent |
|---|---|---|---|
| **Disk full** | `df -h`, then `du -xh / \| sort -h \| tail` | Delete old logs and temporary files. **Never touch PostgreSQL's own files** | Log to standard output, limit log size, alert at 70% |
| Disk full, but no large files | `df -i`, `lsof +L1` | Out of file entries, or a deleted file is still open: restart that process | Rotate logs properly |
| **Certificate expired** | `openssl s_client -connect host:443 -servername host \| openssl x509 -noout -dates` | Renew, reload the web server | Alert 21 days before |
| **DNS** | `dig host` | Go back to the old record. It takes up to its TTL | Lower the TTL a day before a move |
| **Clock is wrong** | `timedatectl` | Turn time sync on | Signed requests and logins fail when clocks differ |
| Out of memory | `dmesg -T \| grep -i kill` | Section 9 | Limits and alerts |
| Too many open files | `ls /proc/<pid>/fd \| wc -l` | Restart | Close files and connections with blocks |

**A full database disk** stops all writes. Add space first. Then look for replication slots that nobody uses (PostgreSQL 19.2).

---

## 17. Data is wrong

**Stop the damage first.** Stop the code that writes bad data before you repair anything. Otherwise you repair for ever.

**Then find out four things:** which rows, since when, what the right value is, and what has already been sent on (invoices, emails, other systems).

**Repair with a class, not with a line typed into a console:**

```ruby
# A data repair that shows what it would do, does it in batches, and keeps the old values.
class RepairNegativeTotals
  def initialize(dry_run: true, batch: 500)
    @dry_run = dry_run
    @batch = batch
  end

  def call
    changed = 0
    broken.in_batches(of: @batch) do |rows|
      changed += @dry_run ? rows.count : fix(rows)
    end
    Rails.logger.info("event=repair name=negative_totals dry_run=#{@dry_run} rows=#{changed}")
    changed
  end

  private

  def broken = Invoice.where(total_cents: ...0)

  def fix(rows)
    Invoice.transaction do
      locked = rows.order(:id).lock.to_a
      next 0 if locked.empty?

      RepairLog.insert_all!(locked.map { |row| { record_id: row.id, old_value: row.total_cents.to_s } })
      Invoice.where(id: locked.map(&:id)).update_all("total_cents = -total_cents")
    end
  end
end
```

| Step | Why |
|---|---|
| Write down the rule for "wrong" as a query | You can count before and after |
| Run without changes first, compare the count with what you expect | A wrong condition shows itself here |
| Save the old values | You can undo it |
| Lock and change in batches | The site keeps working |
| Run it again at the end | The result must be 0 |
| Review it like any other code | It is the most dangerous code this week |

- **This example is for a rule that a repaired row no longer matches.** So running it twice does no harm. "Add 100 to every balance" has no such rule: record which rows are finished, or a second run adds 100 again.
- `update_all` and `insert_all!` skip validations and callbacks. Here that is intended. Decide it each time.
- **Then add the missing rule** to the database, such as a `CHECK` constraint (PostgreSQL 4.3), so that it cannot happen again.

---

## 18. Working in production safely

**Before you open a console, ask if a log, a metric or a read-only copy can answer the question.**

- **Make production look different:** a red prompt with the environment name. Rails shows the name in the prompt. Do not remove it.
- **Look first, with a user who can only read.** `bin/rails console --sandbox` undoes database changes when you leave, but it holds a transaction open the whole time and locks what you change. It does **not** undo emails, HTTP calls or cache changes. It is not a safe place for heavy work.
- **Count before you change:** `scope.count`, then `scope.limit(5)`, then the change.
- **Set a limit** for your own queries: `SET statement_timeout = '10s'`.
- **Never load a whole table:** no `Order.all.to_a`, and no `Order.all` as the last line, because the console prints it.
- **Work with a second person** for anything that writes. One types, one reads.
- **Write down what you ran.** Paste it into the timeline or ticket.
- **Never test with real customers.** Use a test account that belongs to you.
- **Do not copy production data to a laptop.** If you need it, remove personal data first.

**If you do something three times in a console, build it:** an admin page or a task, with a record of who did it.

---

## 19. Backups and restoring

Two numbers to agree on with the business:

| Question | Example | Decides |
|---|---|---|
| How much work may we lose? | 5 minutes | Continuous archiving, not a nightly dump |
| How long may we be offline? | 1 hour | Whether you need a standby |

- **A replica is not a backup.** A wrong `DELETE` reaches it in less than a second.
- **Keep one copy elsewhere,** in another account, where the app's own keys cannot delete it.
- **Back up more than the database:** uploaded files, and the encryption keys. An encrypted backup without its key is lost. Keep the key separate from the backup.
- **Restore every three months, to a new server, with a clock running.** Check that the app starts, count the rows in important tables, and look at the newest record. Write down how long it took.

**Someone deleted data:**

1. Stop what is deleting, and write down the exact time.
2. **Do not restore over the live database.** You would lose everything since.
3. Restore a copy, as it was one minute before, next to the live one.
4. Copy the missing rows back, with a class as in section 17.

---

## 20. A leaked secret or a break-in

**A secret that was in a commit, a log or a chat has leaked,** even if you delete it. Deleting the commit is not enough.

1. **Make a new key and switch to it.**
2. **Turn the old one off.** Until then you have changed nothing.
3. **Look at how it was used:** the provider's log since the day of the leak.
4. **Look for more** in the same place.

| Secret | What a change does |
|---|---|
| API key | Often two can work at once: add the new one, deploy, remove the old one |
| Database password | Make a second user, switch, then remove the first |
| `secret_key_base` | Everyone is logged out and signed links stop working, unless you rotate in steps |
| `RAILS_MASTER_KEY` | Every secret in that credentials file has leaked too. Change them all |
| Active Record encryption key | Add the new key at the **end** of the list. Rails encrypts with the last key and reads with all of them. Then save old records again, so they use the new key. Deterministic encryption cannot rotate keys |

**If you think someone is inside:** save logs and a disk copy **before** you rebuild, stop access, and call whoever is responsible for security and law. Many places have short legal deadlines for reporting leaks of personal data. Decide who that person is now, not then. How to build safely: Handbook 20.

---

## 21. Before and after

### 21.1 Are you ready?

- [ ] One log line for each request, with an id, and without secrets (5.1)
- [ ] Errors reach one place, with user id and release (5.2)
- [ ] Live and ready checks are separate (5.3)
- [ ] Busy threads, pool, memory and queue age are on one page, with deploys marked (5.4)
- [ ] Each alert needs an action and says which (5.5)
- [ ] A check from outside your own network
- [ ] Limits on queries, locks, pool, and every HTTP call (5.6, 14)
- [ ] Switches for risky features, tested in the "off" position (5.6)
- [ ] Rollback takes less than 10 minutes, and was tried this quarter (11.2)
- [ ] The platform waits longer than your longest request (11.4)
- [ ] Jobs are safe to run twice (12.3)
- [ ] A restore was tried this quarter, and its time is known (19)
- [ ] Two people can do all of this, and know where the passwords are

**Practise once a quarter.** Stop a worker, block the payment service, or fill the queue on staging. Give the problem to someone who does not know the cause.

### 21.2 After an incident

Write it within two days, while people remember:

```markdown
# Checkout failed for 11 minutes, 12 March

**Effect:** 340 customers saw an error. 0 orders lost. 41 payments were late.
**Timeline:** 09:58 deploy, 10:02 alert, 10:06 rollback, 10:09 normal.
**Cause:** The release read a column that the migration had not yet added on the replica.
**What helped:** The alert came after 4 minutes. The rollback was practised.
**What did not:** Nobody knew who should tell support.
**Actions:**
- [ ] Wait for replicas before the deploy continues. Asha, 19 March
- [ ] Add support to the alert channel. Ben, 14 March
```

- **Ask what made the mistake easy, not who made it.** "Ben should be careful" fixes nothing. If people are blamed, the next one hides it.
- **Few actions, each with a name and a date.** Two that are done are worth more than ten that are not.
- **Prefer a fix that needs no memory:** a constraint, a CI check or a limit, not "remember to".
- **Ask three questions:** how could we notice sooner, stop it faster, and make it impossible?

---

## 22. Reviewing, and working with AI agents

### 22.1 Review checklist

- [ ] What happens if this is slow, fails, or runs twice?
- [ ] Every outside call has a limit, and is not inside a transaction
- [ ] Every list and loop has a limit on size
- [ ] Nothing grows for ever in a constant, class variable or `@cache` on a class
- [ ] The migration works with the code that is running now
- [ ] The release can be rolled back. If not, the description says so
- [ ] New settings exist in every environment, and the app stops at boot if one is missing
- [ ] Errors are not swallowed. A `rescue` reports or raises
- [ ] No secrets or personal data in logs
- [ ] We will notice if this stops working

### 22.2 Block for AGENTS.md or CLAUDE.md

```markdown
## Production rules

- Never run commands against production. Write the command and say what it does. A person runs it.
- Set open, read and write timeouts on every HTTP call. No HTTP calls inside a transaction.
- Jobs must be safe to run twice and must survive being stopped at any line.
- Use find_each, pluck or paging. Never load a whole table.
- No growing state in constants, class variables or class-level instance variables.
- Migrations must work with the code already running. One step only with disable_ddl_transaction!.
- Do not swallow errors. Use Rails.error.handle with a named class, or report and raise.
- Log event=name key=value. No tokens, passwords, emails or full params.
- Data repairs: a class with dry_run: true as default, batches, saved old values, and a spec.
- When you debug: state the evidence first, then the cause. Mark a guess as a guess.
```

**Giving an agent an incident:** paste the log lines, the time, the last deploy and the thread dump. Remove personal data and secrets first. Ask for possible causes **and the check that would prove each one wrong**.

---

## A. Commands on one page

| I want to | Command |
|---|---|
| See what each Puma thread does | `kill -PWR <pid>` (Linux) |
| Stop Puma or Solid Queue politely | `kill -TERM <pid>` |
| Busy threads in a process | `top -H -p <pid>` |
| Live Ruby profile | `rbspy top --pid <pid>` |
| State of the migrations | `bin/rails db:migrate:status` |
| Check that all code loads | `bin/rails zeitwerk:check` |
| Pool of this process | `ActiveRecord::Base.connection_pool.stat` |
| Queues | `QueueHealth.call` |
| Pause a queue | `SolidQueue::Queue.find_by_name("name").pause` |
| Running queries and blockers | PostgreSQL 19.2 |
| Everything about one request | `grep <request_id>` in the logs |
| Test an address with times | `curl -s -o /dev/null -w "%{http_code} %{time_total}\n" URL` |

**`kill -9` is the last choice.** Nothing is finished or cleaned up, and jobs are marked failed.

## B. If you use something else

| Instead of | Differences to know |
|---|---|
| **Sidekiq** | Jobs live in Redis. A killed process can lose the job it was running, unless you use the paid reliable fetch. Watch queue latency and the retry and dead sets |
| **Heroku, Render, Fly and similar** | You cannot always send signals. Log thread dumps from inside the app. The router has its own time limit |
| **Kubernetes** | "Live" and "ready" are `livenessProbe` and `readinessProbe`. Exit code 137 usually means the memory limit |
| **AWS Lambda or many small processes** | Connections run out first: use PgBouncer (PostgreSQL 15.3) |
| **Puma with one process** | All the numbers come from that process, and one busy loop affects everybody |

## C. Glossary

| Term | Meaning |
|---|---|
| **95th percentile (p95)** | 95 of 100 requests are faster than this |
| **Backlog** | Requests that wait for a free thread |
| **Dry run** | Shows what would happen and changes nothing |
| **Heartbeat** | A regular sign that a process is alive |
| **Idempotent** | Running it twice gives the same result as once |
| **Leak** | Memory that is kept but never used again |
| **Pool** | The connections one process keeps ready |
| **Retained** | Objects that are still there after the code has finished |
| **Roll back / roll forward** | Return to the last release / fix with a new one |
| **Runbook** | Written steps for a known problem |
| **Stampede** | Many requests rebuilding the same cached value |
| **Thread dump** | A list of what every thread is doing right now |

## D. Upkeep and credits

- Review this at each Rails minor release, and when you change Puma, the job system or the platform.
- **After every incident, ask if this file helped.** If a step was missing or wrong, change it that week.
- Add your own names: dashboards, people to call, the rollback command. A general guide becomes a runbook only then.

| Version | Date | Change |
|---|---|---|
| 1.0 | 2026-12-30 | First edition |

**Credits.** Written from the official Rails 8.1 guides on error reporting, instrumentation, debugging and tuning, from the behavior of Puma and Solid Queue, and from failures caused on purpose in a test app. The text and code are original to this document.
