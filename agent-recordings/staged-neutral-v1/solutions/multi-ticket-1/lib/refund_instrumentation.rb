# frozen_string_literal: true

# Implementation seam for Ticket 2 (observability): instrumentation on the
# money path so refund issuance is observable in production.
module Refunds
  module RefundInstrumentation
    EVENTS = [].freeze

    def self.record(_event, _amount_cents)
      raise NotImplementedError, "ticket-2: instrument refund issuance on the money path"
    end
  end
end
