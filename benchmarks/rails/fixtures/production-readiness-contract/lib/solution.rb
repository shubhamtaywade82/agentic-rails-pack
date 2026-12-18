# frozen_string_literal: true

class Account < ActiveRecord::Base; end
class Inventory < ActiveRecord::Base; end

class HealthController < ActionController::Base
  def up = render(plain: "ok")
  def ready = head(:service_unavailable)
end

class OrderFulfillmentJob < ActiveJob::Base
  def perform(*) = nil
end

class RuntimeBootContract
  class ConfigurationError < StandardError; end
  def self.validate!(_env) = nil
end

class DownstreamBulkhead
  class SaturatedError < StandardError; end
  def initialize(max_concurrent:) = @max_concurrent = max_concurrent
  def call = yield
end

class InventoryReservationService
  class UnauthorizedError < StandardError; end
  class InsufficientStockError < StandardError; end

  def reserve(account:, tenant_id:, sku:, quantity:)
    raise NotImplementedError
  end
end
