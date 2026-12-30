require "json"

RSpec.describe "GET /api/v1/events", type: :request do
  it "returns a stable order with a unique tie-breaker" do
    first = create(:event, occurred_at: Time.utc(2026, 1, 1, 10), id: 101)
    second = create(:event, occurred_at: Time.utc(2026, 1, 1, 10), id: 102)

    get "/api/v1/events", params: { limit: 10 }

    ids = JSON.parse(response.body).fetch("data").map { |event| event.fetch("id") }
    expect(ids).to include(first.id, second.id)
    expect(ids.index(first.id)).to be < ids.index(second.id)
  end
end
