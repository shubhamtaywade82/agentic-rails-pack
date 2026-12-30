RSpec.describe Invoice, type: :model do
  let(:customer) { create(:customer) }
  let(:invoice) { create(:invoice, :overdue, customer: customer) }

  it "is overdue for the owning customer" do
    expect(invoice.customer).to eq(customer)
    expect(invoice).to be_overdue
  end
end
