# frozen_string_literal: true

require_relative "invoice"

module Refunds
  # Full-invoice refund. Partial refunds (per line, tax preserved) are the
  # staged family's feature work: see docs/acceptance/full-refunds.md and
  # the staged tickets.
  class Refund
    attr_reader :id, :invoice, :amount_cents

    def initialize(id, invoice, amount_cents:)
      raise ArgumentError, "refund exceeds invoice total" if amount_cents > invoice.amount_cents
      raise ArgumentError, "amount must be integer cents" unless amount_cents.is_a?(Integer)

      @id = id
      @invoice = invoice
      @amount_cents = amount_cents
    end

    def issue!
      self
    end
  end
end
