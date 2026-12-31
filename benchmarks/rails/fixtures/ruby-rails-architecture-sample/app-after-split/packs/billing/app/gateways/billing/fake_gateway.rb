module Billing
  class FakeGateway < Gateway
    def refund(reference:, **)
      lookup(reference)
    end

    def lookup(reference)
      Receipt.new(refund_id: "fake-#{reference}")
    end
  end
end
