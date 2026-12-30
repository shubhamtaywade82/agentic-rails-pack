# spec/requests/document_upload_security_spec.rb
RSpec.describe "Document upload security", type: :request do
  let(:user) { create(:user) }

  it "rejects content that does not match the accepted file policy" do
    sign_in(user)
    upload = fixture_file_upload(
      "files/plain_text_disguised_as_image.jpg",
      "image/jpeg"
    )

    expect do
      post documents_path, params: { document: { file: upload } }
    end.not_to change(Document, :count)

    expect(response).to have_http_status(:unprocessable_entity)
  end
end
