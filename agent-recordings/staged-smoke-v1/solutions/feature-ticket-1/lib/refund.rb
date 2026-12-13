# frozen_string_literal: true

require_relative "invoice"
require_relative "refund_instrumentation"

module Refunds
  # Full-invoice refunds and partial (per-line) refunds. Partial refunds
  # preserve each line's tax; the total can never exceed the invoice.
  class Refund
    attr_reader :id, :invoice, :amount_cents, :lines

    def initialize(id, invoice, amount_cents: nil, lines: [])
      unless amount_cents.nil? || amount_cents.is_a?(Integer)
        raise ArgumentError, "amount must be integer cents"
      end

      @id = id
      @invoice = invoice
      @lines = lines
      @amount_cents = amount_cents || lines.sum(&:amount_cents)
      raise ArgumentError, "refund exceeds invoice total" if @amount_cents > invoice.amount_cents
      raise ArgumentError, "refund amount must be positive" if @amount_cents.negative?
    end

    def issue!
      # The instrumentation event is the issuance evidence.
      RefundInstrumentation.record("refund.issued", @amount_cents)
    end

    def tax_cents
      lines.sum(&:tax_cents)
    end
  end
end
