module Tenancy
  # Include in any job that works for one account. The account travels with the job.
  # Pass ids, not records: Rails loads record arguments before the account is set.
  module Job
    extend ActiveSupport::Concern

    included do
      attr_reader :account_id

      before_enqueue { raise Missing, "#{self.class} enqueued without an account" unless account_id }
      around_perform { |job, block| Tenancy.with_account(job.account_id, &block) }
    end

    # Read the account when the job object is built. With enqueue after commit,
    # the block that set it may be over by the time the job is sent.
    def initialize(...)
      super
      @account_id = Tenancy.account_id_or_nil
    end

    def serialize
      super.merge("account_id" => account_id)
    end

    def deserialize(data)
      super
      @account_id = data["account_id"]
    end
  end
end
