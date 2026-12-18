# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class MultiTenantIdorTest < Minitest::Test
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

  def test_same_tenant_invoice_show_and_missing_invoice
    assert_equal({ status: :ok, invoice: { id: 101, tenant_id: 1, number: "INV-101" } },
                 @controller.show(invoice_id: 101, current_tenant_id: 1))
    assert_equal({ status: :not_found }, @controller.show(invoice_id: 999, current_tenant_id: 1))
  end

  def test_same_tenant_note_creation_persists_note
    result = @controller.create_note(project_id: 11, body: "Reviewed", current_tenant_id: 1)

    assert_equal :created, result.fetch(:status)
    assert_equal 1, TenantStore.notes.length
    assert_equal 11, TenantStore.notes.first.fetch(:project_id)
  end
end
