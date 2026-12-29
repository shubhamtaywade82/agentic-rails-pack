# frozen_string_literal: true
RSpec.shared_examples "a collection" do
  it "has size" do
    expect(subject.size).to be > 0
  end
end

RSpec.describe Array do
  subject { [1, 2, 3] }
  it_behaves_like "a collection"
end

RSpec.describe "Metadata filters" do
  it "fast example", :fast do
    expect(true).to be true
  end

  it "slow example", :slow do
    expect(true).to be true
  end
end
