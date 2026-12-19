# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "RoutingCampaignIntakeV2System" do
  ROOT_551850 = File.expand_path("..", __dir__)

  it "preflight verifier is runtime independent" do
    source = File.read(File.join(ROOT_551850, "bin", "routing-campaign-preflight-verify"),
                       encoding: "UTF-8")

    expect(source).not_to include("/api/tags")
    expect(source).not_to include("/api/version")
    expect(source).to include("Digest::SHA256")
  end

  it "importer requires campaign and preflight" do
    source = File.read(File.join(ROOT_551850, "bin", "routing-campaign-import"), encoding: "UTF-8")

    expect(source).to include("campaign.json")
    expect(source).to include("preflight.json")
    expect(source).to include("routing-campaign-evidence")
    expect(source).to include("routing-archive")
  end

  it "hidden contract remains external only" do
    source = File.read(File.join(ROOT_551850, "router", "ROUTING_HIDDEN_BENCHMARK.yml"),
                       encoding: "UTF-8")

    expect(source).to include("source: external-only")
    expect(source).to include("gold_labels: external-only")
    expect(source).to include("repository_storage: forbidden")
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_551850, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_campaign_intake_v2_system_test.rb")
  end
end
