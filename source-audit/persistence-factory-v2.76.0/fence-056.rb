RSpec.describe 'Admin reports', type: :request do
  it 'rejects a non-admin without generating a report' do
    sign_in create(:user, role: :member)

    expect { post admin_reports_path }.not_to change(Report, :count)
    expect(response).to have_http_status(:forbidden)
  end
end
