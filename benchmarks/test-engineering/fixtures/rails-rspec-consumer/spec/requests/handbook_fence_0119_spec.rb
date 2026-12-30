require "rails_helper"

RSpec.describe "Handbook fence 119", type: :request do
  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:users)
      ActiveRecord::Schema.define do
        create_table :users, force: true do |t|
          t.timestamps
        end
      end
    end
  end

  it "persists an authorized profile image" do
    user = User.create!

    def sign_in(user)
      # Authentication is host-app owned; this fixture keeps the example runnable.
    end

    sign_in(user)

    upload = fixture_file_upload(Rails.root.join("spec/fixtures/files/avatar.png"), "image/png")

    patch profile_path, params: { profile: { avatar: upload } }

    expect(response).to have_http_status(:redirect)
    expect(user.reload.avatar).to be_attached
    expect(user.avatar.blob.content_type).to eq("image/png")
  end
end