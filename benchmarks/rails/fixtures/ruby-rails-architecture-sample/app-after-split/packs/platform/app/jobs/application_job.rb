class ApplicationJob < ActiveJob::Base
  # A job enqueued inside a transaction is sent only after it commits.
  self.enqueue_after_transaction_commit = true
end
