# Rails application evaluation lane

`bin/rails-app-eval` grades coding-agent changes against a real, bootable Rails 8.1 API application,
not against a plain Ruby model. It is the execution model `rails_application` described in
`benchmarks/rails/fixtures.yml`.

- `fixture/` is the baseline application: sqlite, API-only, a Projects/Tasks domain with a show
  endpoint and a tasks index. It holds no secrets; `config/master.key` and encrypted credentials are not included.
- `tickets/T1.yml` to `T4.yml` define four tickets. Each has a prompt, a hidden acceptance test under
  `tickets/<id>/acceptance_test.rb`, and a reference patch. T4 also has a mutant that passes the acceptance
  test but adds `app/services/`, which the ticket forbids.

## Lanes

| Lane | Command | What it proves |
|---|---|---|
| A, reference | `bin/rails-app-eval reference` | The grader's controls: baseline fails, reference passes, and the policy refuses the mutant on a reason, not on test failure. |
| B, recorded | `bin/rails-app-eval recorded DIR` | Graded outcomes for agent patches stored as `DIR/<ticket>.patch`. Missing patches are `not_run`, never `pass`. |
| C, live | not implemented | Would run an agent inside the fixture. No agent is invoked by any command here. |

## What the grader checks

A ticket passes only if the patch stays inside the fixture, touches no reserved path (the acceptance test
directory and `test/test_helper.rb`), adds no file under a forbidden directory, applies with `git apply` to a
fresh copy, and the fixture's own test run executes at least one test with no failures or errors.
The grader never accepts a patch's own claim of success.

## Requirements and limits

- Lane A and B boot Rails and need the gems in `fixture/Gemfile.lock` (Ruby 3.3, Rails 8.1.4.1).
- `bin/validate` does not boot the fixture. Its system test checks the policy, the ticket registry, and that
  every reference patch applies. The boot lane runs when `RAILS_APP_EVAL_BOOT=1` is set.
- `--app ROOT` selects another benchmark root laid out like this one (`ROOT/fixture/`, `ROOT/tickets/`). The
  default is this directory. The tickets are bound to this fixture's domain, so another root needs its own tickets.
- Ticket definitions are this lane's own design. They are not taken from an external benchmark.
