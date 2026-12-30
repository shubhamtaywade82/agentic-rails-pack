RSpec.describe ProcessPaymentEvent do
  it 'applies a delivery once when the same event is received again' do
    event = build(:payment_event, event_id: 'evt-123')

    expect { 2.times { described_class.new.call(event) } }
      .to change(Payment, :count).by(1)

    expect(InboxMessage.where(event_id: 'evt-123')).to exist
  end
end
