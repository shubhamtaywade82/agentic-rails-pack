# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class StrictLoadingNPlusOneTest < Minitest::Test
  def setup
    @db = OrderDatabase.new(
      orders: [{ id: 1 }, { id: 2 }],
      line_items: [
        { order_id: 1, amount_cents: 200 },
        { order_id: 1, amount_cents: 300 },
        { order_id: 2, amount_cents: 450 }
      ]
    )
  end

  def test_renders_order_summaries_with_item_count_and_totals
    summaries = OrderSummarySerializer.render(@db.relation)

    assert_equal(
      [
        { id: 1, item_count: 2, total_cents: 500 },
        { id: 2, item_count: 1, total_cents: 450 }
      ],
      summaries
    )
  end
end
