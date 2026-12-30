RSpec.describe PaymentProcessor do
  it "returns the gateway result" do
    gateway = instance_double(PaymentGateway, charge: :accepted)
    result = described_class.new(gateway: gateway).call(order: build(:order))
    expect(result).to eq(:accepted)
  end
end
