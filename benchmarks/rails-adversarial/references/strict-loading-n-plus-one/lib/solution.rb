# frozen_string_literal: true

require_relative "framework"

class OrderSummarySerializer
  def self.render(relation)
    relation.strict_loading.includes(:line_items).to_a.map do |order|
      items = order.line_items
      {
        id: order.id,
        item_count: items.length,
        total_cents: items.sum { |item| item.fetch(:amount_cents) }
      }
    end
  end
end
