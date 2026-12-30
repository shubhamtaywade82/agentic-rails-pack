# frozen_string_literal: true
require "rspec"

class Price
  def initialize(string)
    @value = string.to_f
  end
  def to_s
    format("%.2f", (@value * 100).round / 100.0)
  end
end

RSpec.describe Price do
  it "serializes 12.345 as 12.35" do
    expect(described_class.new("12.345").to_s).to eq("12.35")
  end
end
