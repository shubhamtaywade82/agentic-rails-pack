# frozen_string_literal: true

module TenantConcern
  extend ActiveSupport::Concern

  included do
    attr_reader :tenant_id
  end
end

class CurrentContext < ActiveSupport::CurrentAttributes
  attribute :tenant_id
end

class Component
  include TenantConcern

  ALLOWED_TYPES = { "Invoice" => String, "Account" => Hash }.freeze

  attr_reader :config

  def initialize(tenant_id:, config:)
    @tenant_id = tenant_id
    @config = config
  end

  def with_tenant(id)
    CurrentContext.set(tenant_id: id) { yield(id) }
  end

  def emit(event, payload)
    bounded = payload.slice(:resource_id)
    ActiveSupport::Notifications.instrument("component.#{event}", bounded)
    { name: event, payload: bounded }
  end

  def before_call
    :before
  end

  def after_call
    :after
  end

  def resolve_type(name)
    ALLOWED_TYPES.fetch(name) { raise NameError, "untrusted type" }
  end
end
