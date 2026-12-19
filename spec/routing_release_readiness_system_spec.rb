# frozen_string_literal: true

require "yaml"

RSpec.describe "RoutingReleaseReadinessSystem" do
  ROOT_36fc8d = File.expand_path("..", __dir__)

  def public_routing_case_count
    YAML.safe_load_file(File.join(ROOT_36fc8d, "router", "ROUTING_CASES.yml")).fetch("cases").length
  end

  it "release contract requires current completed runs" do
    config = YAML.safe_load(
      File.read(File.join(ROOT_36fc8d, "router", "ROUTING_RELEASE.yml"),
                encoding: "UTF-8"), permitted_classes: [], aliases: false
    )

    campaign = config.fetch("campaign")
    case_count = public_routing_case_count

    expect(campaign.fetch("expected_case_count")).to eq(case_count)
    expect(campaign.fetch("expected_repetitions")).to eq(3)
    expect(campaign.fetch("expected_runs")).to eq(case_count * 3)
    expect(config.fetch("gates").fetch("public_campaign_evidence_required")).to be true
  end

  it "release policy forbids synthetic and unverified results" do
    config = YAML.safe_load(
      File.read(File.join(ROOT_36fc8d, "router", "ROUTING_RELEASE.yml"),
                encoding: "UTF-8"), permitted_classes: [], aliases: false
    )

    expect(config.fetch("controls").fetch("no_synthetic_results")).to be true
    expect(config.fetch("controls").fetch("no_unverified_results")).to be true
  end

  it "release check is explicitly evidence driven" do
    source = File.read(File.join(ROOT_36fc8d, "bin", "routing-release-check"), encoding: "UTF-8")

    expect(source).to include("routing-campaign-evidence-verify")
    expect(source).to include("expected_runs")
    expect(source).to include("routing-campaign-evidence-verify")
  end

  it "validator executes this system test" do
    source = File.read(File.join(ROOT_36fc8d, "bin", "validate"), encoding: "UTF-8")

    expect(source).to include("test/routing_release_readiness_system_test.rb")
  end
end
