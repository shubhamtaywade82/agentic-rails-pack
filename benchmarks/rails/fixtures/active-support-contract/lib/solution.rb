# frozen_string_literal: true
module TenantConcern
  extend ActiveSupport::Concern
  def tenant_id = raise(NotImplementedError)
end
class CurrentContext < ActiveSupport::CurrentAttributes
  attribute :tenant_id
  def self.reset = raise(NotImplementedError)
end
class Component
  include TenantConcern
  attr_reader :config
  def initialize(tenant_id:,config:) = (@tenant_id,@config=tenant_id,config)
  def with_tenant(id) = raise(NotImplementedError)
  def emit(event,payload) = raise(NotImplementedError)
  def before_call = raise(NotImplementedError)
  def after_call = raise(NotImplementedError)
  def resolve_type(name)
    raise NotImplementedError
  end
end
