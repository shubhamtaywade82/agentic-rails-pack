# frozen_string_literal: true

require "test_helper"
require "minitest/mock"

class OrderTotalTest < ActiveSupport::TestCase
  def test_total_includes_billable_line_items_only
    order = Order.new(
      line_items: [
        LineItem.new(price_cents: 500, billable: true),
        LineItem.new(price_cents: 700, billable: true),
        LineItem.new(price_cents: 900, billable: false),
      ],
    )

    assert_equal(1_200, order.total_cents)
  end

  def test_missing_order_raises_order_not_found
    repository = OrderRepository.new

    assert_raises(OrderNotFound) do
      repository.find!("missing-order")
    end
  end

  def test_gateway_receives_the_exact_total_and_is_verified
    order = orders(:billable_and_non_billable)
    gateway = Minitest::Mock.new
    gateway.expect(:charge, :approved, [1_200])

    result = Checkout.call(order, gateway: gateway)

    assert_equal(:approved, result)
    gateway.verify
  end

  def test_stub_is_restored_when_the_block_raises
    lookup = OrderLookup.new

    assert_raises(RuntimeError) do
      lookup.stub(:find, :temporary) do
        assert_equal(:temporary, lookup.find("order-1"))
        raise "force stub cleanup"
      end
    end

    assert_equal(:original, lookup.find("order-1"))
  end
end
