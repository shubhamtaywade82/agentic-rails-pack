# frozen_string_literal: true

require_relative "../lib/ruby_agent_skills/version_constraint"

RSpec.describe RubyAgentSkills::VersionConstraint do

  it "supports greater than requirement" do
    expect(described_class.satisfies?("8.1.4", ">= 8.1")).to be true
    expect(described_class.satisfies?("7.2.2", ">= 8.1")).to be false
  end

  it "supports pessimistic requirement" do
    expect(described_class.satisfies?("8.1.4", "~> 8.1.0")).to be true
    expect(described_class.satisfies?("8.2.0", "~> 8.1.0")).to be false
  end

  it "supports comma separated requirements" do
    expect(described_class.satisfies?("3.3.12", ">= 3.2, < 3.4")).to be true
    expect(described_class.satisfies?("3.4.1", ">= 3.2, < 3.4")).to be false
  end

  it "normalizes ruby patch identifiers" do
    expect(described_class.satisfies?("3.3.6p108", ">= 3.3")).to be true
  end

  it "rejects invalid requirements" do
    expect { described_class.satisfies?("8.1.4", "rails-eight") }.to raise_error(described_class::InvalidRequirement)
    expect { described_class.satisfies?("not-a-version", ">= 8.1") }.to raise_error(described_class::InvalidVersion)
  end

  it "evaluates runtime profile states" do
    profile = {
      "ruby" => { "resolved" => "3.3.12", "status" => "resolved" },
      "rails" => { "resolved" => "8.1.4", "status" => "resolved" }
    }

    result = described_class.evaluate({ "ruby" => ">= 3.2", "rails" => "~> 8.1.0" }, profile)

    expect(result.fetch("status")).to eq("supported")
    expect(result.dig("requirements", "ruby", "status")).to eq("supported")
    expect(result.dig("requirements", "rails", "status")).to eq("supported")
  end

  it "marks conflicted runtime as conflict" do
    profile = {
      "rails" => { "resolved" => nil, "status" => "conflict" }
    }

    result = described_class.evaluate({ "rails" => ">= 8.1" }, profile)

    expect(result.fetch("status")).to eq("conflict")
  end

  it "marks missing runtime as unknown" do
    result = described_class.evaluate(
      { "rails" => ">= 8.1" },
      { "rails" => { "resolved" => nil, "status" => "unknown" } }
    )

    expect(result.fetch("status")).to eq("unknown")
    expect(result.dig("requirements", "rails", "status")).to eq("unknown")
  end

  it "empty requirements are unspecified" do
    expect(described_class.evaluate({}, {}).fetch("status")).to eq("unspecified")
  end

  it "minimum reads the lower bound of each operator" do
    expect(described_class.minimum(">= 8.1")).to eq(Gem::Version.new("8.1"))
    expect(described_class.minimum("~> 7.2")).to eq(Gem::Version.new("7.2"))
    expect(described_class.minimum("= 8.0")).to eq(Gem::Version.new("8.0"))
  end

  it "minimum takes the greatest lower bound of comma separated requirements" do
    expect(described_class.minimum(">= 7.1, < 8")).to eq(Gem::Version.new("7.1"))
    expect(described_class.minimum(">= 3.2, >= 3.1")).to eq(Gem::Version.new("3.2"))
  end

  it "minimum is nil without a lower bound" do
    expect(described_class.minimum("< 9")).to be_nil
    expect(described_class.minimum("!= 8.1")).to be_nil
  end

  it "minimum rejects invalid requirements" do
    expect { described_class.minimum("bogus") }.to raise_error(described_class::InvalidRequirement)
  end
end
