require "test_helper"

class OrdersIntegrationTest < ActionDispatch::IntegrationTest
  test "GET /orders returns success" do
    get orders_path
    assert_response :success
  end
end
