Rails.application.configure do
  local = Rails.env.local?

  config.x.billing_service_url = local ? ENV.fetch("BILLING_SERVICE_URL", "http://127.0.0.1:4567") : ENV.fetch("BILLING_SERVICE_URL")
  config.x.billing_service_token = local ? ENV.fetch("BILLING_SERVICE_TOKEN", "local-token") : ENV.fetch("BILLING_SERVICE_TOKEN")
end
