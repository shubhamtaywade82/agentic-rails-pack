# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingHiddenBenchmarkIntakeSystem") do
  let(:runner_path) { File.join(ROOT_DIR, "bin", "routing-hidden-benchmark-intake") }

  it "accepts external evidence and emits safe receipt" do
    Dir.mktmpdir("hidden-intake") do |dir|
      artifact = File.join(dir, "private-evidence.json")
      File.write(artifact, '{"external":true}')
      evidence = {
        "protocol_version" => 1,
        "benchmark" => "skill-routing-hidden-v1",
        "source" => "external-only",
        "case_count" => 17,
        "repetitions" => 6,
        "completed_runs" => 102,
        "agent" => { "provider" => "ollama", "model" => "private-model" },
        "artifact" => {
          "path" => artifact,
          "sha256" => Digest::SHA256.file(artifact).hexdigest,
          "bytes" => File.size(artifact),
        },
      }
      input = File.join(dir, "external.json")
      output = File.join(dir, "receipt.json")
      File.write(input, JSON.pretty_generate(evidence))

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, runner_path, input,
        "--expected-runs", "102",
        "--provider", "ollama",
        "--model", "private-model",
        "--output", output,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}
#{stderr}")
      receipt = JSON.parse(File.read(output, encoding: "UTF-8"))

      expect(receipt.fetch("verification").fetch("passed")).to(be(true))
      expect(receipt.fetch("verification").fetch("gold_labels_in_repository")).to(be(false))
      expect(receipt.fetch("external_execution").fetch("completed_runs")).to(eq(102))
      expect(receipt.key?("cases")).to(be(false))
      expect(receipt.key?("gold_labels")).to(be(false))
      expect(receipt.key?("prompts")).to(be(false))
    end
  end

  it "rejects hidden payload fields" do
    Dir.mktmpdir("hidden-intake") do |dir|
      artifact = File.join(dir, "private-evidence.json")
      File.write(artifact, "{}")
      evidence = {
        "protocol_version" => 1,
        "benchmark" => "skill-routing-hidden-v1",
        "source" => "external-only",
        "case_count" => 1,
        "repetitions" => 1,
        "completed_runs" => 1,
        "agent" => { "provider" => "ollama", "model" => "private-model" },
        "cases" => ["secret prompt"],
        "artifact" => {
          "path" => artifact,
          "sha256" => Digest::SHA256.file(artifact).hexdigest,
          "bytes" => File.size(artifact),
        },
      }
      input = File.join(dir, "external.json")
      File.write(input, JSON.pretty_generate(evidence))

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, runner_path, input,
        "--expected-runs", "1",
        "--provider", "ollama",
        "--model", "private-model",
        chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("forbidden hidden payload fields"))
    end
  end

  it "private expected run count is not derived from public corpus" do
    source = File.read(runner_path, encoding: "UTF-8")

    expect(source).to(include("--expected-runs"))
    expect(source).not_to(include("ROUTING_CASES.yml"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_hidden_benchmark_intake_system_test.rb"))
  end
end
