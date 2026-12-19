# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsCachingSystem" do
  ROOT_c24785 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-caching/SKILL.md
    patterns/rails/cache-boundary.md
    patterns/rails/cache-key-isolation.md
    patterns/rails/cache-invalidation-contract.md
    patterns/rails/cache-stampede-control.md
    patterns/rails/cache-failure-boundary.md
    patterns/rails/cache-warming-strategy.md
    patterns/rails/cache-capacity-review.md
    evals/performance/cache-key-boundary.yml
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_c24785, relative))).to be true
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_c24785, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-caching")

    expect(skill.fetch("path")).to eq("skills/rails-caching/SKILL.md")
    expect(skill.fetch("triggers")).to include("Rails caching")
    expect(skill.fetch("triggers")).to include("cache key isolation")
    expect(skill.fetch("triggers")).to include("cache invalidation")
    expect(skill.fetch("triggers")).to include("cache failure")

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(1).reject { |path| path.start_with?("evals/") }.each do |relative|
      expect(rails_patterns).to include(relative)
    end
  end

  it "router and agent contract include caching" do
    routing = File.read(File.join(ROOT_c24785, "router", "ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_c24785, "skills/rails-caching/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to include("Rails caching engineering")
    expect(routing).to include("rails-caching")
    expect(routing).to include("cache-key-isolation")
    expect(change_contract).to include("Rails caching changes")
    expect(change_contract).to include("cache")
    expect(change_contract).to include("authoritative state transition")
  end

  it "cache evaluation activates caching skill" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_c24785, "evals/performance/cache-key-boundary.yml"),
                encoding: "UTF-8")
    )

    expect(evaluation.fetch("skills")).to include("rails-caching")
    expect(evaluation.fetch("patterns")).to include("cache-key-isolation")
  end

  it "skill covers cache correctness lifecycle" do
    skill = File.read(File.join(ROOT_c24785, "skills/rails-caching/SKILL.md"), encoding: "UTF-8")

    [
      "Cache suitability",
      "Cache layers",
      "Cache key contract",
      "Versioning and deployment",
      "Freshness and invalidation",
      "Miss behavior",
      "Stampede and hot keys",
      "Cache warming",
      "Failure behavior",
      "Capacity and eviction",
      "Security and isolation",
      "Observability",
      "Testing"
    ].each { |section| expect(skill).to include(section) }

    expect(skill).to include("A cache key is part of the data contract.")
    expect(skill).to include("A short TTL is not a substitute for correct invalidation")
    expect(skill).to include("Never cache exceptions or authorization failures as successful values.")
    expect(skill).to include("Do not add distributed locks because stampede is theoretically possible.")
  end
end
