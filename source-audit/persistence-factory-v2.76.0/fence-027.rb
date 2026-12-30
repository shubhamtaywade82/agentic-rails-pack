# spec/requests/profile_update_security_spec.rb
RSpec.describe "Profile update security", type: :request do
  let(:user) { create(:user, admin: false, role: "member") }

  it "does not allow a user to grant themselves privileges" do
    sign_in(user)

    patch profile_path, params: {
      user: { display_name: "Updated", admin: true, role: "admin" }
    }

    user.reload
    expect(user.display_name).to eq("Updated")
    expect(user.admin?).to be(false)
    expect(user.role).to eq("member")
  end
end
