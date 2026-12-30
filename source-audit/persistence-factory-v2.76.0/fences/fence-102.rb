RSpec.describe PublishRoomUpdate do
  it 'broadcasts the room update to its authorized stream' do
    room = create(:room)

    expect {
      described_class.call(room)
    }.to have_broadcasted_to(room).with(hash_including(type: 'room_updated'))
  end
end
