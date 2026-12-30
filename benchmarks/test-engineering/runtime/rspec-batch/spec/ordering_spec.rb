# frozen_string_literal: true
RSpec.describe "Ordering and isolation", :order => :defined do
  it "first" do
    expect(1).to eq(1)
  end

  it "second" do
    expect(2).to eq(2)
  end
end

RSpec.describe "Exception propagation" do
  it "propagates errors" do
    expect { raise "boom" }.to raise_error(RuntimeError, "boom")
  end
end
