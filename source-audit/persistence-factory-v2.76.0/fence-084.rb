RSpec.describe Order, type: :model do
  describe "after-commit behavior", :real_commit do
    # The :real_commit strategy disables the outer test transaction for this group.
    it "publishes only after the transaction commits" do
      allow(EventPublisher).to receive(:publish)
      order = nil

      begin
        Order.transaction do
          order = described_class.create!(status: "confirmed")
          expect(EventPublisher).not_to have_received(:publish)
        end

        expect(EventPublisher).to have_received(:publish)
          .with("order.confirmed", order.id).once
      ensure
        order&.delete
      end
    end
  end
end
