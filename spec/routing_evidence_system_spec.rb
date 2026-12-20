# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe("RoutingEvidenceSystem") do
  it "evidence pack hashes experiment and contract artifacts" do
    Dir.mktmpdir("routing-evidence") do |dir|
      router = File.join(dir, "ROUTING.md")
      File.write(router, "# Test routing contract\n")

      baseline = {
        "protocol_version" => 1,
        "campaign" => "skill-routing-public-v1",
        "campaign_version" => 1,
        "routing_case_count" => 1,
        "requested_repetitions" => 1,
        "complete" => true,
        "routing_contract" => router,
        "agent" => { "provider" => "test", "model" => "test-model", "model_version" => nil,
                     "tool_mode" => "test" },
        "metrics" => { "primary_accuracy" => 1.0, "secondary_recall" => 1.0,
                       "average_unexpected_secondary_count" => 0.0 },
      }
      candidate = baseline.dup
      comparison = {
        "deltas" => { "primary_accuracy" => 0.0, "secondary_recall" => 0.0,
                      "average_unexpected_secondary_count" => 0.0 }, "gate" => { "passed" => true, "errors" => [] }
      }

      File.write(File.join(dir, "baseline.json"), JSON.pretty_generate(baseline))
      File.write(File.join(dir, "candidate.json"), JSON.pretty_generate(candidate))
      File.write(File.join(dir, "comparison.json"), JSON.pretty_generate(comparison))

      output = File.join(dir, "evidence.json")
      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-evidence"),
        dir,
        "--output", output,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      evidence = JSON.parse(File.read(output, encoding: "UTF-8"))

      expect(evidence.fetch("compatibility").fetch("same_agent_configuration")).to(be_truthy)
      expect(evidence.fetch("compatibility").fetch("same_campaign")).to(be_truthy)
      expect(evidence.fetch("compatibility").fetch("same_campaign_version")).to(be_truthy)
      expect(evidence.fetch("compatibility").fetch("same_routing_case_count")).to(be_truthy)
      expect(evidence.fetch("compatibility").fetch("same_repetition_count")).to(be_truthy)
      expect(evidence.fetch("gate").fetch("passed")).to(be_truthy)
      expect(evidence.fetch("artifacts").fetch("baseline").fetch("sha256").length).to(eq(64))
      expect(evidence.fetch("artifacts").fetch("baseline_routing_contract")
                     .fetch("sha256").length).to(eq(64))
    end
  end

  it "verifier checks recorded artifact hashes" do
    Dir.mktmpdir("routing-evidence-verify") do |dir|
      router = File.join(dir, "ROUTING.md")
      File.write(router, "# Test routing contract\\n")

      baseline = {
        "protocol_version" => 1,
        "campaign" => "skill-routing-public-v1",
        "campaign_version" => 1,
        "routing_case_count" => 1,
        "requested_repetitions" => 1,
        "complete" => true,
        "routing_contract" => router,
        "agent" => { "provider" => "test", "model" => "test-model", "model_version" => nil,
                     "tool_mode" => "test" },
        "metrics" => { "primary_accuracy" => 1.0, "secondary_recall" => 1.0,
                       "average_unexpected_secondary_count" => 0.0 },
      }
      candidate = baseline.dup
      comparison = {
        "deltas" => { "primary_accuracy" => 0.0, "secondary_recall" => 0.0,
                      "average_unexpected_secondary_count" => 0.0 }, "gate" => { "passed" => true, "errors" => [] }
      }

      File.write(File.join(dir, "baseline.json"), JSON.pretty_generate(baseline))
      File.write(File.join(dir, "candidate.json"), JSON.pretty_generate(candidate))
      File.write(File.join(dir, "comparison.json"), JSON.pretty_generate(comparison))

      evidence_path = File.join(dir, "evidence.json")
      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-evidence"),
        dir,
        "--output", evidence_path,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, stderr)

      stdout, verifier_stderr, verifier_status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-evidence-verify"),
        evidence_path,
        "--check-files",
        chdir: ROOT_DIR,
      )

      expect(verifier_status).to(be_success, "#{stdout}\\n#{verifier_stderr}")

      File.write(router, "# Tampered routing contract\\n")
      _stdout, mismatch_stderr, mismatch_status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-evidence-verify"),
        evidence_path,
        "--check-files",
        chdir: ROOT_DIR,
      )

      expect(mismatch_status).not_to(be_success)
      expect(mismatch_stderr).to(include("SHA-256 mismatch"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_evidence_system_test.rb"))
  end
end
