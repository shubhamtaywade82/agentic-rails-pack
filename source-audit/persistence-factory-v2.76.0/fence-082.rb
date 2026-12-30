RSpec.describe Current do
  around do |example|
    previous_user = Current.user
    previous_tenant = Current.tenant
    example.run
  ensure
    Current.user = previous_user
    Current.tenant = previous_tenant
  end

  it "does not retain a tenant after the context is reset" do
    Current.set(tenant: create(:tenant)) do
      expect(Current.tenant).to be_present
    end

    expect(Current.tenant).to be_nil
  end
end
