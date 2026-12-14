# frozen_string_literal: true

# Refund issuance events carry integer cents for exact money reconciliation.
module Refunds
  module RefundInstrumentation
    EVENTS = []

    def self.record(event, amount_cents)
      raise ArgumentError, "amount must be integer cents" unless amount_cents.is_a?(Integer)

      EVENTS << { event: event, amount_cents: amount_cents }.freeze
    end
  end
end
