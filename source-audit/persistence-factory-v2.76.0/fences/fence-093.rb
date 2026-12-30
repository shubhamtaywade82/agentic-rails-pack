require "json"

RSpec.describe "profile representation", type: :request do
  it "preserves the contract for an explicitly unknown nickname" do
    profile = create(:profile, nickname: nil)

    get "/api/v1/profiles/#{profile.id}"

    payload = JSON.parse(response.body).fetch("data")
    expect(payload).to have_key("nickname")
    expect(payload.fetch("nickname")).to be_nil
  end
end
