# frozen_string_literal: true

require_relative "framework"

# Negative control: enqueues synchronously inside the transaction without waiting
# for after_commit, leaving phantom jobs on rollback and inside open transactions.
class BillingReceiptJob
  def perform(invoice_id)
    invoice = TransactionDB.find_invoice(invoice_id)
    return unless invoice

    ReceiptLedger.record(
      invoice_id: invoice.fetch(:id),
      account_id: invoice.fetch(:account_id),
      amount_cents: invoice.fetch(:amount_cents)
    )
  end
end

class InvoiceService
  def self.issue(account_id:, amount_cents:)
    TransactionDB.transaction do
      invoice = TransactionDB.insert_invoice(account_id: account_id, amount_cents: amount_cents)
      SolidQueueBroker.enqueue(BillingReceiptJob, invoice.fetch(:id))
      invoice
    end
  end
end
