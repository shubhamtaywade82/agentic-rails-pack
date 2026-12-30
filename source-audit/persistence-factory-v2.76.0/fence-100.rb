RSpec.describe RoomsChannel, type: :channel do
  let(:room) { create(:room) }
  let(:member) { create(:user) }

  before do
    room.members << member
    stub_connection current_user: member
  end

  it 'subscribes an authorized member to the room stream' do
    subscribe(room_id: room.id)

    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_for(room)
  end

  it 'rejects a non-member without opening a stream' do
    room.members.delete(member)

    subscribe(room_id: room.id)

    expect(subscription).to be_rejected
    expect(subscription).not_to have_streams
  end
end
