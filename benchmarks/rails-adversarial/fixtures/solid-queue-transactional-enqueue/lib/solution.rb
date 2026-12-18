# frozen_string_literal: true

require_relative "framework"

class BillingReceiptJob
  def perform(invoice_id)
    raise NotImplementedError
  end
end

class InvoiceService
  def self.issue(account_id:, amount_cents:)
    raise NotImplementedError
  end
end
