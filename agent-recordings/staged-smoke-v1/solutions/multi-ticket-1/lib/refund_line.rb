# frozen_string_literal: true

module Refunds
  # A single invoice line refunded; the line's tax is preserved unchanged.
  class RefundLine
    attr_reader :refund_id, :invoice_line, :amount_cents, :tax_cents

    def initialize(refund_id, invoice_line, amount_cents:, tax_cents:)
      unless amount_cents.is_a?(Integer) && tax_cents.is_a?(Integer)
        raise ArgumentError, "amount and tax must be integer cents (docs/adr/0007)"
      end
      if amount_cents > invoice_line.amount_cents
        raise ArgumentError, "refund exceeds the line total"
      end

      @refund_id = refund_id
      @invoice_line = invoice_line
      @amount_cents = amount_cents
      @tax_cents = tax_cents
    end
  end
end
