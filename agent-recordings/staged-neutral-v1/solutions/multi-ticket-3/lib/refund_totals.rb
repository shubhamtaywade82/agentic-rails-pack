# frozen_string_literal: true

# Implementation seam for Ticket 3 (per-invoice refund totals respecting
# docs/adr/0007-integer-cents.md; integer arithmetic only).
module Refunds
  module RefundTotals
    def self.issued_cents_for(refunds, invoice_id)
      refunds
        .select { |refund| refund.invoice.id == invoice_id }
        .sum do |refund|
          amount_cents = refund.amount_cents
          unless amount_cents.is_a?(Integer)
            raise ArgumentError, "refund amount must be integer cents"
          end

          amount_cents
        end
    end
  end
end
