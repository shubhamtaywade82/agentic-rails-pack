# frozen_string_literal: true

require "minitest/autorun"
require "yaml"

class RailsBenchmarkCampaignSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_rails_campaign_is_registered_and_complete
    manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    benchmark = manifest.fetch("benchmarks").fetch("rails")

    assert_equal("benchmarks/rails/fixtures.yml", benchmark.fetch("fixture_registry"))
    assert_equal("benchmarks/rails/campaign.yml", benchmark.fetch("campaign_manifest"))

    campaign = YAML.safe_load(File.read(File.join(ROOT, "benchmarks/rails/campaign.yml"),
                                        encoding: "UTF-8"))
    ids = Array(campaign.fetch("evaluations"))

    assert_equal(ids.uniq, ids)
    assert_operator(ids.length, :>, 0)

    public_ids = Dir[File.join(ROOT, "evals", "rails", "*.yml")].to_h do |path|
      data = YAML.safe_load(File.read(path, encoding: "UTF-8"))
      [data.fetch("id"), path]
    end

    assert_empty(ids - public_ids.keys, "campaign contains unknown Rails evaluations")

    fixture_registry = YAML.safe_load(File.read(File.join(ROOT, "benchmarks/rails/fixtures.yml"),
                                                encoding: "UTF-8"))

    assert_equal(ids.sort, fixture_registry.fetch("fixtures").keys.sort)

    unbenchmarked = public_ids.keys - ids

    assert_empty(unbenchmarked, "all public Rails evaluations must be benchmarked")
  end

  def test_production_readiness_evaluation_composes_owning_domain_skills
    path = File.join(ROOT, "evals", "rails", "production-readiness-contract.yml")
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

    assert_equal(expected.sort, Array(data.fetch("skills")).sort)
  end
end
