RSpec.describe "localized greeting", type: :request do
  it "escapes an interpolated user name in an HTML translation" do
    user = create(:user, name: '<img src=x onerror="alert(1)">')
    sign_in(user)

    get profile_path(locale: :en)

    expect(response.body).to include("&lt;img")
    expect(response.body).not_to include('<img src=x onerror=')
  end
end
