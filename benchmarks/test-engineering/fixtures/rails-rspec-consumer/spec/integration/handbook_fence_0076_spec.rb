require "rails_helper"

RSpec.describe "Handbook fence 76" do
  it "detects a meaningful changed result" do
    calculator = Class.new do
      def total(items)
        items.sum { |item| item.fetch(:price) * item.fetch(:qty) }
      end
    end.new
    items = [{ price: 10, qty: 2 }, { price: 5, qty: 1 }]
    expected_total = 25

    expect(calculator.total(items)).to eq(expected_total)
  end
end
