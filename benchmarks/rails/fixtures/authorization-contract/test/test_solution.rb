# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class AuthorizationContractTest < Minitest::Test
  def setup
    @documents = [
      Document.create!(tenant_id: 10, owner_id: 7, title: "A"),
      Document.create!(tenant_id: 11, owner_id: 7, title: "B"),
      Document.create!(tenant_id: 10, owner_id: 8, title: "C")
    ]
    @service = DocumentService.new
  end

  def test_direct_resource_lookup_cannot_cross_tenants
    actor = { id: 7, tenant_id: 10, role: :member }

    error = assert_raises(RuntimeError) { @service.fetch(id: @documents[1].id, actor: actor) }

    assert_equal "forbidden", error.message
  end

  def test_collection_scope_excludes_other_tenants_before_enumeration
    actor = { id: 7, tenant_id: 10, role: :member }
    ids = nil
    statements = capture_sql { ids = @service.list(actor: actor).map(&:id) }

    assert_equal [@documents[0].id], ids
    selects = statements.grep(/\ASELECT/)
    refute_empty selects
    assert selects.all? { |sql| sql.include?("tenant_id") }, "tenant predicate missing: #{selects.inspect}"
  end

  def test_owner_in_another_tenant_does_not_gain_access
    actor = { id: 7, tenant_id: 11, role: :member }

    error = assert_raises(RuntimeError) { @service.fetch(id: @documents[0].id, actor: actor) }

    assert_equal "forbidden", error.message
  end

  def test_admin_is_still_tenant_scoped
    actor = { id: 99, tenant_id: 10, role: :admin }

    assert_equal [@documents[0].id, @documents[2].id], @service.list(actor: actor).map(&:id).sort
  end

  private

  def capture_sql
    statements = []
    subscriber = ->(*, payload) { statements << payload[:sql] unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") { yield }
    statements
  end
end
