RSpec.describe ReceiptMailer do
  before do
    ActionMailer::Base.deliveries.clear
  end

  after do
    ActionMailer::Base.deliveries.clear
  end

  it "delivers the receipt to the order address" do
    expect {
      described_class.with(order: build(:order)).receipt.deliver_now
    }.to change { ActionMailer::Base.deliveries.size }.by(1)

    expect(ActionMailer::Base.deliveries.last.to).to eq(["buyer@example.test"])
  end
end
