# frozen_string_literal: true

require "yaml"

RSpec.describe "RoutingExternalCampaignSystem" do
  ROOT_57e741 = File.expand_path("..", __dir__)

  it "handoff enforces clean worktree and records contract" do
    source = File.read(File.join(ROOT_57e741, "bin", "routing-campaign-handoff"), encoding: "UTF-8")

    expect(source).to include("repository worktree is dirty")
    expect(source).to include('"handoff" => "skill-routing-external-run-v1"')
    expect(source).to include('"expected_runs" => expected_runs')
  end

  it "hidden benchmark is external only" do
    path = File.join(ROOT_57e741, "router", "ROUTING_HIDDEN_BENCHMARK.yml")
    config = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                                aliases: false)

    expect(config.fetch("source")).to eq("external-only")
    expect(config.fetch("cases").fetch("gold_labels")).to eq("external-only")
    expect(config.fetch("cases").fetch("repository_storage")).to eq("forbidden")
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_57e741, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_external_campaign_system_test.rb")
  end

  it "handoff contract document exists" do
    expect(File.file?(File.join(ROOT_57e741, "docs",
                                "ROUTING_EXTERNAL_CAMPAIGN_SCHEMA.md"))).to be true
  end
end
