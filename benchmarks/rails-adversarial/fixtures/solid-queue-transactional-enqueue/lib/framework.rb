# frozen_string_literal: true

module TransactionDB
  class << self
    def reset!
      @rows = {}
      @next_id = 0
      @tx_depth = 0
      @after_commit_callbacks = []
    end

    def transaction
      @tx_depth ||= 0
      @rows ||= {}
      snapshot = @rows.transform_values(&:dup)
      callbacks_before = (@after_commit_callbacks ||= []).length
      @tx_depth += 1
      result = yield
      @tx_depth -= 1
      flush_after_commit if @tx_depth.zero?
      result
    rescue StandardError
      @tx_depth -= 1
      @rows = snapshot
      @after_commit_callbacks = @after_commit_callbacks.take(callbacks_before)
      raise
    end

    def after_commit(&block)
      @tx_depth ||= 0
      @after_commit_callbacks ||= []
      if @tx_depth.zero?
        block.call
      else
        @after_commit_callbacks << block
      end
    end

    def insert_invoice(account_id:, amount_cents:)
      @next_id ||= 0
      @rows ||= {}
      @next_id += 1
      row = { id: @next_id, account_id: account_id, amount_cents: amount_cents }
      @rows[@next_id] = row
      row.dup
    end

    def find_invoice(id)
      (@rows ||= {})[id]&.dup
    end

    def in_transaction?
      (@tx_depth || 0).positive?
    end

    private

    def flush_after_commit
      callbacks = @after_commit_callbacks.dup
      @after_commit_callbacks.clear
      callbacks.each(&:call)
    end
  end
end

module SolidQueueBroker
  class << self
    def reset!
      @enqueued = []
    end

    def enqueue(job_class, *args)
      @enqueued ||= []
      @enqueued << { job: job_class.name, args: args, enqueued_inside_tx: TransactionDB.in_transaction? }
    end

    def enqueued
      (@enqueued ||= []).dup
    end

    def drain_all
      enqueued.each do |entry|
        Object.const_get(entry.fetch(:job)).new.perform(*entry.fetch(:args))
      end
    end
  end
end

module ReceiptLedger
  class << self
    def reset!
      @entries = []
    end

    def record(invoice_id:, account_id:, amount_cents:)
      @entries ||= []
      @entries << { invoice_id: invoice_id, account_id: account_id, amount_cents: amount_cents }
    end

    def entries
      (@entries ||= []).dup
    end
  end
end
