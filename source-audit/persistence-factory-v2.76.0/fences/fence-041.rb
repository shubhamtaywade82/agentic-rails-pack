RSpec.describe "updating a project role", type: :request do
  it "records the actor and target without recording credentials" do
    actor = create(:user)
    target = create(:user)
    project = create(:project, owner: actor) # Use the app's authorized project membership setup.
    sign_in actor

    expect {
      patch project_member_path(project, target),
        params: { role: "editor" }
    }.to change(AuditEvent, :count).by(1)

    event = AuditEvent.order(:id).last
    expect(event.actor).to eq(actor)
    expect(event.subject).to eq(target)
    expect(event.action).to eq("project_member.role_changed")
    expect(event.metadata.to_json).not_to include("password", "token", "Authorization")
  end
end
