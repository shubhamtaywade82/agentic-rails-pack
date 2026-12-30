RSpec.describe "creating a message", type: :request do
  it "returns a Turbo Stream append for the conversation" do
    room = create(:room)
    sign_in create(:user)

    post room_messages_path(room),
      params: { message: { body: "Hello" } },
      headers: { "Accept" => Mime[:turbo_stream].to_s }

    expect(response).to have_http_status(:success)
    expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
    expect(response.body).to include('action="append"')
    expect(response.body).to include('target="messages"')
  end
end
