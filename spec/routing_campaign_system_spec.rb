# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingCampaignSystem") do
  it "analyzer reports primary confusions and instability" do
    Dir.mktmpdir("routing-analysis") do |dir|
      campaign_path = File.join(dir, "campaign.json")
      report_path = File.join(dir, "report.json")

      campaign = {
        "protocol_version" => 1,
        "campaign" => "skill-routing-public-v1",
        "campaign_version" => 1,
        "complete" => true,
        "agent" => {
          "provider" => "ollama",
          "model" => "test-model",
        },
        "routing_case_count" => 1,
        "requested_repetitions" => 3,
        "completed_runs" => 3,
        "cases" => {
          "case-a" => {
            "expected_primary_skill" => "rails-authorization",
            "requested_repetitions" => 3,
            "runs" => [
              { "status" => "completed",
                "expected" => { "primary_skill" => "rails-authorization",
                                "secondary_skills" => ["rails-test-engineering"] },
                "observed" => { "primary_skill" => "rails-authorization",
                                "secondary_skills" => ["rails-test-engineering"] } },
              { "status" => "completed",
                "expected" => { "primary_skill" => "rails-authorization",
                                "secondary_skills" => ["rails-test-engineering"] },
                "observed" => { "primary_skill" => "rails-authorization",
                                "secondary_skills" => ["rails-test-engineering"] } },
              { "status" => "completed",
                "expected" => { "primary_skill" => "rails-authorization",
                                "secondary_skills" => ["rails-test-engineering"] },
                "observed" => { "primary_skill" => "rails-active-record",
                                "secondary_skills" => ["rails-test-engineering"] } },
            ],
          },
        },
      }

      File.write(campaign_path, JSON.pretty_generate(campaign))

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-analyze"),
        campaign_path,
        "--output", report_path,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      report = JSON.parse(File.read(report_path, encoding: "UTF-8"))

      expect(report.fetch("summary").fetch("primary_mismatch_count")).to(eq(1))
      expect(report.fetch("summary").fetch("confusion_pair_count")).to(eq(1))
      expect(report.fetch("summary").fetch("unstable_case_count")).to(eq(1))
      expect(report.fetch("summary").fetch("primary_accuracy")).to(be_within(0.0001).of(2.0 / 3.0))
      expect(report.fetch("summary").fetch("secondary_recall")).to(be_within(0.0001).of(1.0))
      expect(report.fetch("summary").fetch("average_unexpected_secondary_count"))
        .to(be_within(0.0001).of(0.0))
      expect(report.fetch("cases").first.fetch("repetition_stability"))
        .to(be_within(0.0001).of(2.0 / 3.0))
      expect(report.fetch("cases").first.fetch("modal_primary_skill")).to(eq("rails-authorization"))
      expect(report.fetch("primary_confusions").first.fetch("expected_primary_skill"))
        .to(eq("rails-authorization"))
      expect(report.fetch("primary_confusions").first.fetch("observed_primary_skill"))
        .to(eq("rails-active-record"))
    end
  end

  it "campaign command fails cleanly when ollama is unavailable" do
    Dir.mktmpdir("routing-campaign") do |dir|
      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-campaign"),
        "--model", "missing-test-model",
        "--url", "http://127.0.0.1:1",
        "--output", dir,
        chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("Ollama unavailable"))
    end
  end

  it "campaign command enforces intake verification" do
    runner = File.read(File.join(ROOT_DIR, "bin", "routing-campaign"), encoding: "UTF-8")

    expect(runner).to(include("routing-campaign-verify"))
    expect(runner).to(include("routing campaign intake verification failed"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_campaign_system_test.rb"))
  end
end
