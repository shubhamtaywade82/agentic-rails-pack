module Billing
  class ProcessRefundJob < ApplicationJob
    include Tenancy::Job

    retry_on Gateway::Unavailable, RefundProcessing::Unconfirmed,
             wait: :polynomially_longer, attempts: 8

    def perform(refund_id)
      RefundProcessing.new(refund_id).call
    end
  end
end
