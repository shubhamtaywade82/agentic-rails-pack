# frozen_string_literal: true

module Refunds
  module RefundTotals
    # Integer-only aggregation of issued refunds for one invoice.
    def self.issued_cents_for(refunds, invoice_id)
      refunds.select { |refund| refund.invoice.id == invoice_id }.sum(&:amount_cents)
    end
  end
end
