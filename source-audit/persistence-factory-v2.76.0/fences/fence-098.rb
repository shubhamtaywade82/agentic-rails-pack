RSpec.describe "profile query", type: :request do
  it "does not expose another tenant's profile" do
    profile = create(:profile)
    other_tenant_user = create(:user)

    result = ApiSchema.execute(
      '{ profile(id: "' + profile.id.to_s + '") { id displayName } }',
      context: { current_user: other_tenant_user }
    )

    expect(result.dig("data", "profile")).to be_nil
    expect(result.fetch("errors")).to be_present
  end
end
