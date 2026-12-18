# frozen_string_literal: true

class RealtimeConnection
  attr_reader :tenant_id

  def initialize(user:, tenant_id:)
    @user = user
    @tenant_id = tenant_id
  end

  def authenticated?
    !@user.nil?
  end
end

class NotificationsCableChannel < ActionCable::Channel::Base
  def subscribed
    resources = params[:resources] || {}
    resource = resources[params[:resource_id].to_i]
    if resource && resource[:tenant_id] == current_tenant_id
      stream_from "tenant:#{current_tenant_id}:resource:#{params[:resource_id]}"
    else
      reject
    end
  end

  private

  def current_tenant_id
    connection.tenant_id
  end
end

class NotificationsChannel
  def initialize(connection:, resources:)
    @connection = connection
    @resources = resources
  end

  def subscribe(resource_id:)
    return { status: :rejected } unless @connection.authenticated?

    r = @resources.fetch(resource_id)
    return { status: :rejected } unless r[:tenant_id] == @connection.tenant_id

    { status: :subscribed, stream: "tenant:#{@connection.tenant_id}:resource:#{resource_id}" }
  end

  def broadcast(resource_id:, notification:)
    r = @resources.fetch(resource_id)
    return unless r[:tenant_id] == @connection.tenant_id

    payload = {
      version: 1,
      resource_id: resource_id,
      type: notification.fetch(:type),
      message: notification.fetch(:message)
    }
    ActionCable.server.broadcast("tenant:#{@connection.tenant_id}:resource:#{resource_id}", payload)
    payload
  end

  def reconcile(resource_id:)
    @resources.fetch(resource_id).slice(:id, :version, :state)
  end
end
