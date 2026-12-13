# frozen_string_literal: true

# Implementation seam for Ticket 1 (partial refunds, per line).
# A do-nothing session leaves this stub; the staged verifier fails it.
module Refunds
  class RefundLine
    def initialize(refund_id, invoice_line, amount_cents:, tax_cents:)
      raise NotImplementedError, "ticket-1: implement RefundLine with integer-cents guardrails"
    end
  end
end
