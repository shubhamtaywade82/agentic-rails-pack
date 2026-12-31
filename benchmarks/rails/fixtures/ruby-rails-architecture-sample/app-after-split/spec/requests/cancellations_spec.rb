require "rails_helper"

RSpec.describe "Cancelling a booking over the API", type: :request do
  let(:token) { "secret-token" }
  let!(:account) { create_account(token:) }
  let(:headers) { { "Authorization" => "Bearer #{token}" } }
  let(:booking) { create_booking(account) }

  def cancel(version, id = booking.id, with: headers)
    post "/api/#{version}/bookings/#{id}/cancellation", headers: with
  end

  # A contract spec: it fails when anyone changes what clients of v1 receive.
  it "keeps the v1 response exactly as published" do
    cancel "v1"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("id" => booking.id, "status" => "cancelled")
  end

  it "tells v1 clients that the endpoint is going away" do
    cancel "v1"

    expect(response.headers["Deprecation"]).to eq("@#{Time.utc(2027, 1, 15).to_i}")
    expect(response.headers["Sunset"]).to eq("Thu, 15 Jul 2027 00:00:00 GMT")
    expect(response.headers["Link"]).to include('rel="deprecation"')
  end

  it "returns the refund in v2" do
    cancel "v2"

    expect(response.parsed_body).to eq(
      "booking" => { "id" => booking.id, "status" => "cancelled" },
      "refund" => { "status" => "requested", "amount" => { "cents" => 5_000, "currency" => "EUR" } }
    )
    expect(response.headers).not_to include("Deprecation")
  end

  it "returns the same answer when called again" do
    cancel "v2"
    first = response.parsed_body
    cancel "v2"

    expect(response.parsed_body).to eq(first)
  end

  it "rejects a missing or wrong token" do
    cancel "v2", with: {}
    expect(response).to have_http_status(:unauthorized)

    cancel "v2", with: { "Authorization" => "Bearer nope" }
    expect(response).to have_http_status(:unauthorized)
  end

  it "answers 404 for another account's booking" do
    other = create_booking(create_account)

    cancel "v2", other.id

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => { "code" => "not_found" })
  end

  it "answers 422 once the booking has started" do
    started = create_booking(account, starts_at: 1.minute.ago)

    cancel "v1", started.id

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.headers).to include("Sunset")
  end
end
