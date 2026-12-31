class PaymentWebhookHandler
  # Must be safe to run twice.
  def self.call(event)
    Rails.logger.info("event=payment_webhook external_id=#{event.external_id}")
  end
end
