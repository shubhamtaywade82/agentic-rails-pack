# frozen_string_literal: true

require "json"
require "open3"
require "tempfile"
require "tmpdir"

RSpec.describe("RoutingRemediationSystem") do
  let(:compare_command) { File.join(ROOT_DIR, "bin", "routing-compare") }

  def write_campaign(path, primary_skill:, candidate: false, accuracy: 1.0)
    observed = candidate ? "rails-active-record" : primary_skill
    runs = Array.new(3) do
      {
        "status" => "completed",
        "expected" => { "primary_skill" => primary_skill },
        "observed" => { "primary_skill" => observed },
      }
    end
    campaign = {
      "protocol_version" => 1,
      "campaign" => "skill-routing-public-v1",
      "campaign_version" => 1,
      "routing_case_count" => 1,
      "requested_repetitions" => 3,
      "complete" => true,
      "agent" => { "provider" => "test", "model" => "test-model" },
      "metrics" => {
        "primary_accuracy" => accuracy,
        "secondary_recall" => 1.0,
        "average_unexpected_secondary_count" => 0.0,
      },
      "cases" => {
        "case-a" => {
          "expected_primary_skill" => primary_skill,
          "runs" => runs,
        },
      },
    }
    File.write(path, JSON.pretty_generate(campaign))
  end

  def run_compare(*)
    Open3.capture3(RbConfig.ruby, compare_command, *, chdir: ROOT_DIR)
  end

  it "comparison detects resolved confusion" do
    Dir.mktmpdir("routing-remediation") do |dir|
      baseline = File.join(dir, "baseline.json")
      candidate = File.join(dir, "candidate.json")
      report = File.join(dir, "report.json")

      write_campaign(baseline, primary_skill: "rails-authorization", candidate: true, accuracy: 0.0)
      write_campaign(candidate, primary_skill: "rails-authorization", candidate: false,
                                accuracy: 1.0)

      stdout, stderr, status = run_compare(baseline, candidate, "--output", report)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      result = JSON.parse(File.read(report, encoding: "UTF-8"))

      expect(result.fetch("gate").fetch("passed")).to(be(true))
      expect(result.fetch("confusions").fetch("resolved"))
        .to(include(%w[rails-authorization rails-active-record]))
      expect(result.fetch("confusions").fetch("new")).to(be_empty)
      expect(result.fetch("deltas").fetch("primary_accuracy")).to(be_within(0.001).of(1.0))
    end
  end

  it "comparison rejects new confusion pair" do
    Dir.mktmpdir("routing-remediation") do |dir|
      baseline = File.join(dir, "baseline.json")
      candidate = File.join(dir, "candidate.json")

      write_campaign(baseline, primary_skill: "rails-authorization", candidate: false,
                               accuracy: 1.0)
      write_campaign(candidate, primary_skill: "rails-authorization", candidate: true,
                                accuracy: 0.0)

      _stdout, _stderr, status = run_compare(baseline, candidate)

      expect(status).not_to(be_success)
    end
  end

  it "comparison rejects tampered campaign metrics" do
    Dir.mktmpdir("routing-remediation") do |dir|
      baseline = File.join(dir, "baseline.json")
      candidate = File.join(dir, "candidate.json")

      write_campaign(baseline, primary_skill: "rails-authorization", candidate: false,
                               accuracy: 1.0)
      write_campaign(candidate, primary_skill: "rails-authorization", candidate: false,
                                accuracy: 0.0)

      stdout, _stderr, status = run_compare(baseline, candidate)

      expect(status).not_to(be_success)
      expect(stdout).to(include("metrics do not match recomputed run data"))
    end
  end

  it "comparison requires baseline and candidate arguments" do
    _stdout, stderr, status = run_compare

    expect(status).not_to(be_success)
    expect(stderr).to(include("baseline campaign JSON is required"))

    _stdout, stderr, status = run_compare("baseline.json")

    expect(status).not_to(be_success)
    expect(stderr).to(include("candidate campaign JSON is required"))
  end

  it "comparison requires existing files" do
    _stdout, stderr, status = run_compare("nonexistent-baseline.json", "nonexistent-candidate.json")

    expect(status).not_to(be_success)
    expect(stderr).to(include("baseline campaign JSON not found: nonexistent-baseline.json"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_remediation_system_test.rb"))
  end
end
