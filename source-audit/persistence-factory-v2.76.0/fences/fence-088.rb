RSpec.describe "Invoices API", type: :request do
  let(:owner) { create(:user) }
  let(:other_user) { create(:user) }
  let(:invoice) { create(:invoice, user: owner) }

  it "does not disclose another user's invoice" do
    sign_in other_user

    get "/api/invoices/#{invoice.id}"

    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include(invoice.number)
  end
end
