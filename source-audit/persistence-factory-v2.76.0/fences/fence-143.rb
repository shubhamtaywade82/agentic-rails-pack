RSpec.describe InvoicePolicy do
  subject(:policy) { described_class.new(user, invoice) }

  let(:account) { create(:account) }
  let(:invoice) { create(:invoice, account: account) }
  let(:user) { create(:user, account: account, role: :member) }

  it "allows a member to view an invoice in their account" do
    expect(policy.show?).to be(true)
  end

  context "when the user belongs to another account" do
    let(:user) { create(:user, role: :member) }

    it { is_expected.not_to be_show }
  end
end
