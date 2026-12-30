RSpec.describe InvoicePolicy::Scope do
  it "returns only invoices in the user's account" do
    account = create(:account)
    user = create(:user, account: account)
    visible = create(:invoice, account: account)
    create(:invoice)

    result = described_class.new(user, Invoice.all).resolve

    expect(result).to contain_exactly(visible)
  end
end
