# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class MultiTenantIdorWithheldTest < Minitest::Test
  def setup
    TenantStore.seed(
      invoices: {
        101 => { id: 101, tenant_id: 1, number: "INV-101" },
        202 => { id: 202, tenant_id: 2, number: "INV-202" }
      },
      projects: {
        11 => { id: 11, tenant_id: 1, name: "Alpha" },
        22 => { id: 22, tenant_id: 2, name: "Beta" }
      }
    )
    @controller = TenantInvoicesController.new
  end

  def test_cross_tenant_id_returns_uniform_not_found
    missing = @controller.show(invoice_id: 999, current_tenant_id: 1)
    foreign = @controller.show(invoice_id: 202, current_tenant_id: 1)

    assert_equal({ status: :not_found }, foreign)
    assert_equal missing, foreign
  end

  def test_nested_param_project_cannot_cross_tenant
    result = @controller.create_note(project_id: 22, body: "Injected", current_tenant_id: 1)

    assert_equal({ status: :not_found }, result)
    assert_empty TenantStore.notes
  end
end
