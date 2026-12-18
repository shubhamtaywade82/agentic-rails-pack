# frozen_string_literal: true

require_relative "framework"

# Negative control: lazy-loads order.line_items in a loop without includes or
# strict_loading, producing N+1 queries and strict_loading violations.
class OrderSummarySerializer
  def self.render(relation)
    relation.to_a.map do |order|
      items = order.line_items
      {
        id: order.id,
        item_count: items.length,
        total_cents: items.sum { |item| item.fetch(:amount_cents) }
      }
    end
  end
end
