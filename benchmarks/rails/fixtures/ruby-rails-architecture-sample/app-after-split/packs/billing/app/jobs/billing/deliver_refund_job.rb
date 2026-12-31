module Billing
  class DeliverRefundJob < ApplicationJob
    include Tenancy::Job

    retry_on ServiceClient::Unavailable, wait: :polynomially_longer, attempts: 8

    def perform(request_id)
      return unless Tenancy.settings.automatic_refunds # the same kill switch as before

      request = Tenancy.transaction { RemoteRefund.find(request_id) }
      return if request.delivered_at

      deliver(request)
    end

    private

    # No transaction is open during the call.
    def deliver(request)
      status = ServiceClient.new.request_refund(idempotency_key: "#{request.account_id}:#{request.key}",
                                                payment_id: request.payment_id,
                                                amount_cents: request.amount_cents)
      record(request, status)
    rescue ServiceClient::Refused => e
      Rails.logger.error("event=refund_refused request_id=#{request.id} reason=#{e.message}")
      record(request, "failed")
    end

    # The webhook can arrive before this answer. Never replace a final status.
    def record(request, status)
      Tenancy.transaction do
        request.with_lock do
          request.status = status if request.status == "requested"
          request.update!(delivered_at: Time.current)
        end
      end
    end
  end
end
