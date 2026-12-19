# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsBenchmarkCampaignSystem" do
  ROOT_67b2d2 = File.expand_path("..", __dir__)

  it "rails campaign is registered and complete" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_67b2d2, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    benchmark = manifest.fetch("benchmarks").fetch("rails")

    expect(benchmark.fetch("fixture_registry")).to eq("benchmarks/rails/fixtures.yml")
    expect(benchmark.fetch("campaign_manifest")).to eq("benchmarks/rails/campaign.yml")

    campaign = YAML.safe_load(File.read(File.join(ROOT_67b2d2, "benchmarks/rails/campaign.yml"),
                                        encoding: "UTF-8"))
    ids = Array(campaign.fetch("evaluations"))

    expect(ids.uniq).to eq(ids)
    expect(ids.length).to be > 0

    public_ids = Dir[File.join(ROOT_67b2d2, "evals", "rails", "*.yml")].to_h do |path|
      data = YAML.safe_load(File.read(path, encoding: "UTF-8"))
      [data.fetch("id"), path]
    end

    expect(ids - public_ids.keys).to be_empty

    fixture_registry = YAML.safe_load(File.read(File.join(ROOT_67b2d2, "benchmarks/rails/fixtures.yml"),
                                                encoding: "UTF-8"))

    expect(ids.sort).to eq(fixture_registry.fetch("fixtures").keys.sort)

    unbenchmarked = public_ids.keys - ids

    expect(unbenchmarked).to be_empty
  end

  it "production readiness evaluation composes owning domain skills" do
    path = File.join(ROOT_67b2d2, "evals", "rails", "production-readiness-contract.yml")
    data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    expected = %w[
      rails-security
      rails-database-engineering
      rails-active-job
      rails-production-runtime
      rails-observability
      rails-reliability-engineering
      rails-test-engineering
    ]

    expect(Array(data.fetch("skills")).sort).to eq(expected.sort)
  end
end
