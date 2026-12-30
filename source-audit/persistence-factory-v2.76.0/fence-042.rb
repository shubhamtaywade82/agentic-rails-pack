RSpec.shared_examples "a paginated collection" do
  it "returns the requested page" do
    result = described_class.new(records, page: 2, per_page: 2).call

    expect(result).to eq(records.slice(2, 2))
  end

  it "returns an empty collection beyond the last page" do
    result = described_class.new(records, page: 99, per_page: 2).call

    expect(result).to be_empty
  end
end

RSpec.describe RecentOrders do
  let(:records) { create_list(:order, 5) }

  it_behaves_like "a paginated collection"
end

RSpec.describe RecentInvoices do
  let(:records) { create_list(:invoice, 5) }

  it_behaves_like "a paginated collection"
end
