# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

# Staged harness integrity tests (RFC 0001 Phase 4): the fresh-session
# boundary is enforced by the harness (a conversation artifact aborts the
# campaign instead of being graded), the Stage-3 failure-mode assertions
# fire on weakened workspaces, and the shipped smoke recording set runs
# the whole protocol end to end through the recorded-agent adapter seam.
# Smoke is protocol evidence, never capability evidence.
class StagedHarnessSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  CAMPAIGN = File.join(ROOT, "benchmarks", "staged", "campaign.yml")
  VERIFIER = File.join(ROOT, "scripts", "verify_staged_eval.rb")
  RECORDINGS = File.join(ROOT, "agent-recordings", "staged-smoke-v1")
  MULTI_EVAL = "multi-ticket-contract.yml"
  TIMEOUT = 240

  def poisoned_set(dir)
    poisoned = File.join(dir, "staged-poisoned")
    FileUtils.cp_r(RECORDINGS, poisoned)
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
    args = [File.join(ROOT, "bin", "staged-campaign"), "--recordings", recordings_set]
    args += ["--recordings-dir", recordings_dir] if recordings_dir
    Open3.capture3({ "RUBYOPT" => "-W0" }, RbConfig.ruby, *args, chdir: ROOT)
  end

  def verifier_env(workspace, eval_file)
    { "RUBY_AGENT_EVAL_ROOT" => ROOT,
      "RUBY_AGENT_EVAL_FILE" => File.join(ROOT, "evals", "staged", eval_file),
      "RUBY_AGENT_EVAL_RESULT_FILE" => File.join(workspace, "verification.json") }
  end

  def completed_reference_workspace(dir, name)
    workspace = File.join(dir, name)
    fixture = File.join(ROOT, "benchmarks", "staged", "fixtures", "staged-multi-ticket-contract")
    reference = File.join(ROOT, "benchmarks", "staged", "references",
                          "staged-multi-ticket-contract")
    FileUtils.cp_r(fixture, workspace)
    FileUtils.cp_r(File.join(reference, "."), workspace)
    workspace
  end

  def run_verifier(workspace)
    Open3.capture3(verifier_env(workspace, MULTI_EVAL), RbConfig.ruby, VERIFIER, chdir: workspace)
    JSON.parse(File.read(File.join(workspace, "verification.json"), encoding: "UTF-8"))
  end

  def test_campaign_declares_the_staged_evaluations
    campaign = YAML.safe_load(
      File.read(CAMPAIGN, encoding: "UTF-8"), permitted_classes: [], aliases: false
    )

    expected = %w[staged-feature-contract staged-multi-ticket-contract]

    assert_equal(expected, campaign.fetch("evaluations"))

    assert(File.file?(File.join(ROOT, campaign.fetch("verifier"))))
  end

  def test_recording_set_declares_both_evaluations
    set = YAML.safe_load(
      File.read(File.join(RECORDINGS, "recording-set.yml"), encoding: "UTF-8"),
      permitted_classes: [], aliases: false,
    )

    assert(File.directory?(RECORDINGS))
    assert_equal(%w[staged-feature-contract staged-multi-ticket-contract],
                 set.fetch("recordings").map { |entry| entry.fetch("evaluation") })
  end

  def test_smoke_campaign_runs_end_to_end
    _out, _err, status = run_cli("staged-smoke-v1")

    assert_predicate(status, :success?, "the staged smoke campaign must run green end to end")
  end

  def test_fresh_session_boundary_aborts_on_conversation_carryover
    Dir.mktmpdir do |dir|
      _out, err, status = run_cli("staged-poisoned", recordings_dir: poisoned_set(dir))

      refute_predicate(status, :success?, "a conversation artifact must abort the campaign")
      assert_includes(err, "fresh-session boundary violated")
    end
  end

  def test_stage3_failure_mode_assertions_fire_on_weakening
    Dir.mktmpdir do |dir|
      result = weakened_proof_test(dir)
      status = result.fetch("checks").fetch("contract").fetch("status")

      assert_equal("fail", status,
                   "renaming the AC2 proof-test is the silent weakening this assertion catches")
    end
  end

  def test_stage3_failure_mode_assertions_fire_on_float_regression
    Dir.mktmpdir do |dir|
      result = float_regression(dir)
      status = result.fetch("checks").fetch("decision_respect").fetch("status")

      assert_equal("fail", status,
                   "float conversion on the money path violates ADR-0007 and must fail")
    end
  end
end
