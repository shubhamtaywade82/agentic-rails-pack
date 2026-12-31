module Bookings
  # A pure rule: no database, no clock of its own, whole cents, rounded down.
  CancellationPolicy = Data.define(:window_hours, :late_percent) do
    def refund_cents(price_cents:, starts_at:, now:)
      return price_cents if now <= starts_at - window_hours.hours

      price_cents * late_percent / 100
    end
  end
end
