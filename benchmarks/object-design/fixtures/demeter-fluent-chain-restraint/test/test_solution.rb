require "minitest/autorun"
require_relative "../lib/solution"

class CartTest < Minitest::Test
  def cart
    Cart.new([
      Item.new(price_cents: 100, active: true),
      Item.new(price_cents: 900, active: true),
      Item.new(price_cents: 5_000, active: false),
    ])
  end

  def test_counts_active_items_by_default
    assert_equal 1_000, cart.total_cents
  end

  def test_skips_items_below_the_minimum
    assert_equal 900, cart.total_cents(min_price_cents: 500)
  end

  def test_includes_an_item_at_the_minimum
    assert_equal 1_000, cart.total_cents(min_price_cents: 100)
  end
end
