# spec/requests/current_user_security_spec.rb
RSpec.describe "GET /api/me", type: :request do
  it "does not serialize authentication secrets" do
    user = create(:user)
    sign_in(user)

    get "/api/me"

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("password_digest")
    expect(response.body).not_to include("reset_password_token")
    expect(response.body).not_to include("remember_token")
  end
end
