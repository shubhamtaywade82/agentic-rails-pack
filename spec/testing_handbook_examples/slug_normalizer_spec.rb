# frozen_string_literal: true

require_relative "../../docs/testing/examples/slug_normalizer"

RSpec.describe(TestingHandbookExamples::SlugNormalizer) do
  it "trims surrounding whitespace and normalizes case" do
    expect(described_class.call("  Rails Testing  ")).to(eq("rails-testing"))
  end

  it "collapses punctuation into a single separator" do
    expect(described_class.call("Rails / RSpec & Minitest")).to(eq("rails-rspec-minitest"))
  end

  it "returns an empty string for blank input" do
    expect(described_class.call("   ")).to(eq(""))
  end
end
