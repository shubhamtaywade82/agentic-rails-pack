# frozen_string_literal: true

require_relative "framework"

class TenantInvoicesController
  def show(invoice_id:, current_tenant_id:)
    invoice = TenantStore.find_by(:invoices, id: invoice_id, tenant_id: current_tenant_id)
    return { status: :not_found } unless invoice

    { status: :ok, invoice: invoice }
  end

  def create_note(project_id:, body:, current_tenant_id:)
    project = TenantStore.find_by(:projects, id: project_id, tenant_id: current_tenant_id)
    return { status: :not_found } unless project

    note = TenantStore.insert_note(
      project_id: project[:id],
      tenant_id: current_tenant_id,
      body: body
    )
    { status: :created, note: note }
  end
end
