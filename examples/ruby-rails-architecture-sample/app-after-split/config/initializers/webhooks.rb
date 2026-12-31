# Development and test get a default. Staging and production do not boot without the secret.
secret = Rails.env.local? ? ENV.fetch("PAYMENTS_WEBHOOK_SECRET", "local-secret") : ENV.fetch("PAYMENTS_WEBHOOK_SECRET")

billing = Rails.env.local? ? ENV.fetch("BILLING_WEBHOOK_SECRET", "local-secret") : ENV.fetch("BILLING_WEBHOOK_SECRET")

Webhooks.secrets = { "payments" => secret, "billing" => billing }
Webhooks.handler = "PaymentWebhookHandler"
