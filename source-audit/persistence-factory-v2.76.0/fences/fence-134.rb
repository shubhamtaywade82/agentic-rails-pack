RSpec.describe TenantSecret do
  it 'does not resolve another tenant context as the current tenant' do
    first = create(:tenant_secret, tenant: create(:tenant, slug: 'alpha'), value: 'alpha-only')
    second_tenant = create(:tenant, slug: 'beta')
    previous_tenant = Current.tenant

    Current.set(tenant: second_tenant) do
      expect(described_class.where(tenant: Current.tenant)).not_to include(first)
    end

    expect(Current.tenant).to eq(previous_tenant)
  end
end
