RSpec.describe CapturePayment do
  let(:gateway) { instance_double(PaymentGateway) }
  let(:payment) { build(:payment, reference: "pay-123") }

  it "captures the payment through the gateway and returns the gateway result" do
    allow(gateway).to receive(:capture)
      .with(reference: "pay-123")
      .and_return("gateway-capture-456")

    result = described_class.new(gateway: gateway).call(payment)

    expect(result).to eq("gateway-capture-456")
    expect(gateway).to have_received(:capture).with(reference: "pay-123")
  end
end
