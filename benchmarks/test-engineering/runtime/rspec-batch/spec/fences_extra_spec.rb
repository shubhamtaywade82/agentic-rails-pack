# frozen_string_literal: true
require "rspec"
require "timeout"

RSpec.describe "Fence 7: raise_error" do
  it "raises ParseError" do
    parser = ->(x) { raise ArgumentError, "unsupported format" if x == "invalid" }
    expect { parser.call("invalid") }.to raise_error(ArgumentError, /unsupported format/)
  end
end

RSpec.describe "Fence 8: numeric tolerance" do
  it "be_within" do
    calculated_rate = 0.12345
    expected_rate = 0.1234
    expect(calculated_rate).to be_within(0.0001).of(expected_rate)
  end
  it "be_between" do
    score = 50
    expect(score).to be_between(0, 100).inclusive
  end
end

RSpec.describe "Fence 9: include hash" do
  it "includes keys" do
    payload = { "status" => "accepted", "amount" => 12.501 }
    expect(payload).to include("status" => "accepted", "amount" => a_value_within(0.01).of(12.50))
  end
end

RSpec::Matchers.define :be_accepted_by do |policy|
  match do |actual|
    policy.accepts?(actual)
  end
  failure_message do |actual|
    "expected #{actual.inspect} to be accepted by #{policy}"
  end
end

RSpec.describe "Fence 10: custom matcher" do
  it "uses be_accepted_by" do
    policy = double("policy", accepts?: true)
    expect("x").to be_accepted_by(policy)
  end
end

RSpec.describe "Fence 12: mocks precedence" do
  it "argument-specific stub takes precedence" do
    gateway = double("gateway")
    allow(gateway).to receive(:fetch).and_raise(Timeout::Error)
    allow(gateway).to receive(:fetch).with("item-42").and_return("item")
    expect(gateway.fetch("item-42")).to eq("item")
  end
  it "yields values" do
    iterator = double("iterator")
    allow(iterator).to receive(:each).and_yield(1).and_yield(2)
    collected = []
    iterator.each { |x| collected << x }
    expect(collected).to eq([1, 2])
  end
end

RSpec.describe "Fence 76: public entry point" do
  it "returns accepted" do
    gateway = double("gateway")
    allow(gateway).to receive(:call).and_return(:accepted)
    service = Struct.new(:gateway) do
      def call(order:); gateway.call; end
    end
    result = service.new(gateway: gateway).call(order: "o")
    expect(result).to eq(:accepted)
  end
end
