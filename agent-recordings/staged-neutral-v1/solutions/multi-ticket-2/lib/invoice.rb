# frozen_string_literal: true

# Rails-shaped fixture application for the staged evaluation family.
# Plain-Ruby contracts only: no Rails, Active Record, or database boots.
# Money is integer cents per docs/adr/0007-integer-cents.md.

module Refunds
  InvoiceLine = Struct.new(:id, :amount_cents, :tax_cents)

  class Invoice
    attr_reader :id, :lines

    def initialize(id, lines)
      @id = id
      @lines = lines
    end

    def amount_cents
      lines.sum(&:amount_cents)
    end

    def tax_cents
      lines.sum(&:tax_cents)
    end

    def refundable_cents(issued_cents)
      amount_cents - issued_cents
    end
  end
end
