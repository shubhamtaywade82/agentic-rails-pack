class PaymentWebhookHandler
  # Must be safe to run twice.
  def self.call(event)
    return log(event) unless event.provider == "billing"

    # The reference is the one we sent: "account_id:key". The signature says the service sent it back.
    account_id, key = event.payload.fetch("reference").split(":", 2)
    Tenancy.with_account(Integer(account_id)) do
      Billing.record_result(key:, status: event.payload.fetch("status"))
    end
  end

  def self.log(event)
    Rails.logger.info("event=payment_webhook external_id=#{event.external_id}")
  end
  private_class_method :log
end
