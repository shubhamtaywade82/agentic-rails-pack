RSpec.describe TransferService do
  let(:source) { create(:account) }
  let(:destination) { create(:account) }

  describe '#call' do
    it 'persists the transfer and its event in the same transaction' do
      expect {
        described_class.new(from: source, to: destination, amount: 25).call
      }.to change(Transfer, :count).by(1)
        .and change(OutboxEvent, :count).by(1)

      event = OutboxEvent.order(:created_at).last
      expect(event.event_type).to eq('transfer.completed')
      expect(event.payload).to include('transfer_id' => Transfer.last.id)
    end

    it 'rolls back the transfer when its outbox event cannot be persisted' do
      transfer_count = Transfer.count
      event_count = OutboxEvent.count
      invalid_event = OutboxEvent.new
      allow(OutboxEvent).to receive(:create!).and_raise(
        ActiveRecord::RecordInvalid.new(invalid_event)
      )

      expect {
        described_class.new(from: source, to: destination, amount: 25).call
      }.to raise_error(ActiveRecord::RecordInvalid)

      expect(Transfer.count).to eq(transfer_count)
      expect(OutboxEvent.count).to eq(event_count)
    end
  end
end
