# frozen_string_literal: true
RSpec.describe "Pending and skip" do
  it "pending example" do
    pending "not yet implemented"
    expect(true).to be false
  end

  xit "skipped example" do
    expect(true).to be false
  end

  it "normal example" do
    expect(1).to eq(1)
  end
end
