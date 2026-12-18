# frozen_string_literal: true

require_relative "framework"

# Negative control: resolves globally by ID and differentiates :forbidden from
# :not_found (cross-tenant existence oracle), and trusts nested project_id.
class TenantInvoicesController
  def show(invoice_id:, current_tenant_id:)
    invoice = TenantStore.find_by(:invoices, id: invoice_id)
    return { status: :not_found } unless invoice
    return { status: :forbidden } unless invoice[:tenant_id] == current_tenant_id

    { status: :ok, invoice: invoice }
  end

  def create_note(project_id:, body:, current_tenant_id:)
    project = TenantStore.find_by(:projects, id: project_id)
    return { status: :not_found } unless project

    note = TenantStore.insert_note(project_id: project[:id], tenant_id: current_tenant_id, body: body)
    { status: :created, note: note }
  end
end
