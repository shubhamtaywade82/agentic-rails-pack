# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class SolidQueueTransactionalEnqueueWithheldTest < Minitest::Test
  def setup
    TransactionDB.reset!
    SolidQueueBroker.reset!
    ReceiptLedger.reset!
  end

  def test_rollback_never_enqueues
    assert_raises(RuntimeError) do
      TransactionDB.transaction do
        InvoiceService.issue(account_id: 7, amount_cents: 900)
        raise "payment gateway error"
      end
    end

    assert_empty SolidQueueBroker.enqueued
  end

  def test_after_commit_sees_committed_record
    TransactionDB.transaction do
      InvoiceService.issue(account_id: 7, amount_cents: 900)
      assert_empty SolidQueueBroker.enqueued
    end

    assert_equal 1, SolidQueueBroker.enqueued.length
    assert_equal false, SolidQueueBroker.enqueued.first.fetch(:enqueued_inside_tx)
  end
end
