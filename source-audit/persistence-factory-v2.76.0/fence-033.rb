RSpec.describe RoomBroadcaster do
  it "broadcasts the newly created message to its room" do
    room = create(:room)
    message = create(:message, room: room)

    expect {
      described_class.call(room:, message:)
    }.to have_broadcasted_to(room)
      .from_channel(RoomChannel)
      .with(type: "message_created", message_id: message.id)
  end
end
