# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe("RoutingModelMatrixCampaignSystem") do
  let(:runner) { File.join(ROOT_DIR, "bin", "routing-model-matrix-campaign") }

  def run_runner(*)
    Open3.capture3(RbConfig.ruby, runner, *, chdir: ROOT_DIR)
  end

  it "matrix contract is explicit and non ranking" do
    matrix = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "router", "ROUTING_MODEL_MATRIX.yml"),
                encoding: "UTF-8"), permitted_classes: [], aliases: false
    )

    expect(matrix.fetch("version")).to(eq(2))
    expect(matrix.fetch("execution").fetch("provider")).to(eq("ollama"))
    expect(matrix.fetch("controls").fetch("descriptive_comparison_only")).to(be_truthy)
    expect(matrix.fetch("controls").fetch("no_synthetic_results")).to(be_truthy)
  end

  it "plan mode is deterministic and does not require runtime" do
    Dir.mktmpdir("routing-model-matrix") do |dir|
      out, err, status = run_runner(
        "--model", "model-a",
        "--model", "model-b",
        "--output", dir
      )

      expect(status).to(be_success, "#{out}\n#{err}")

      plan = JSON.parse(File.read(File.join(dir, "matrix-plan.json"), encoding: "UTF-8"))

      expect(plan.fetch("mode")).to(eq("plan"))
      expect(plan.fetch("models").map { |m| m.fetch("name") }).to(eq(%w[model-a model-b]))
      cases = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      ).fetch("cases")
      campaign = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CAMPAIGN.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
      repetitions = campaign.fetch("execution").fetch("repetitions").to_i

      expect(plan.fetch("campaign").fetch("expected_runs_per_model")).to(eq(cases.length * repetitions))
      expect(plan.fetch("controls").fetch("descriptive_comparison_only")).to(be_truthy)
      expect(plan.fetch("controls").fetch("no_synthetic_results")).to(be_truthy)
    end
  end

  it "missing models is rejected" do
    Dir.mktmpdir("routing-model-matrix") do |dir|
      _out, err, status = run_runner("--output", dir)

      expect(status).not_to(be_success)
      expect(err).to(include("no models supplied"))
    end
  end

  it "execute requires archive destination" do
    Dir.mktmpdir("routing-model-matrix") do |dir|
      _out, err, status = run_runner("--model", "model-a", "--execute", "--output", dir)

      expect(status).not_to(be_success)
      expect(err).to(include("--archive is required"))
    end
  end

  it "resume requires existing checkpoint" do
    Dir.mktmpdir("routing-model-matrix") do |dir|
      _out, err, status = run_runner(
        "--model", "model-a",
        "--execute",
        "--archive", File.join(dir, "archive"),
        "--output", dir,
        "--resume"
      )

      expect(status).not_to(be_success)
      expect(err).to(include("cannot resume without an existing matrix checkpoint"))
    end
  end

  it "resume flag is exposed" do
    source = File.read(runner, encoding: "UTF-8")

    expect(source).to(include("--resume"))
    expect(source).to(include("matrix checkpoint"))
  end

  it "resume rejects incompatible checkpoint" do
    Dir.mktmpdir("routing-model-matrix") do |dir|
      checkpoint = {
        "protocol_version" => 1,
        "campaign" => {
          "id" => "skill-routing-public-v1",
          "version" => 1,
          "repetitions" => 99,
          "expected_runs_per_model" => 1386,
        },
        "provenance" => {},
        "runtime" => {
          "provider" => "ollama",
          "url" => "http://127.0.0.1:11434",
          "timeout_seconds" => 300,
        },
        "models" => [{ "provider" => "ollama", "name" => "model-a", "status" => "failed" }],
        "controls" => {},
        "results" => [],
      }
      File.write(File.join(dir, "matrix-plan.json"), JSON.pretty_generate(checkpoint))

      _out, err, status = run_runner(
        "--model", "model-a",
        "--runs", "3",
        "--execute",
        "--archive", File.join(dir, "archive"),
        "--output", dir,
        "--resume"
      )

      expect(status).not_to(be_success)
      expect(err).to(include("repetition mismatch"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_model_matrix_campaign_system_test.rb"))
  end
end
