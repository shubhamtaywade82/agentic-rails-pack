require "test_helper"

class OrderTest < ActiveSupport::TestCase
  test "valid with positive amount" do
    order = Order.new(amount: 10)
    assert order.valid?
  end

  test "invalid without amount" do
    order = Order.new(amount: nil)
    assert_not order.valid?
  end
end
