# Tech-lead review lenses

Use these lenses after the defect search, and only in the areas the change touches. A lens is a question. It yields a finding only when you can name a trigger, an impact, and the evidence. Each lens lists what is not a finding, because most lens hits in practice are preferences.

## Correctness

- **Check**: state transitions and error paths. What happens when a happy-path assumption fails: `nil`, an empty collection, a duplicate delivery, a timeout, a partial write.
- **Not a finding**: an unhandled branch the contract makes unreachable, unless you show a path that reaches it.

## Design quality

- **Check**: whether each changed class has one reason to change; whether the change inverts an existing dependency direction; whether the next variant is cheap to add (`rails-architecture` change-cost test).
- **Not a finding**: a different decomposition that works and matches the neighbouring code.

## Rails idiomaticity

- **Check**: side effects in callbacks that run outside the transaction that should guard them; scopes that return arrays instead of relations; controller actions that build queries the model should own; N+1 access in views or serializers.
- **Not a finding**: a deviation from convention that the repository documents or applies consistently.

## Ruby object-model state

- **Check**: mutable class-level state. `@@class_variables` are shared with subclasses. A `class_attribute` value changed in place (for example `<<` on an array) changes what every subclass sees; reassigning it on one subclass does not. Memoization in class bodies or constants that persists across requests or threads.
- **Not a finding**: a class-level constant that is frozen or never mutated.

## Data integrity

- **Check**: uniqueness or presence enforced only in Ruby, with no index or constraint; multi-row writes without a transaction; money or quantities stored as floats; a migration that changes the meaning of existing rows.
- **Not a finding**: a model validation paired with a database constraint in the same change.

## Concurrency

- **Check**: read-then-write without a lock or a conditional update; check-then-create without a unique index; retries that repeat a non-idempotent side effect.
- **Not a finding**: a read followed by an idempotent upsert that a unique index protects.

## Jobs and async

- **Check**: job arguments that carry record snapshots instead of identifiers the job reloads; enqueueing before the transaction commits, so the job can run before the row is visible; retry policies that retry non-retryable errors; duplicate enqueue without a key.
- **Not a finding**: a job that discards after a bounded number of attempts with the reason recorded.

## Deployment safety

- **Check**: a migration that drops or renames a column the running release still reads; a new required column without a default or backfill; a removed route still linked from a client.
- **Not a finding**: an additive migration compatible with the previous release.
