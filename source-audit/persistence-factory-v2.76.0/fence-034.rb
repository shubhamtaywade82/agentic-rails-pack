RSpec.describe "profile avatar upload", type: :request do
  it "attaches a valid image to the signed-in user's profile" do
    user = create(:user)
    sign_in user
    upload = fixture_file_upload("files/avatar.png", "image/png")

    post profile_avatar_path, params: { avatar: upload }

    expect(response).to have_http_status(:redirect)
    expect(user.reload.avatar).to be_attached
  end
end
