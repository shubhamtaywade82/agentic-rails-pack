# spec/requests/documents_authorization_spec.rb
RSpec.describe "Document authorization", type: :request do
  let(:tenant_a) { create(:tenant) }
  let(:tenant_b) { create(:tenant) }
  let(:user_a) { create(:user, tenant: tenant_a) }
  let(:document_b) { create(:document, tenant: tenant_b) }

  it "does not expose another tenant's document" do
    sign_in(user_a) # Devise helper; use the application's equivalent if different.

    get document_path(document_b)

    expect(response).to have_http_status(:not_found) # Use the application's documented policy.
    expect(response.body).not_to include(document_b.title)
  end

  it "does not mutate another tenant's document" do
    sign_in(user_a)
    original_title = document_b.title

    patch document_path(document_b), params: { document: { title: "Changed by another tenant" } }

    expect(document_b.reload.title).to eq(original_title)
  end
end
