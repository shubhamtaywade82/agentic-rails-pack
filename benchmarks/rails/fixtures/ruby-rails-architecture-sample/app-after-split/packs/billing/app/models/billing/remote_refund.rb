module Billing
  class RemoteRefund < ApplicationRecord
    scope :undelivered, -> { where(delivered_at: nil) }

    def summary = RefundStatus.new(key:, status:, amount_cents:)
  end
end
