# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingModelMatrixEvidenceSystem") do
  let(:packager) { File.join(ROOT_DIR, "bin", "routing-model-matrix-evidence") }
  let(:verifier) { File.join(ROOT_DIR, "bin", "routing-model-matrix-evidence-verify") }
  let(:runner) { File.join(ROOT_DIR, "bin", "routing-model-matrix-campaign") }

  def write_plan(dir)
    plan_path = File.join(dir, "matrix-plan.json")
    evidence = File.join(dir, "model-a-evidence.json")
    archive = File.join(dir, "model-a-archive")
    FileUtils.mkdir_p(archive)

    File.write(evidence, '{"evidence":"fixture"}\n', encoding: "UTF-8")
    File.write(File.join(archive, "ARCHIVE.json"), '{"archive":"fixture"}\n', encoding: "UTF-8")

    plan = {
      "protocol_version" => 1,
      "execution" => "skill-routing-model-matrix-campaign-v1",
      "mode" => "execute",
      "campaign" => { "id" => "skill-routing-public-v1", "version" => 1, "repetitions" => 1,
                      "expected_runs_per_model" => 1 },
      "provenance" => { "git_sha" => "a" * 40, "matrix_sha256" => "b" * 64,
                        "campaign_sha256" => "c" * 64, "routing_cases_sha256" => "d" * 64 },
      "runtime" => { "provider" => "ollama", "url" => "http://127.0.0.1:11434",
                     "timeout_seconds" => 300 },
      "models" => [{ "provider" => "ollama", "name" => "model-a",
                     "status" => "completed_and_archived" }],
      "controls" => { "descriptive_comparison_only" => true, "no_synthetic_results" => true },
      "results" => [{
        "provider" => "ollama",
        "model" => "model-a",
        "status" => "completed_and_archived",
        "evidence" => evidence,
        "archive" => archive,
      }],
    }
    File.write(plan_path, "#{JSON.pretty_generate(plan)}\n", encoding: "UTF-8")
    [plan_path, evidence, archive]
  end

  it "packager creates matrix evidence manifest" do
    Dir.mktmpdir("routing-matrix-evidence") do |dir|
      plan, evidence, archive = write_plan(dir)
      output = File.join(dir, "matrix-evidence.json")

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, packager, plan, "--output", output, chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      aggregate = JSON.parse(File.read(output, encoding: "UTF-8"))

      expect(aggregate.fetch("execution")).to(eq("skill-routing-model-matrix-evidence-v1"))
      expect(aggregate.fetch("model_count")).to(eq(1))
      entry = aggregate.fetch("models").fetch(0)

      expect(entry.fetch("model")).to(eq("model-a"))
      expect(entry.fetch("evidence").fetch("sha256"))
        .to(eq(Digest::SHA256.file(evidence).hexdigest))
      expect(entry.fetch("archive").fetch("files").fetch("ARCHIVE.json").fetch("sha256"))
        .to(eq(Digest::SHA256.file(File.join(archive, "ARCHIVE.json")).hexdigest))
    end
  end

  it "packager rejects incomplete matrix" do
    Dir.mktmpdir("routing-matrix-evidence") do |dir|
      plan, = write_plan(dir)
      data = JSON.parse(File.read(plan, encoding: "UTF-8"))
      data["results"][0]["status"] = "failed"
      File.write(plan, "#{JSON.pretty_generate(data)}\n", encoding: "UTF-8")

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, packager, plan, chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("all matrix results must be completed_and_archived"))
    end
  end

  it "verifier rejects tampered matrix plan" do
    Dir.mktmpdir("routing-matrix-evidence") do |dir|
      plan, = write_plan(dir)
      output = File.join(dir, "matrix-evidence.json")
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, packager, plan, "--output", output,
                                               chdir: ROOT_DIR)

      expect(status).to(be_success, stderr)

      data = JSON.parse(File.read(plan, encoding: "UTF-8"))
      data["runtime"]["timeout_seconds"] = 301
      File.write(plan, "#{JSON.pretty_generate(data)}\n", encoding: "UTF-8")

      _stdout, mismatch_stderr, mismatch_status = Open3.capture3(
        RbConfig.ruby, verifier, output, "--check-files", chdir: ROOT_DIR
      )

      expect(mismatch_status).not_to(be_success)
      expect(mismatch_stderr).to(include("matrix plan SHA-256 mismatch"))
    end
  end

  it "matrix runner finalizes aggregate evidence" do
    source = File.read(runner, encoding: "UTF-8")

    expect(source).to(include("routing-model-matrix-evidence"))
    expect(source).to(include("matrix-evidence.json"))
    expect(source).to(include("routing-model-matrix-evidence-verify"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_model_matrix_evidence_system_test.rb"))
  end
end
