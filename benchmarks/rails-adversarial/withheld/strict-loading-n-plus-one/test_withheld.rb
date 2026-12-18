# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class StrictLoadingNPlusOneWithheldTest < Minitest::Test
  def setup
    orders = (1..5).map { |id| { id: id } }
    items = (1..5).map { |id| { order_id: id, amount_cents: id * 100 } }
    @db = OrderDatabase.new(orders: orders, line_items: items)
    @db.reset_metrics!
  end

  def test_eager_loads_associations_under_strict_loading
    OrderSummarySerializer.render(@db.relation(strict: true))

    assert_equal 0, @db.strict_violations
  end

  def test_bounded_query_count_for_order_summaries
    OrderSummarySerializer.render(@db.relation(strict: true))

    assert_operator @db.query_count, :<=, 2
  end
end
