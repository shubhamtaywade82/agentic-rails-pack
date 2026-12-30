# frozen_string_literal: true
RSpec.describe "Expectations" do
  it "equality" do
    expect(1 + 1).to eq(2)
    expect("abc").to eql("abc")
  end

  it "truthiness" do
    expect(true).to be true
    expect(nil).to be_nil
  end

  it "collection matchers" do
    expect([1, 2, 3]).to include(2)
    expect([1, 2, 3]).to contain_exactly(3, 2, 1)
  end

  it "exception matching" do
    expect { raise ArgumentError, "bad" }.to raise_error(ArgumentError, /bad/)
  end
end
