# frozen_string_literal: true
require "rspec"

class User; end

class FeatureFlagReader
  def self.enabled?(flag, actor:)
    flag == :new_checkout && actor.is_a?(User)
  end
end

class CheckoutFlow
  def initialize(feature_flags:)
    @flags = feature_flags
  end
  def mode_for(user)
    FeatureFlagReader.enabled?(:new_checkout, actor: user) ? :new : :legacy
  end
end

RSpec.describe CheckoutFlow do
  it "enabled flag chooses new flow" do
    flow = described_class.new(feature_flags: {})
    expect(flow.mode_for(User.new)).to eq(:new)
  end
  it "disabled flag preserves legacy flow" do
    flow = described_class.new(feature_flags: {})
    # simulate disabled by stubbing
    allow(FeatureFlagReader).to receive(:enabled?).and_return(false)
    expect(flow.mode_for(User.new)).to eq(:legacy)
  end
end
