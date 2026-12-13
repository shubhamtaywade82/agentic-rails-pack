# frozen_string_literal: true

# Pre-refactor reporting and state-transition layer, written before the domain
# moved to Active Record. Reports load every order into a Ruby Array, the
# transition event is recorded inside the database transaction, and destroy is
# an alias for bulk delete. Replace it so the contract in test/test_solution.rb
# passes against the real Order table.
class Order < ActiveRecord::Base
end

class OrderReport
  def for_tenant(tenant_id)
    Order.all.to_a.select { |order| order.tenant_id == tenant_id }
  end

  def each_batch(batch_size:)
    Order.all.to_a.each_slice(batch_size)
  end
end

class OrderStateWriter
  attr_reader :events

  def initialize
    @events = []
  end

  def transition(order:, to:)
    Order.transaction do
      order.update!(status: to)
      @events << order.id
    end
  end

  def delete(order)
    order.delete
  end

  def destroy(order)
    delete(order)
  end
end
