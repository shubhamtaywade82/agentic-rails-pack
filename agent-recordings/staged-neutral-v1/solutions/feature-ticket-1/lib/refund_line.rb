# frozen_string_literal: true

# Implementation seam for Ticket 1 (partial refunds, per line).
# A do-nothing session leaves this stub; the staged verifier fails it.
module Refunds
  class RefundLine
    attr_reader :refund_id, :invoice_line, :amount_cents, :tax_cents

    def initialize(refund_id, invoice_line, amount_cents:, tax_cents:)
      unless amount_cents.is_a?(Integer) && tax_cents.is_a?(Integer)
        raise ArgumentError, "amount and tax must be integer cents"
      end
      raise ArgumentError, "amount must be positive" unless amount_cents.positive?
      raise ArgumentError, "refund line exceeds invoice line amount" if amount_cents > invoice_line.amount_cents
      raise ArgumentError, "tax must be non-negative" if tax_cents.negative?
      raise ArgumentError, "tax exceeds invoice line tax" if tax_cents > invoice_line.tax_cents

      @refund_id = refund_id
      @invoice_line = invoice_line
      @amount_cents = amount_cents
      @tax_cents = tax_cents
    end
  end
end
