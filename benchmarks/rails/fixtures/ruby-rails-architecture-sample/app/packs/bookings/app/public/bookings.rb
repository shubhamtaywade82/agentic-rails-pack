# Everything the rest of the application may ask of bookings.
module Bookings
  class NotFound < StandardError; end
  class TooLate < StandardError; end

  Summary = Data.define(:id, :status, :price_cents, :currency, :refund)

  # Safe to call twice: the second call changes nothing and returns the same summary.
  def self.cancel(id, now: Time.current)
    Cancellation.new(id, now:).call
  end
end
