RSpec.describe 'Avatar representation', type: :request do
  it 'serves a processed thumbnail for a valid image' do
    user = create(:user, :with_avatar_fixture)

    get avatar_thumbnail_path(user)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('image/webp')
  end
end
