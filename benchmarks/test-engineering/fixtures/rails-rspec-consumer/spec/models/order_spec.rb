require "rails_helper"

RSpec.describe Order, type: :model do
  it "is valid with positive amount" do
    expect(Order.new(amount: 10)).to be_valid
  end

  it "is invalid without amount" do
    expect(Order.new(amount: nil)).not_to be_valid
  end
end
