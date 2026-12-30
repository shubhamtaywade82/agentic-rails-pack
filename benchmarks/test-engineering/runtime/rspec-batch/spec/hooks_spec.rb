# frozen_string_literal: true
RSpec.describe "Hooks" do
  before(:all) { @shared = 0 }
  before { @shared += 1 }

  it "increments" do
    expect(@shared).to eq(1)
  end

  it "resets per example" do
    expect(@shared).to eq(1)
  end
end
