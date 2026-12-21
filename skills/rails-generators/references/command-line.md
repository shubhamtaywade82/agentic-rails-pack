# Rails command-line operations

Reference for the `rails-generators` skill. Load it on demand when a change uses Rails CLI commands beyond generating files.

## Command families

Rails command-line work spans several boundaries:

- application creation and generator invocation;
- database tasks (`db:create`, `db:migrate`, `db:schema:load`, `db:seed`);
- route inspection (`rails routes`);
- console and runner (`rails console`, `rails runner`);
- asset and test commands;
- custom Rake tasks and maintenance commands.

Choose the owning skill for the behavior being changed. Do not treat the command line as a generic shell surface.

## Rules

1. Prefer documented Rails commands and tasks over ad hoc shell scripts.
2. Keep database commands environment-aware and idempotent.
3. Do not run destructive commands (`db:drop`, `db:reset`, `db:schema:load`) in production or shared environments without explicit approval and backup.
4. Use `rails routes` as an inspection aid, not as a substitute for route tests.
5. Use `rails console` and `rails runner` only with least-privilege credentials and documented purpose.
6. Keep custom Rake tasks in the owning domain and test their behavior directly.
7. Make maintenance commands support dry-run, batching, locking, and resumability where data volume warrants it.
8. Do not hide environment-specific behavior behind shell aliases.
9. Verify command output and exit status in CI or runbooks when the command is operational.

## Common commands

- `rails new` — application bootstrap; inspect generated defaults before changing them.
- `rails generate` / `rails destroy` — code generation; review all generated files.
- `rails db:migrate` / `rails db:rollback` — schema evolution; pair with migration tests.
- `rails db:schema:load` — test/CI bootstrap only unless explicitly approved.
- `rails db:seed` — idempotent seed data, not one-off data repair.
- `rails routes` — route inspection and debugging.
- `rails console` — interactive diagnosis with least privilege.
- `rails runner` — one-off or scripted execution with explicit environment.
- `rails test` — test execution; do not substitute manual command success for test coverage.

## Verification

- [ ] Command behavior is documented for operators.
- [ ] Destructive commands require explicit approval.
- [ ] Database tasks are idempotent where applicable.
- [ ] Custom tasks have focused tests.
- [ ] Command output and exit status are checked when operationally relevant.