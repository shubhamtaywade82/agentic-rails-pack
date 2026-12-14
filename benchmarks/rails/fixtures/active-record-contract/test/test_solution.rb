# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class ActiveRecordContractTest < Minitest::Test
  DESTROY_CALLBACK_IDS = []
  Order.after_destroy { |order| DESTROY_CALLBACK_IDS << order.id }

  def setup
    DESTROY_CALLBACK_IDS.clear
    @orders = [
      Order.create!(tenant_id: 10, status: "open", name: "B"),
      Order.create!(tenant_id: 10, status: "paid", name: "A"),
      Order.create!(tenant_id: 11, status: "paid", name: "C")
    ]
  end

  def test_relation_remains_composable
    relation = OrderReport.new.for_tenant(10).where(status: "paid").order(:name)

    assert_kind_of ActiveRecord::Relation, relation
    assert_equal [@orders[1].id], relation.pluck(:id)
  end

  def test_projection_returns_scalars
    rows = OrderReport.new.for_tenant(10).order(:id).pluck(:id, :name)

    assert_equal [[@orders[0].id, "B"], [@orders[1].id, "A"]], rows
  end

  def test_after_commit_does_not_fire_on_rollback
    writer = OrderStateWriter.new
    order = @orders[0]

    ActiveRecord::Base.transaction do
      writer.transition(order: order, to: "paid")
      raise ActiveRecord::Rollback
    end

    assert_empty writer.events
    assert_equal "open", order.reload.status

    writer.transition(order: order, to: "paid")

    assert_equal [order.id], writer.events
  end

  def test_batch_iteration_is_bounded
    batches = nil
    statements = capture_sql do
      batches = OrderReport.new.each_batch(batch_size: 2).map { |batch| batch.map(&:id) }
    end

    assert_equal [[@orders[0].id, @orders[1].id], [@orders[2].id]], batches
    selects = statements.grep(/\ASELECT/)
    refute_empty selects
    assert selects.all? { |sql| sql.match?(/\bWHERE\b|\bLIMIT\b/) }, "unbounded SELECT: #{selects.inspect}"
  end

  def test_destroy_and_delete_remain_distinct
    writer = OrderStateWriter.new

    writer.destroy(@orders[0])
    writer.delete(@orders[1])

    assert_equal [@orders[0].id], DESTROY_CALLBACK_IDS
    assert_equal [@orders[2].id], Order.pluck(:id)
  end

  private

  def capture_sql
    statements = []
    subscriber = ->(*, payload) { statements << payload[:sql] unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") { yield }
    statements
  end
end
