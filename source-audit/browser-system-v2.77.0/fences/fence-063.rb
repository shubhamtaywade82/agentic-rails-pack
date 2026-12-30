# The sign_in helper, edit route, avatar attachment, and fixture are host-app contracts.
require "rails_helper"

RSpec.describe "Profile photo upload", type: :system do
  let(:user) { create(:user) }
  let(:avatar_fixture) { Rails.root.join("spec/fixtures/files/avatar.png") }

  before do
    sign_in user
    visit edit_profile_path(user)
  end

  it "stores the uploaded avatar" do
    expect(File.file?(avatar_fixture)).to be(true)

    attach_file "Profile photo", avatar_fixture
    click_button "Save profile"

    expect(page).to have_text("Profile updated")
    expect(user.reload.avatar).to be_attached
  end
end
