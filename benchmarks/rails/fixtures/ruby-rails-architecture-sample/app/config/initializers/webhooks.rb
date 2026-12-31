# Development and test get a default. Staging and production do not boot without the secret.
secret = Rails.env.local? ? ENV.fetch("PAYMENTS_WEBHOOK_SECRET", "local-secret") : ENV.fetch("PAYMENTS_WEBHOOK_SECRET")

Webhooks.secrets = { "payments" => secret }
Webhooks.handler = "PaymentWebhookHandler"
