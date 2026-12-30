# frozen_string_literal: true
RSpec.describe "Mocks" do
  it "stub return value" do
    dbl = double("svc")
    allow(dbl).to receive(:call).and_return(42)
    expect(dbl.call).to eq(42)
  end

  it "message expectation" do
    dbl = double("svc")
    expect(dbl).to receive(:notify).with("hi")
    dbl.notify("hi")
  end

  it "call count" do
    dbl = double("svc")
    expect(dbl).to receive(:ping).twice
    dbl.ping
    dbl.ping
  end
end
