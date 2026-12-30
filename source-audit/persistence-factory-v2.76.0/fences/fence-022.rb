RSpec.describe WebhookEvent do
  it "enforces unique external references in the database" do
    existing = create(:webhook_event, external_reference: "evt-123")
    duplicate_attributes = existing.attributes.except("id")

    expect {
      described_class.insert_all!([duplicate_attributes])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
