module Bookings
  class Booking < ApplicationRecord
    class InvalidTransition < StandardError; end

    TRANSITIONS = { "confirmed" => %w[cancelled], "cancelled" => [] }.freeze

    enum :status, TRANSITIONS.keys.index_by(&:itself), validate: true

    def cancel!(at:)
      unless TRANSITIONS.fetch(status).include?("cancelled")
        raise InvalidTransition, "booking #{id}: #{status} -> cancelled"
      end

      update!(status: "cancelled", cancelled_at: at)
    end

    def refund_key = "booking-#{id}-cancellation"
  end
end
