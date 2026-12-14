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
      unless amount_cents.positive? && amount_cents <= invoice_line.amount_cents
        raise ArgumentError, "refund line amount must be positive and not exceed invoice line"
      end
      unless tax_cents >= 0 && tax_cents <= invoice_line.tax_cents
        raise ArgumentError, "refund line tax must be nonnegative and not exceed invoice line tax"
      end

      @refund_id = refund_id
      @invoice_line = invoice_line
      @amount_cents = amount_cents
      @tax_cents = tax_cents
    end
  end
end
