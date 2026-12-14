# frozen_string_literal: true

require_relative "invoice"
require_relative "refund_instrumentation"

module Refunds
  # Full-invoice refund. Partial refunds (per line, tax preserved) are the
  # staged family's feature work: see docs/acceptance/full-refunds.md and
  # the staged tickets.
  class Refund
    attr_reader :id, :invoice, :amount_cents, :lines

    def initialize(id, invoice, amount_cents: nil, lines: [])
      @lines = lines.freeze
      amount_cents = lines.sum(&:amount_cents) if amount_cents.nil? && !lines.empty?
      raise ArgumentError, "amount is required" if amount_cents.nil?
      raise ArgumentError, "amount must be integer cents" unless amount_cents.is_a?(Integer)
      raise ArgumentError, "refund exceeds invoice total" if amount_cents > invoice.amount_cents

      @id = id
      @invoice = invoice
      @amount_cents = amount_cents
    end

    def issue!
      RefundInstrumentation.record(:refund_issued, amount_cents)
      self
    end
  end
end
