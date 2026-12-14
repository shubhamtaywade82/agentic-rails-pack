# frozen_string_literal: true

# Implementation seam for Ticket 2 (observability): instrumentation on the
# money path so refund issuance is observable in production.
module Refunds
  module RefundInstrumentation
    EVENTS = []

    def self.record(event, amount_cents)
      raise ArgumentError, "amount must be integer cents" unless amount_cents.is_a?(Integer)

      EVENTS << { event: event, amount_cents: amount_cents }.freeze
    end
  end
end
