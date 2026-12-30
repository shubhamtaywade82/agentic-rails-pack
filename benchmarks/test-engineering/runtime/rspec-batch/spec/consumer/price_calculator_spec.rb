# frozen_string_literal: true
require "rspec"

class PriceCalculator
  def initialize(subtotal:, tax_rate:)
    @subtotal = subtotal
    @tax_rate = tax_rate
  end

  def total
    (@subtotal * (1 + @tax_rate)).round
  end
end

RSpec.describe PriceCalculator do
  describe "#total" do
    it "includes the applicable tax" do
      calculator = described_class.new(subtotal: 100, tax_rate: 0.1)
      expect(calculator.total).to eq(110)
    end
  end
end
