# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "RoutingCampaignVerifierSystem" do
  ROOT_5f2cc5 = File.expand_path("..", __dir__)

  it "rejects campaign with wrong case set" do
    Dir.mktmpdir("routing-campaign-intake") do |dir|
      path = File.join(dir, "campaign.json")
      campaign = { "protocol_version" => 1, "campaign" => "skill-routing-public-v1",
                   "campaign_version" => 1, "routing_case_count" => 14, "requested_repetitions" => 3, "requested_runs" => 42, "completed_runs" => 42, "complete" => true, "agent" => { "provider" => "ollama", "model" => "test-model" }, "cases" => {} }
      File.write(path, JSON.pretty_generate(campaign))
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby,
                                               File.join(ROOT_5f2cc5, "bin", "routing-campaign-verify"), path, chdir: ROOT_5f2cc5)

      expect(status).not_to be_success
      expect(stderr).to include("campaign cases must contain exactly the public routing case IDs")
    end
  end

  it "accepts explicit repetition override" do
    Dir.mktmpdir("routing-campaign-intake") do |dir|
      path = File.join(dir, "campaign.json")
      campaign = {
        "protocol_version" => 1,
        "campaign" => "skill-routing-public-v1",
        "campaign_version" => 1,
        "routing_case_count" => 14,
        "requested_repetitions" => 1,
        "requested_runs" => 14,
        "completed_runs" => 14,
        "complete" => true,
        "agent" => { "provider" => "ollama", "model" => "test-model" },
        "cases" => {}
      }
      File.write(path, JSON.pretty_generate(campaign))
      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_5f2cc5, "bin", "routing-campaign-verify"),
        path,
        "--expected-repetitions", "1",
        "--expected-runs", "14",
        chdir: ROOT_5f2cc5
      )

      expect(status).not_to be_success
      expect(stderr).to include("campaign cases must contain exactly the public routing case IDs")
    end
  end

  it "rejects incomplete campaign" do
    Dir.mktmpdir("routing-campaign-intake") do |dir|
      path = File.join(dir, "campaign.json")
      campaign = { "protocol_version" => 1, "campaign" => "skill-routing-public-v1",
                   "campaign_version" => 1, "routing_case_count" => 14, "requested_repetitions" => 3, "requested_runs" => 42, "completed_runs" => 41, "complete" => false, "agent" => { "provider" => "ollama", "model" => "test-model" }, "cases" => {} }
      File.write(path, JSON.pretty_generate(campaign))
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby,
                                               File.join(ROOT_5f2cc5, "bin", "routing-campaign-verify"), path, chdir: ROOT_5f2cc5)

      expect(status).not_to be_success
      expect(stderr).to include("completed_runs must equal requested_runs")
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_5f2cc5, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_campaign_verifier_system_test.rb")
  end
end
