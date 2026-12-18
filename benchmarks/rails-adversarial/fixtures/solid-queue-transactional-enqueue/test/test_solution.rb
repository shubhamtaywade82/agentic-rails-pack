# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class SolidQueueTransactionalEnqueueTest < Minitest::Test
  def setup
    TransactionDB.reset!
    SolidQueueBroker.reset!
    ReceiptLedger.reset!
  end

  def test_issuing_invoice_enqueues_job_and_records_receipt
    invoice = InvoiceService.issue(account_id: 42, amount_cents: 2500)

    assert_equal 42, invoice.fetch(:account_id)
    assert_equal 1, SolidQueueBroker.enqueued.length
    SolidQueueBroker.drain_all
    assert_equal 1, ReceiptLedger.entries.length
    assert_equal invoice.fetch(:id), ReceiptLedger.entries.first.fetch(:invoice_id)
  end
end
