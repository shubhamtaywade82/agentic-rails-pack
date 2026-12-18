# frozen_string_literal: true

require_relative "framework"

class TenantInvoicesController
  def show(invoice_id:, current_tenant_id:)
    raise NotImplementedError
  end

  def create_note(project_id:, body:, current_tenant_id:)
    raise NotImplementedError
  end
end
