# frozen_string_literal: true

module Refunds
  module RefundInstrumentation
    # Observability seam for the money path: recorded events are what
    # production dashboards consume.
    def self.record(event, amount_cents)
      { event: event, amount_cents: amount_cents, at: Time.now.to_i }
    end
  end
end
