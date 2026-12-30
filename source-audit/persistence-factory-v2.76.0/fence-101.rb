RSpec.describe ChatChannel, type: :channel do
  it 'persists an accepted message and broadcasts its public representation' do
    user = create(:user)
    room = create(:room, members: [user])
    stub_connection current_user: user
    subscribe(room_id: room.id)

    expect {
      perform :speak, message: 'Hello'
    }.to change { room.messages.count }.by(1)

    expect(transmissions.last).to include('message' => 'Hello')
  end
end
