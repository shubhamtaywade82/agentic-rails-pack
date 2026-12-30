RSpec.describe ProcessWebhook do
  it "does not create a second payment for a duplicate event" do
    event = create(:webhook_event, external_id: "evt-123")

    2.times { described_class.new.call(event) }

    expect(Payment.where(provider_event_id: "evt-123").count).to eq(1)
  end
end
