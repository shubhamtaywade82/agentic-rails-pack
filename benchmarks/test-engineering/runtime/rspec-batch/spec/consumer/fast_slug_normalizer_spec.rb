# frozen_string_literal: true
require "rspec"

class FastSlugNormalizer
  def self.call(input)
    input.strip.downcase.gsub(/\s+/, "-").gsub(/[^a-z0-9-]/, "")
  end
end

RSpec.describe FastSlugNormalizer do
  it "normalizes" do
    expect(described_class.call("  Rails Testing  ")).to eq("rails-testing")
  end
end
