# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe("RoutingCampaignHandoffBindingSystem") do
  let(:runner) { File.join(ROOT_DIR, "bin", "routing-campaign-handoff-verify") }

  # rubocop:disable Metrics/AbcSize
  def valid_handoff(root)
    sha = Open3.capture2("git", "-C", root, "rev-parse", "HEAD").first.strip
    campaign_config = YAML.safe_load(
      File.read(File.join(root, "router", "ROUTING_CAMPAIGN.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
    cases = YAML.safe_load(
      File.read(File.join(root, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    ).fetch("cases")
    repetitions = campaign_config.fetch("execution").fetch("repetitions").to_i
    {
      "protocol_version" => 1,
      "handoff" => "skill-routing-external-run-v1",
      "campaign" => {
        "id" => campaign_config.fetch("id"),
        "version" => campaign_config.fetch("version"),
        "case_count" => cases.length,
        "repetitions" => repetitions,
        "expected_runs" => cases.length * repetitions,
      },
      "runtime" => {
        "provider" => "ollama",
        "url" => "http://127.0.0.1:11434",
        "model" => "test-model",
      },
      "repository" => {
        "git_sha" => sha,
        "worktree_clean" => true,
      },
      "artifacts" => artifact_hashes(root),
    }
  end

  def artifact_hashes(root)
    {
      "skill_manifest_sha256" =>
        Digest::SHA256.file(File.join(root, "skill-manifest.yml")).hexdigest,
      "campaign_manifest_sha256" =>
        Digest::SHA256.file(File.join(root, "router/ROUTING_CAMPAIGN.yml")).hexdigest,
      "routing_cases_sha256" =>
        Digest::SHA256.file(File.join(root, "router/ROUTING_CASES.yml")).hexdigest,
      "result_schema_sha256" =>
        Digest::SHA256.file(File.join(root, "docs/ROUTING_EVAL_RESULT_SCHEMA.md")).hexdigest,
    }
  end

  # rubocop:enable Metrics/AbcSize

  it "accepts matching handoff" do
    Dir.mktmpdir("routing-handoff") do |dir|
      input = File.join(dir, "HANDOFF.json")
      File.write(input, JSON.pretty_generate(valid_handoff(ROOT_DIR)))
      out, err, status = Open3.capture3(RbConfig.ruby, runner, input, chdir: ROOT_DIR)

      expect(status).to(be_success, "#{out}\n#{err}")
      expect(out).to(include("repository content hashes: matched"))
    end
  end

  it "rejects repository content drift" do
    Dir.mktmpdir("routing-handoff") do |dir|
      handoff = valid_handoff(ROOT_DIR)
      handoff["artifacts"]["routing_cases_sha256"] = "0" * 64
      input = File.join(dir, "HANDOFF.json")
      File.write(input, JSON.pretty_generate(handoff))
      _out, err, status = Open3.capture3(RbConfig.ruby, runner, input, chdir: ROOT_DIR)

      expect(status).not_to(be_success)
      expect(err).to(include("routing_cases_sha256 mismatch"))
    end
  end

  it "generated handoff script runs verifier before campaign" do
    source = File.read(File.join(ROOT_DIR, "bin", "routing-campaign-handoff"),
                       encoding: "UTF-8")

    expect(source).to(include("routing-campaign-handoff-verify"))
    expect(source).to(include("HANDOFF.json"))
    expect(source).to(include("RESUME_ARGS"))
    expect(source).to(include("--resume"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_campaign_handoff_binding_system_test.rb"))
  end
end
