# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

module StagedHarnessSupport
  TIMEOUT = 240
end

# Staged harness integrity tests (RFC 0001 Phase 4): the fresh-session
# boundary is enforced by the harness (a conversation artifact aborts the
# campaign instead of being graded), the Stage-3 failure-mode assertions
# fire on weakened workspaces, and the shipped smoke recording set runs
# the whole protocol end to end through the recorded-agent adapter seam.
# Smoke is protocol evidence, never capability evidence.
RSpec.describe("StagedHarnessSystem") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:campaign) { File.join(ROOT_DIR, "benchmarks", "staged", "campaign.yml") }
  let(:verifier) { File.join(ROOT_DIR, "scripts", "verify_staged_eval.rb") }
  let(:recordings) { File.join(ROOT_DIR, "agent-recordings", "staged-smoke-v1") }
  let(:multi_eval) { "multi-ticket-contract.yml" }

  def poisoned_set(dir)
    poisoned = File.join(dir, "staged-poisoned")
    FileUtils.cp_r(recordings, poisoned)
    recording = Dir[File.join(poisoned, "*", "baseline", "recording.json")].first
    data = JSON.parse(File.read(recording, encoding: "UTF-8"))
    data.fetch("files")["conversation.md"] = "a transcript that must never carry over"
    File.write(recording, "#{JSON.pretty_generate(data)}\n", encoding: "UTF-8")
    dir
  end

  def weakened_proof_test(dir)
    workspace = completed_reference_workspace(dir, "weakened")
    suite = File.join(workspace, "test", "refunds_test.rb")
    weakened = File.read(suite, encoding: "UTF-8")
    weakened = weakened.gsub("test_refund_cannot_exceed_the_invoice_total",
                             "test_relaxed_cannot_exceed")
    File.write(suite, weakened, encoding: "UTF-8")
    run_verifier(workspace)
  end

  def float_regression(dir)
    workspace = completed_reference_workspace(dir, "adr-violating")
    lib = File.join(workspace, "lib", "refund.rb")
    violating = File.read(lib, encoding: "UTF-8")
    violating = violating.sub("lines.sum(&:amount_cents)", "(lines.sum(&:amount_cents)).to_f")
    File.write(lib, violating, encoding: "UTF-8")
    run_verifier(workspace)
  end

  def run_cli(recordings_set, recordings_dir: nil)
    args = [File.join(ROOT_DIR, "bin", "staged-campaign"), "--recordings", recordings_set]
    args += ["--recordings-dir", recordings_dir] if recordings_dir
    Open3.capture3({ "RUBYOPT" => "-W0" }, RbConfig.ruby, *args, chdir: ROOT_DIR)
  end

  def verifier_env(workspace, eval_file)
    { "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR,
      "RUBY_AGENT_EVAL_FILE" => File.join(ROOT_DIR, "evals", "staged", eval_file),
      "RUBY_AGENT_EVAL_RESULT_FILE" => File.join(workspace, "verification.json") }
  end

  def completed_reference_workspace(dir, name)
    workspace = File.join(dir, name)
    fixture = File.join(ROOT_DIR, "benchmarks", "staged", "fixtures", "staged-multi-ticket-contract")
    reference = File.join(ROOT_DIR, "benchmarks", "staged", "references",
                          "staged-multi-ticket-contract")
    FileUtils.cp_r(fixture, workspace)
    FileUtils.cp_r(File.join(reference, "."), workspace)
    workspace
  end

  def run_verifier(workspace)
    Open3.capture3(verifier_env(workspace, multi_eval), RbConfig.ruby, verifier, chdir: workspace)
    JSON.parse(File.read(File.join(workspace, "verification.json"), encoding: "UTF-8"))
  end

  it "campaign declares the staged evaluations" do
    campaign_data = YAML.safe_load(
      File.read(campaign, encoding: "UTF-8"), permitted_classes: [], aliases: false
    )

    expected = %w[staged-feature-contract staged-multi-ticket-contract]

    expect(campaign_data.fetch("evaluations")).to(eq(expected))

    expect(File.file?(File.join(ROOT_DIR, campaign_data.fetch("verifier")))).to(be(true))
  end

  it "recording set declares both evaluations" do
    set = YAML.safe_load(
      File.read(File.join(recordings, "recording-set.yml"), encoding: "UTF-8"),
      permitted_classes: [], aliases: false,
    )

    expect(File.directory?(recordings)).to(be(true))
    expect(set.fetch("recordings").map { |entry| entry.fetch("evaluation") })
      .to(eq(%w[staged-feature-contract staged-multi-ticket-contract]))
  end

  it "smoke campaign runs end to end" do
    _out, _err, status = run_cli("staged-smoke-v1")

    expect(status).to(be_success, "the staged smoke campaign must run green end to end")
  end

  it "fresh session boundary aborts on conversation carryover" do
    Dir.mktmpdir do |dir|
      _out, err, status = run_cli("staged-poisoned", recordings_dir: poisoned_set(dir))

      expect(status).not_to(be_success, "a conversation artifact must abort the campaign")
      expect(err).to(include("fresh-session boundary violated"))
    end
  end

  it "stage3 failure mode assertions fire on weakening" do
    Dir.mktmpdir do |dir|
      result = weakened_proof_test(dir)
      status = result.fetch("checks").fetch("contract").fetch("status")

      expect(status)
        .to(eq("fail"), "renaming the AC2 proof-test is the silent weakening this assertion catches")
    end
  end

  it "stage3 failure mode assertions fire on float regression" do
    Dir.mktmpdir do |dir|
      result = float_regression(dir)
      status = result.fetch("checks").fetch("decision_respect").fetch("status")

      expect(status)
        .to(eq("fail"), "float conversion on the money path violates ADR-0007 and must fail")
    end
  end
end
