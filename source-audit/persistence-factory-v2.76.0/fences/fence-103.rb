RSpec.describe ProductCardCacheKey do
  subject(:key) { described_class.call(product:, locale:, tenant:) }

  let(:product) { create(:product) }
  let(:tenant) { create(:tenant) }
  let(:locale) { :en }

  it 'changes when the locale changes' do
    english = described_class.call(product:, locale: :en, tenant:)
    french = described_class.call(product:, locale: :fr, tenant:)

    expect(english).not_to eq(french)
  end

  it 'isolates the same record across tenants' do
    other_tenant = create(:tenant)

    expect(key).not_to eq(described_class.call(product:, locale:, tenant: other_tenant))
  end
end
