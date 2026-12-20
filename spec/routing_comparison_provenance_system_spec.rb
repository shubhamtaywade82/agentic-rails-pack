# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingComparisonProvenanceSystem") do
  def write_campaign(path, primary_skill:, observed_skill:)
    campaign = {
      "protocol_version" => 1,
      "campaign" => "skill-routing-public-v1",
      "campaign_version" => 1,
      "routing_case_count" => 1,
      "requested_repetitions" => 1,
      "complete" => true,
      "routing_contract" => File.join(File.dirname(path),
                                      "#{File.basename(path, '.json')}-router.md"),
      "agent" => { "provider" => "test", "model" => "test-model", "model_version" => nil,
                   "tool_mode" => "test" },
      "metrics" => {
        "primary_accuracy" => observed_skill == primary_skill ? 1.0 : 0.0,
        "secondary_recall" => 1.0,
        "average_unexpected_secondary_count" => 0.0,
      },
      "cases" => {
        "case-a" => {
          "expected_primary_skill" => primary_skill,
          "runs" => [{
            "status" => "completed",
            "expected" => { "primary_skill" => primary_skill, "secondary_skills" => [] },
            "observed" => { "primary_skill" => observed_skill, "secondary_skills" => [] },
          }],
        },
      },
    }
    File.write(path, "#{JSON.pretty_generate(campaign)}\n", encoding: "UTF-8")
    File.write(campaign.fetch("routing_contract"), "# routing contract\n", encoding: "UTF-8")
  end

  def compare(dir)
    baseline = File.join(dir, "baseline.json")
    candidate = File.join(dir, "candidate.json")
    report = File.join(dir, "comparison.json")
    write_campaign(baseline, primary_skill: "rails-authorization",
                             observed_skill: "rails-authorization")
    write_campaign(candidate, primary_skill: "rails-authorization",
                              observed_skill: "rails-authorization")

    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_DIR, "bin", "routing-compare"),
      baseline,
      candidate,
      "--output", report,
      chdir: ROOT_DIR
    )

    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    report
  end

  it "comparison records exact input hashes and policy provenance" do
    Dir.mktmpdir("routing-comparison-provenance") do |dir|
      report_path = compare(dir)
      report = JSON.parse(File.read(report_path, encoding: "UTF-8"))
      provenance = report.fetch("provenance")

      expect(provenance.fetch("baseline").fetch("path")).to(
        eq(File.expand_path(File.join(dir, "baseline.json"))),
      )
      expect(provenance.fetch("candidate").fetch("path")).to(
        eq(File.expand_path(File.join(dir, "candidate.json"))),
      )
      expect(provenance.fetch("baseline").fetch("sha256")).to(match(/\A[0-9a-f]{64}\z/))
      expect(provenance.fetch("candidate").fetch("sha256")).to(match(/\A[0-9a-f]{64}\z/))
      expect(provenance.fetch("remediation_policy").fetch("sha256")).to(match(/\A[0-9a-f]{64}\z/))
      expect(provenance.fetch("comparator").fetch("sha256")).to(match(/\A[0-9a-f]{64}\z/))
    end
  end

  it "comparison verifier replays and rejects tampering" do
    Dir.mktmpdir("routing-comparison-verify") do |dir|
      report_path = compare(dir)
      verifier = File.join(ROOT_DIR, "bin", "routing-compare-verify")

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, verifier, report_path, "--check-files", chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      report = JSON.parse(File.read(report_path, encoding: "UTF-8"))
      report["deltas"]["primary_accuracy"] = 123.0
      File.write(report_path, "#{JSON.pretty_generate(report)}\n", encoding: "UTF-8")

      _stdout, mismatch_stderr, mismatch_status = Open3.capture3(
        RbConfig.ruby, verifier, report_path, "--check-files", chdir: ROOT_DIR
      )

      expect(mismatch_status).not_to(be_success)
      expect(mismatch_stderr).to(include("does not match recomputed comparison"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_comparison_provenance_system_test.rb"))
  end
end
