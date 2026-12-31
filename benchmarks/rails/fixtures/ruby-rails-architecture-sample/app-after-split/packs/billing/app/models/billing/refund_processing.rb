module Billing
  # Sends a refund at most once. After an unknown outcome it asks the provider;
  # it never sends blindly. No transaction is open while it talks to the provider.
  class RefundProcessing
    class Unconfirmed < StandardError; end

    def initialize(refund_id, gateway: Gateway.current)
      @refund_id = refund_id
      @gateway = gateway
    end

    def call
      return unless Tenancy.settings.automatic_refunds # rollout flag and kill switch

      refund, claimed = Tenancy.transaction do
        record = Refund.find(@refund_id)
        [ record, record.claim! ]
      end

      if claimed
        send_to_provider(refund)
      elsif refund.sending?
        confirm_with_provider(refund)
      end
    end

    private

    def send_to_provider(refund)
      receipt = @gateway.refund(reference: refund.provider_reference, payment_id: refund.payment_id,
                                amount_cents: refund.amount_cents)
      finish(refund, "succeeded", provider_refund_id: receipt.refund_id)
    rescue Gateway::Declined
      finish(refund, "failed")
    end

    def confirm_with_provider(refund)
      receipt = @gateway.lookup(refund.provider_reference)
      raise Unconfirmed, "refund #{refund.id}: the provider has no record of it" unless receipt

      finish(refund, "succeeded", provider_refund_id: receipt.refund_id)
    end

    def finish(refund, status, **attributes)
      finished = Tenancy.transaction { refund.finish!(status, **attributes) }
      return unless finished

      ActiveSupport::Notifications.instrument("refund_finished.billing",
                                              account_id: refund.account_id, key: refund.key, status:)
    end
  end
end
