RSpec.describe ReconcileInvoiceJob, type: :job do
  include ActiveJob::TestHelper

  it "reconciles the invoice when the enqueued job is performed" do
    invoice = create(:invoice, status: "pending")

    perform_enqueued_jobs do
      described_class.perform_later(invoice.id)
    end

    expect(invoice.reload.status).to eq("reconciled")
  end
end
