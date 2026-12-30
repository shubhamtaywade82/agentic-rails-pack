require "json"

RSpec.describe "GET /api/v1/profiles/:id", type: :request do
  it "returns the documented public representation" do
    profile = create(:profile, display_name: "Ada")

    get "/api/v1/profiles/#{profile.id}", headers: { "Accept" => "application/json" }

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")

    payload = JSON.parse(response.body)
    expect(payload.fetch("data")).to include(
      "id" => profile.id,
      "display_name" => "Ada"
    )
  end
end
