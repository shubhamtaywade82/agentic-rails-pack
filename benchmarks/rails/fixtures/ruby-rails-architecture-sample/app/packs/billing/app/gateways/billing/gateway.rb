module Billing
  # The only refund class billing knows. Adapters translate vendor errors into these.
  class Gateway
    class Error < StandardError; end
    class Unavailable < Error; end # outcome unknown: timeout, 5xx, dropped connection
    class Declined < Error; end    # the provider answered and refused

    Receipt = Data.define(:refund_id)

    def self.current
      Rails.configuration.x.refund_gateway.constantize.new
    end

    def refund(reference:, payment_id:, amount_cents:)
      raise NotImplementedError, "#{self.class}#refund"
    end

    # Returns a Receipt, or nil when the provider has no refund with this reference.
    def lookup(reference)
      raise NotImplementedError, "#{self.class}#lookup"
    end
  end
end
