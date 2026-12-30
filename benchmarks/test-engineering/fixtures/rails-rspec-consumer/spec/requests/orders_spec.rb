require "rails_helper"

RSpec.describe "Orders", type: :request do
  it "GET /orders returns 200" do
    get "/orders"
    expect(response).to have_http_status(:ok)
  end
end
