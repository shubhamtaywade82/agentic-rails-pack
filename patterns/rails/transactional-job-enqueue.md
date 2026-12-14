---
name: transactional-job-enqueue
description: Align job enqueue timing with database transaction commit semantics.
family: rails
compatibility:
  rails: ">= 7.2"
---

# Transactional Job Enqueue

## Problem
A job may execute before transactionally created or updated data is committed.

## Use when
A job is enqueued inside a database transaction and requires committed state.

## Do not use when
The job is independent of the transaction or the repository deliberately accepts eventual consistency before commit.

## Implementation procedure
1. Identify the transaction boundary.
2. Identify data the job reads.
3. Determine adapter/database semantics.
4. Use enqueue_after_transaction_commit when supported and appropriate.
5. Avoid assuming queue and application data share one transaction unless that is an explicit architecture decision.
6. Test commit and rollback behavior.

## Example

```ruby
class FulfilOrderJob < ApplicationJob
  # Rails 8.0+ boolean form: enqueue waits until the surrounding transaction commits.
  # Rails 7.2.x: use :always instead. Rails 8.0 deprecates :always; 8.1 removes it.
  # Do not set the application-wide config under config.active_job: Rails 8.1
  # removed it and ignores it, so enqueue falls back to immediate with no warning.
  self.enqueue_after_transaction_commit = true

  def perform(order)
    Rails.logger.info("fulfilling order #{order.id}")
  end
end

Order.transaction do
  order = Order.create!(sku: "BOOK-1")
  order.line_items.create!(quantity: 1)
  FulfilOrderJob.perform_later(order)
  # Rollback: no job is enqueued. Commit: the job runs after both rows are committed.
end
```

## Failure modes
- job observes uncommitted/missing state
- enqueue survives a transaction rollback unexpectedly
- correctness accidentally depends on same-database Solid Queue
- switching adapters changes semantics

## Testing
Cover commit, rollback, and enqueue timing at the application boundary.

## Review checklist
- required committed state is explicit
- queue/database relationship is understood
- rollback behavior is tested
- adapter portability is considered

## Related skills
- rails-active-job
- rails-active-record
- ruby-runtime-compatibility

## Repository inspection

Inspect the repository's runtime/version, existing conventions, neighboring tests or implementation patterns, and the actual owning boundary before applying this pattern.
