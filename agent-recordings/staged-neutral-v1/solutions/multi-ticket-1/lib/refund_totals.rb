# frozen_string_literal: true

# Implementation seam for Ticket 3 (per-invoice refund totals respecting
# docs/adr/0007-integer-cents.md; integer arithmetic only).
module Refunds
  module RefundTotals
    def self.issued_cents_for(_refunds, _invoice_id)
      raise NotImplementedError, "ticket-3: implement integer-only totals"
    end
  end
end
