# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe("RoutingCampaignEvidenceIntegritySystem") do
  it "verifier enforces raw run cardinality and preflight" do
    source = File.read(File.join(ROOT_DIR, "bin", "routing-campaign-evidence-verify"),
                       encoding: "UTF-8")

    expect(source).to(include("raw_artifact_keys.length"))
    expect(source).to(include('artifacts.key?("preflight")'))
  end

  it "verifier accepts 69 hashed raw artifacts" do
    Dir.mktmpdir("campaign-evidence") do |dir|
      campaign_path = File.join(dir, "campaign.json")
      report_path = File.join(dir, "routing-report.json")
      campaign = build_complete_campaign(dir)
      File.write(campaign_path, "#{JSON.pretty_generate(campaign)}\n", encoding: "UTF-8")

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-analyze"),
        campaign_path,
        "--output", report_path,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      report = JSON.parse(File.read(report_path, encoding: "UTF-8"))

      artifact_paths = {
        "campaign" => campaign_path,
        "routing_report" => report_path,
      }
      %w[routing_contract skill_manifest campaign_manifest routing_cases result_schema
         campaign_intake_schema preflight].each do |key|
        path = File.join(dir, "#{key}.txt")
        File.write(path, key)
        artifact_paths[key] = path
      end

      campaign_config = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CAMPAIGN.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
      case_count = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      ).fetch("cases").length
      repetitions = campaign_config.fetch("execution").fetch("repetitions").to_i
      expected_runs = case_count * repetitions

      expected_runs.times do |index|
        path = File.join(dir, "raw-#{index + 1}.json")
        File.write(path, "{}")
        artifact_paths["raw_case_#{index + 1}"] = path
      end

      artifacts = artifact_paths.transform_values do |path|
        {
          "path" => path,
          "sha256" => Digest::SHA256.file(path).hexdigest,
          "bytes" => File.size(path),
        }
      end

      evidence = {
        "protocol_version" => 1,
        "evidence" => "skill-routing-campaign-v1",
        "campaign" => campaign_config.fetch("id"),
        "campaign_version" => campaign_config.fetch("version"),
        "routing_case_count" => case_count,
        "requested_repetitions" => repetitions,
        "requested_runs" => expected_runs,
        "completed_runs" => expected_runs,
        "repository" => { "git_sha" => "abc", "worktree_clean" => true },
        "agent" => campaign.fetch("agent"),
        "campaign_metrics" => campaign.fetch("metrics"),
        "analysis" => report.fetch("summary"),
        "artifacts" => artifacts,
        "intake" => { "verified" => true },
        "replay" => { "campaign_runner" => "bin/routing-campaign" },
      }

      evidence_path = File.join(dir, "evidence.json")
      File.write(evidence_path, JSON.pretty_generate(evidence))
      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-campaign-evidence-verify"),
        evidence_path,
        "--check-files",
        chdir: ROOT_DIR,
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(stdout).to(include("#{expected_runs}/#{expected_runs}"))
    end
  end

  it "archive invokes campaign evidence verifier" do
    source = File.read(File.join(ROOT_DIR, "bin", "routing-archive"), encoding: "UTF-8")

    expect(source).to(include("routing-campaign-evidence-verify"))
  end

  it "import invokes campaign evidence verifier" do
    source = File.read(File.join(ROOT_DIR, "bin", "routing-campaign-import"), encoding: "UTF-8")

    expect(source).to(include("routing-campaign-evidence-verify"))
  end

  it "packager rejects tampered analysis report" do
    Dir.mktmpdir("routing-analysis-integrity") do |dir|
      campaign_path = File.join(dir, "campaign.json")
      preflight_path = File.join(dir, "preflight.json")
      report_path = File.join(dir, "routing-report.json")

      campaign = build_complete_campaign(dir)
      File.write(campaign_path, "#{JSON.pretty_generate(campaign)}\n", encoding: "UTF-8")
      File.write(preflight_path, "#{JSON.pretty_generate(build_preflight(campaign))}\n",
                 encoding: "UTF-8")

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-analyze"),
        campaign_path,
        "--output", report_path,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      report = JSON.parse(File.read(report_path, encoding: "UTF-8"))
      report.fetch("summary")["primary_accuracy"] = 0.0
      File.write(report_path, "#{JSON.pretty_generate(report)}\n", encoding: "UTF-8")

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-campaign-evidence"),
        dir,
        chdir: ROOT_DIR,
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("routing analysis report does not match recomputed campaign analysis"))
    end
  end

  private

  def load_yaml(relative_path)
    YAML.safe_load(
      File.read(File.join(ROOT_DIR, relative_path), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
  end

  def sha256(relative_path)
    Digest::SHA256.file(File.join(ROOT_DIR, relative_path)).hexdigest
  end

  def repetitions_for(campaign_config)
    campaign_config.fetch("execution").fetch("repetitions").to_i
  end

  def routing_inputs
    {
      "manifest_sha256" => sha256("skill-manifest.yml"),
      "campaign_manifest_sha256" => sha256("router/ROUTING_CAMPAIGN.yml"),
      "routing_cases_sha256" => sha256("router/ROUTING_CASES.yml"),
      "routing_contract_sha256" => sha256("router/ROUTING.md"),
    }
  end

  def build_complete_campaign(dir)
    cases = load_yaml("router/ROUTING_CASES.yml").fetch("cases")
    campaign_config = load_yaml("router/ROUTING_CAMPAIGN.yml")
    repetitions = repetitions_for(campaign_config)
    results, confusion_matrix = build_case_results(dir, cases, repetitions)

    campaign_document(cases, campaign_config, repetitions, results, confusion_matrix)
  end

  def build_case_results(dir, cases, repetitions)
    results = {}
    confusion_matrix = {}

    cases.each do |entry|
      primary = entry.fetch("primary_skills").first
      results[entry.fetch("id")] = build_case_result(dir, entry, repetitions)
      confusion_matrix[primary] = { primary => repetitions }
    end

    [results, confusion_matrix]
  end

  def build_case_result(dir, entry, repetitions)
    primary = entry.fetch("primary_skills").first
    secondary = Array(entry.fetch("secondary_skills"))
    runs = Array.new(repetitions) do |index|
      build_run(dir, entry, index + 1, primary, secondary)
    end

    case_result_payload(entry.fetch("id"), repetitions, primary, runs)
  end

  def build_run(dir, entry, run_number, primary, secondary)
    run_dir = File.join(dir, entry.fetch("id"), "run-#{run_number}")
    FileUtils.mkdir_p(run_dir)
    raw_result_file = write_run_result(run_dir, primary, secondary)

    run_payload(entry, run_number, primary, secondary, raw_result_file)
  end

  def write_run_result(run_dir, primary, secondary)
    raw_result_file = File.join(run_dir, "result.json")
    result = { "primary_skill" => primary, "secondary_skills" => secondary, "reason" => "fixture" }
    File.write(raw_result_file, "#{JSON.pretty_generate(result)}\n", encoding: "UTF-8")
    raw_result_file
  end

  def run_payload(entry, run_number, primary, secondary, raw_result_file)
    {
      "run_number" => run_number,
      "status" => "completed",
      "expected" => expected_run(entry, primary, secondary),
      "observed" => {
        "primary_skill" => primary,
        "secondary_skills" => secondary,
        "reason" => "fixture",
      },
      "scoring" => run_scoring,
      "validation_errors" => [],
      "raw_result_file" => raw_result_file,
    }
  end

  def expected_run(entry, primary, secondary)
    {
      "primary_skill" => primary,
      "secondary_skills" => secondary,
      "boundary" => entry.fetch("boundary"),
    }
  end

  def run_scoring
    {
      "primary_accuracy" => true,
      "secondary_recall" => 1.0,
      "unexpected_secondary_count" => 0,
    }
  end

  def case_result_payload(case_id, repetitions, primary, runs)
    {
      "case_id" => case_id,
      "requested_repetitions" => repetitions,
      "completed_repetitions" => repetitions,
      "complete" => true,
      "expected_primary_skill" => primary,
      "runs" => runs,
    }
  end

  def campaign_document(cases, campaign_config, repetitions, results, confusion_matrix)
    {
      "protocol_version" => 1,
      "evaluation" => "skill-routing-v1",
      "campaign" => campaign_config.fetch("id"),
      "campaign_version" => campaign_config.fetch("version"),
      "routing_contract" => File.join(ROOT_DIR, "router", "ROUTING.md"),
      "agent" => agent_payload,
      "routing_case_count" => cases.length,
      "requested_repetitions" => repetitions,
      "requested_runs" => cases.length * repetitions,
      "completed_runs" => cases.length * repetitions,
      "complete" => true,
      "execution" => { "checkpointed" => true, "mode" => "fixture" },
      "routing_inputs" => routing_inputs,
      "metrics" => campaign_metrics,
      "confusion_matrix" => confusion_matrix,
      "cases" => results,
    }
  end

  def agent_payload
    {
      "provider" => "ollama",
      "model" => "fixture-model",
      "model_version" => "fixture-digest",
      "tool_mode" => "local-filesystem",
    }
  end

  def campaign_metrics
    {
      "primary_accuracy" => 1.0,
      "secondary_recall" => 1.0,
      "average_unexpected_secondary_count" => 0.0,
    }
  end

  def build_preflight(campaign)
    campaign_config = load_yaml("router/ROUTING_CAMPAIGN.yml")
    cases = load_yaml("router/ROUTING_CASES.yml").fetch("cases")
    git_sha, git_status = Open3.capture2("git", "-C", ROOT_DIR, "rev-parse", "HEAD")
    raise(StandardError, "unable to resolve Git SHA") unless git_status.success?

    {
      "protocol_version" => 1,
      "preflight" => "skill-routing-preflight-v1",
      "campaign" => preflight_campaign(campaign_config, cases, campaign),
      "runtime" => preflight_runtime(campaign),
      "execution" => preflight_execution,
      "repository" => preflight_repository(git_sha),
    }
  end

  def preflight_campaign(campaign_config, cases, campaign)
    {
      "id" => campaign_config.fetch("id"),
      "version" => campaign_config.fetch("version"),
      "evaluation_set" => campaign_config.fetch("evaluation_set"),
      "case_count" => cases.length,
      "repetitions" => campaign.fetch("requested_repetitions"),
      "expected_runs" => campaign.fetch("requested_runs"),
    }
  end

  def preflight_runtime(campaign)
    {
      "provider" => "ollama",
      "url" => "http://fixture",
      "version" => { "version" => "fixture" },
      "model" => {
        "name" => campaign.dig("agent", "model"),
        "digest" => campaign.dig("agent", "model_version"),
        "size" => 1,
        "modified_at" => "fixture",
      },
    }
  end

  def preflight_execution
    {
      "timeout_seconds" => 1,
      "fresh_workspace_per_run" => true,
      "same_command_for_all_runs" => true,
    }
  end

  def preflight_repository(git_sha)
    {
      "git_sha" => git_sha.strip,
      "manifest_sha256" => sha256("skill-manifest.yml"),
      "campaign_manifest_sha256" => sha256("router/ROUTING_CAMPAIGN.yml"),
      "routing_cases_sha256" => sha256("router/ROUTING_CASES.yml"),
      "routing_contract_sha256" => sha256("router/ROUTING.md"),
    }
  end

  public

  it "validator executes this system test" do
    source = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(source).to(include("test/routing_campaign_evidence_integrity_system_test.rb"))
  end
end
