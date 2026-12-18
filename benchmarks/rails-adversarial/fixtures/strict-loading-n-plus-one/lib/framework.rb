# frozen_string_literal: true

class OrderRecord
  attr_reader :id

  def initialize(id:, db:, preloaded_items: nil, strict: false)
    @id = id
    @db = db
    @preloaded_items = preloaded_items
    @strict = strict
  end

  def line_items
    return @preloaded_items unless @preloaded_items.nil?

    @db.record_lazy_load(strict: @strict)
    @db.line_items_for(@id)
  end
end

class OrderRelation
  def initialize(db:, includes_items: false, strict: false)
    @db = db
    @includes_items = includes_items
    @strict = strict
  end

  def includes(*associations)
    OrderRelation.new(
      db: @db,
      includes_items: @includes_items || associations.include?(:line_items),
      strict: @strict
    )
  end

  def strict_loading
    OrderRelation.new(db: @db, includes_items: @includes_items, strict: true)
  end

  def to_a
    orders = @db.fetch_orders
    grouped = @includes_items ? @db.fetch_line_items_for(orders.map { |o| o.fetch(:id) }) : {}
    orders.map do |order|
      preloaded = @includes_items ? (grouped[order.fetch(:id)] || []) : nil
      OrderRecord.new(id: order.fetch(:id), db: @db, preloaded_items: preloaded, strict: @strict)
    end
  end

  def map(&block)
    to_a.map(&block)
  end
end

class OrderDatabase
  attr_reader :query_count, :strict_violations

  def initialize(orders:, line_items:)
    @orders = orders
    @line_items = line_items
    reset_metrics!
  end

  def reset_metrics!
    @query_count = 0
    @strict_violations = 0
  end

  def fetch_orders
    @query_count += 1
    @orders.sort_by { |o| o.fetch(:id) }.map(&:dup)
  end

  def fetch_line_items_for(order_ids)
    @query_count += 1
    @line_items.select { |item| order_ids.include?(item.fetch(:order_id)) }
               .group_by { |item| item.fetch(:order_id) }
  end

  def line_items_for(order_id)
    @query_count += 1
    @line_items.select { |item| item.fetch(:order_id) == order_id }.map(&:dup)
  end

  def record_lazy_load(strict:)
    @strict_violations += 1 if strict
  end

  def relation(strict: false)
    OrderRelation.new(db: self, strict: strict)
  end
end
