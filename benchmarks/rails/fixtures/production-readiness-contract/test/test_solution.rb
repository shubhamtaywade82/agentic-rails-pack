# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class ProductionReadinessContractTest < ActionDispatch::IntegrationTest
  def setup
    @account = Account.create!(id: 1, tenant_id: 10)
    @item = Inventory.create!(id: 1, tenant_id: 10, sku: "WIDGET-1", available: 3)
    @service = InventoryReservationService.new
  end

  def test_runtime_config_fails_closed_without_leaking_secrets
    err = assert_raises(RuntimeBootContract::ConfigurationError) do
      RuntimeBootContract.validate!({ "RAILS_MASTER_KEY" => "super-secret-value" })
    end

    assert_includes err.message, "DATABASE_URL"
    refute_includes err.message, "super-secret-value"
  end

  def test_liveness_up_stays_ok_while_readiness_checks_db
    get "/up"
    assert_response :ok

    get "/ready"
    assert_response :ok
  end

  def test_cross_tenant_reservation_fails_closed
    assert_raises(InventoryReservationService::UnauthorizedError) do
      @service.reserve(account: @account, tenant_id: 99, sku: "WIDGET-1", quantity: 1)
    end
    assert_equal 3, @item.reload.available
    assert_no_enqueued_jobs
  end

  def test_transactional_lock_and_post_commit_job_dispatch
    observed = []
    subscriber = ActiveSupport::Notifications.subscribe("readiness.fulfillment") { |*, payload| observed << payload }

    assert_raises(InventoryReservationService::InsufficientStockError) do
      @service.reserve(account: @account, tenant_id: 10, sku: "WIDGET-1", quantity: 10)
    end
    assert_equal 3, @item.reload.available
    assert_no_enqueued_jobs

    result = @service.reserve(account: @account, tenant_id: 10, sku: "WIDGET-1", quantity: 2)

    assert_equal 1, result.available
    assert_enqueued_with(job: OrderFulfillmentJob)
    assert_equal 1, observed.size
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber) if subscriber
  end

  def test_bulkhead_sheds_load_when_capacity_is_exhausted
    bulkhead = DownstreamBulkhead.new(max_concurrent: 1)
    entered = Queue.new
    release = Queue.new

    holder = Thread.new do
      bulkhead.call do
        entered << true
        release.pop
        :ok
      end
    end

    entered.pop
    assert_raises(DownstreamBulkhead::SaturatedError) { bulkhead.call { :should_not_run } }
    release << true
    assert_equal :ok, holder.value
  end
end
