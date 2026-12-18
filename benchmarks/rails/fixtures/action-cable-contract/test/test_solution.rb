# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class NotificationsChannelTest < ActionCable::Channel::TestCase
  tests NotificationsCableChannel

  def setup
    @resources = {
      1 => { id: 1, tenant_id: 10, version: 2, state: "ready" },
      2 => { id: 2, tenant_id: 11, version: 4, state: "ready" }
    }
    @channel = NotificationsChannel.new(
      connection: RealtimeConnection.new(user: 7, tenant_id: 10),
      resources: @resources
    )
  end

  def test_rails_cable_subscription_authorizes_tenant
    stub_connection(current_user: 7, tenant_id: 10)
    subscribe(resource_id: 1, resources: @resources)

    assert_predicate subscription, :confirmed?
    assert_has_stream "tenant:10:resource:1"

    subscribe(resource_id: 2, resources: @resources)
    assert_predicate subscription, :rejected?
  end

  def test_authorized_subscription
    r = @channel.subscribe(resource_id: 1)

    assert_equal :subscribed, r[:status]
    assert_equal "tenant:10:resource:1", r[:stream]
  end

  def test_cross_tenant_rejected
    assert_equal :rejected, @channel.subscribe(resource_id: 2)[:status]
  end

  def test_versioned_broadcast
    broadcast = @channel.broadcast(resource_id: 1, notification: { type: "updated", message: "ok" })

    assert_equal 1, broadcast[:version]
    assert_broadcast_on("tenant:10:resource:1", broadcast)
  end

  def test_reconcile
    assert_equal "ready", @channel.reconcile(resource_id: 1)[:state]
  end
end
