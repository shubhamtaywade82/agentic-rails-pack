# The tenant for the current unit of work, and the only code that talks to row-level security.
module Tenancy
  class Missing < StandardError; end
  class Mismatch < StandardError; end

  Settings = Data.define(:account_id, :refund_window_hours, :late_refund_percent, :automatic_refunds, :billing_service)

  class << self
    # Says which account this unit of work belongs to. It does not touch the database.
    def with_account(id, &block)
      raise Missing, "no account id" if id.nil?

      current = Current.account_id
      raise Mismatch, "working for account #{current}, asked for #{id}" if current && current != id

      Current.set(account_id: id, &block)
    end

    def account_id
      Current.account_id || raise(Missing, "no account set for this unit of work")
    end

    def account_id_or_nil
      Current.account_id
    end

    # A short transaction in which row-level security lets through this account's rows only.
    # Never call another service inside it.
    def transaction
      id = account_id
      ApplicationRecord.transaction(requires_new: true) do
        previous = database_setting
        apply(id.to_s)
        begin
          yield
        ensure
          # A failed statement rolls the setting back by itself, and no more SQL can run.
          apply(previous) unless failed_transaction?
        end
      end
    end

    def settings
      account = Account.find(account_id)
      Settings.new(account_id: account.id, refund_window_hours: account.refund_window_hours,
                   late_refund_percent: account.late_refund_percent,
                   automatic_refunds: account.automatic_refunds,
                   billing_service: account.billing_service)
    end

    def authenticate(token)
      Account.where(api_token_digest: digest(token)).pick(:id)
    end

    def digest(token)
      OpenSSL::Digest::SHA256.hexdigest(token)
    end

    def each_account
      Account.in_batches.each do |batch|
        batch.ids.each { |id| with_account(id) { yield id } }
      end
    end

    private

    def database_setting
      ApplicationRecord.with_connection do |connection|
        connection.execute("SELECT current_setting('app.account_id', true)").getvalue(0, 0).to_s
      end
    end

    def apply(value)
      sql = ApplicationRecord.sanitize_sql([ "SELECT set_config('app.account_id', ?, true)", value ])

      # Use execute, which empties Rails' query cache. select_value would not, and the
      # next query could be answered with the previous account's rows.
      ApplicationRecord.with_connection { |connection| connection.execute(sql) }
    end

    def failed_transaction?
      ApplicationRecord.with_connection do |connection|
        connection.raw_connection.transaction_status == PG::PQTRANS_INERROR
      end
    end
  end
end
