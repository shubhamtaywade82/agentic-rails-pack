RSpec.describe 'session lifecycle', type: :request do
  it 'rejects a protected request after logout' do
    user = create(:user)
    sign_in user

    delete logout_path

    get account_path
    expect(response).to have_http_status(:unauthorized).or have_http_status(:redirect)
  end
end
