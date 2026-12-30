require "rails_helper"

RSpec.describe OrderMailer, type: :mailer do
  it "sends confirmation" do
    email = OrderMailer.confirmation(1)
    expect(email.to).to eq(["user@example.com"])
    expect(email.subject).to eq("Order confirmed")
  end
end
