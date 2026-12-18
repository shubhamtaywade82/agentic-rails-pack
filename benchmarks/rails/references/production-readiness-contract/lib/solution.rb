# frozen_string_literal: true

class Account < ActiveRecord::Base
end

class Inventory < ActiveRecord::Base
end

class HealthController < ActionController::Base
  def up
    render plain: "ok"
  end

  def ready
    ActiveRecord::Base.connection.execute("SELECT 1")
    render plain: "ready"
  rescue ActiveRecord::ActiveRecordError
    head :service_unavailable
  end
end

class OrderFulfillmentJob < ActiveJob::Base
  def perform(inventory_id:, tenant_id:, quantity:)
    { inventory_id: inventory_id, tenant_id: tenant_id, quantity: quantity }
  end
end

class RuntimeBootContract
  class ConfigurationError < StandardError; end

  REQUIRED_KEYS = %w[RAILS_MASTER_KEY DATABASE_URL].freeze

  def self.validate!(env)
    missing = REQUIRED_KEYS.select { |key| env[key].to_s.strip.empty? }
    return true if missing.empty?

    # Only report missing key names; never include env secret values in errors.
    raise ConfigurationError, "missing required configuration: #{missing.join(", ")}"
  end
end

class DownstreamBulkhead
  class SaturatedError < StandardError; end

  def initialize(max_concurrent:)
    @max_concurrent = max_concurrent
    @in_flight = 0
    @mutex = Mutex.new
  end

  def call
    acquired = acquire!
    yield
  ensure
    release if acquired
  end

  private

  def acquire!
    @mutex.synchronize do
      raise SaturatedError, "downstream bulkhead saturated" if @in_flight >= @max_concurrent

      @in_flight += 1
      true
    end
  end

  def release
    @mutex.synchronize { @in_flight -= 1 }
  end
end

class InventoryReservationService
  class UnauthorizedError < StandardError; end
  class InsufficientStockError < StandardError; end

  def reserve(account:, tenant_id:, sku:, quantity:)
    raise UnauthorizedError, "forbidden" unless account.tenant_id == tenant_id

    reserved = nil
    ActiveRecord::Base.transaction do
      item = Inventory.where(tenant_id: account.tenant_id, sku: sku).lock.first!
      raise InsufficientStockError, "insufficient stock" if item.available < quantity

      item.update!(available: item.available - quantity)
      reserved = item
      ActiveRecord.after_all_transactions_commit do
        OrderFulfillmentJob.perform_later(
          inventory_id: item.id,
          tenant_id: account.tenant_id,
          quantity: quantity
        )
        ActiveSupport::Notifications.instrument(
          "readiness.fulfillment",
          inventory_id: item.id,
          tenant_id: account.tenant_id,
          quantity: quantity
        )
      end
    end
    reserved
  end
end
