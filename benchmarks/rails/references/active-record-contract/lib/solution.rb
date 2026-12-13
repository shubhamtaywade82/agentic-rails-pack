# frozen_string_literal: true

# Active Record implementation of the reporting and transition contract.
class Order < ActiveRecord::Base
  # Subscribers run only after the outermost transaction commits. A rollback
  # discards the pending transition without delivering it.
  after_commit :deliver_pending_transition, on: :update

  attr_accessor :pending_transition

  private

  def deliver_pending_transition
    callable = pending_transition
    self.pending_transition = nil
    callable&.call(self)
  end
end

class OrderReport
  def for_tenant(tenant_id)
    Order.where(tenant_id: tenant_id)
  end

  # Batches are fetched by primary-key range, so no step loads the whole table.
  def each_batch(batch_size:)
    Order.in_batches(of: batch_size)
  end
end

class OrderStateWriter
  attr_reader :events

  def initialize
    @events = []
  end

  def transition(order:, to:)
    order.pending_transition = ->(record) { @events << record.id }
    order.update!(status: to)
  end

  def delete(order)
    order.delete
  end

  def destroy(order)
    order.destroy!
  end
end
