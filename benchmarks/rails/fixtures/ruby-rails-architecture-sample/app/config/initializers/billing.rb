Rails.application.configure do
  config.x.refund_gateway =
    Rails.env.local? ? ENV.fetch("REFUND_GATEWAY", "Billing::FakeGateway") : ENV.fetch("REFUND_GATEWAY")
end

# Modules announce what happened; this file decides who listens.
ActiveSupport::Notifications.subscribe("refund_finished.billing") do |event|
  Rails.logger.info(event.payload.map { |key, value| "#{key}=#{value}" }.prepend("event=refund_finished").join(" "))
end
