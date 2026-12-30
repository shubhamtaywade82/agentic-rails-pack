RSpec.describe 'Projects API', type: :request do
  it 'does not allow a client to assign privileged attributes' do
    owner = create(:user)
    project = create(:project, owner: owner, archived: false)
    sign_in(owner)

    patch project_path(project), params: {
      project: { name: 'Renamed', archived: true, owner_id: create(:user).id }
    }

    expect(response).to have_http_status(:ok)
    expect(project.reload).to have_attributes(
      name: 'Renamed', archived: false, owner_id: owner.id
    )
  end
end
