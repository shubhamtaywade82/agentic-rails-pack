require "bigdecimal"
require "json"

RSpec.describe "GET /api/v1/invoices/:id", type: :request do
  it "preserves the documented decimal representation" do
    invoice = create(:invoice, total: BigDecimal("12345678901234567890.1234"))

    get "/api/v1/invoices/#{invoice.id}"

    payload = JSON.parse(response.body).fetch("data")
    # This API contract deliberately represents decimal money as a string.
    expect(payload.fetch("total")).to eq("12345678901234567890.1234")
  end
end
