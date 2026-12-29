# frozen_string_literal: true
RSpec.describe "Example groups" do
  context "nested context" do
    it "runs" do
      expect(1 + 1).to eq(2)
    end
  end

  it "has metadata", :fast do
    expect(RSpec.current_example.metadata[:fast]).to be true
  end
end
