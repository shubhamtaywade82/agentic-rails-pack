require "rails_helper"

RSpec.describe "Handbook fence 5", type: :request do
  it "uses Rails and RSpec matchers" do
    user = Order.new(amount: 10)
    expect(user).to be_valid

    post "/orders"
    expect(response).to have_http_status(:created)

    item_a = Object.new
    item_b = Object.new
    order = double("order", items: [item_a, item_b])
    expect(order.items).to contain_exactly(item_a, item_b)

    payload = { "status" => "accepted", "amount" => 12.505 }
    expect(payload).to include("status" => "accepted")
  end
end