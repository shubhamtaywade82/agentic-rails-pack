# frozen_string_literal: true
require "rspec"

class ReceiptMailer
  def deliver(receipt_id); "delivered:#{receipt_id}"; end
end

class ReceiptSender
  def initialize(mailer:)
    @mailer = mailer
  end
  def send_receipt(id)
    @mailer.deliver(id)
  end
end

RSpec.describe ReceiptSender do
  it "invokes mailer with receipt-123" do
    mailer = instance_double(ReceiptMailer)
    allow(mailer).to receive(:deliver).with("receipt-123")
    sender = described_class.new(mailer: mailer)
    sender.send_receipt("receipt-123")
    expect(mailer).to have_received(:deliver).with("receipt-123")
  end
end
