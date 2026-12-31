module Bookings
  # Cancels a booking and records the refund in one transaction.
  class Cancellation
    def initialize(id, now:)
      @id = id
      @now = now
    end

    def call
      booking = Tenancy.transaction { cancel_locked_booking }

      # Ask billing after the commit: a read from another module never extends a write.
      summary(booking)
    end

    private

    def cancel_locked_booking
      booking = Booking.lock.find_by(account_id: Tenancy.account_id, id: @id)
      raise NotFound, "booking #{@id}" unless booking

      cancel(booking) if booking.confirmed?
      booking
    end

    def cancel(booking)
      raise TooLate, "booking #{booking.id} has started" if booking.starts_at <= @now

      amount_cents = policy.refund_cents(price_cents: booking.price_cents,
                                         starts_at: booking.starts_at, now: @now)
      booking.cancel!(at: @now)
      return if amount_cents.zero?

      Billing.request_refund(key: booking.refund_key, payment_id: booking.payment_id, amount_cents:)
    end

    def policy
      settings = Tenancy.settings
      CancellationPolicy.new(window_hours: settings.refund_window_hours,
                             late_percent: settings.late_refund_percent)
    end

    def summary(booking)
      Summary.new(id: booking.id, status: booking.status, price_cents: booking.price_cents,
                  currency: booking.currency, refund: Billing.refund_for(booking.refund_key))
    end
  end
end
