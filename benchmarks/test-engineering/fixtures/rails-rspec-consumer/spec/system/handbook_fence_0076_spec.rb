require "rails_helper"
require "capybara/rspec"

RSpec.describe "Handbook fence 76", type: :system do
  before do
    driven_by :rack_test
  end

  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:users)
      ActiveRecord::Schema.define do
        create_table :users, force: true do |t|
          t.timestamps
        end
      end
    end
  end

  it "stores the uploaded avatar" do
    user = User.create!
    avatar_fixture = Rails.root.join("spec/fixtures/files/avatar.png")
    expect(File.file?(avatar_fixture)).to be(true)

    visit edit_profile_path(user)
    attach_file "Profile photo", avatar_fixture
    click_button "Save profile"

    expect(page).to have_text("Profile updated")
    expect(user.reload.avatar).to be_attached
  end
end
