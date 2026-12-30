require "rails_helper"

RSpec.describe "Handbook fence 44", type: :request do
  it "asserts enqueued mail" do
    expect {
      post invitations_path, params: { email: "guest@example.test" }
    }.to have_enqueued_mail(AccountMailer, :invitation)
  end
end