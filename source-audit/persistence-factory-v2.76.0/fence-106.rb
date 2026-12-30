RSpec.describe 'Profile uploads', type: :request do
  let(:user) { create(:user) }

  it 'persists an authorized profile image' do
    sign_in(user) # Replace with the application's authentication helper.
    upload = fixture_file_upload(
      Rails.root.join('spec/fixtures/files/avatar.png'),
      'image/png'
    )

    patch profile_path, params: { profile: { avatar: upload } }

    expect(response).to have_http_status(:redirect)
    expect(user.reload.avatar).to be_attached
    expect(user.avatar.blob.content_type).to eq('image/png')
  end
end
