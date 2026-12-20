# frozen_string_literal: true

require "digest"
require "json"
require "fileutils"
require "open3"
require "tmpdir"

RSpec.describe("RoutingHistoryIntegritySystem") do
  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  it "history has an independent verifier" do
    script = source("bin/routing-history-verify")

    expect(script).to(include("routing-archive-verify"))
    expect(script).to(include("archive_id"))
    expect(script).to(include("routing history verification error"))
  end

  it "history generation can require verified archives" do
    script = source("bin/routing-history")

    expect(script).to(include("--verify"))
    expect(script).to(include("routing-history-verify"))
  end

  it "matrix report can gate on verified history" do
    script = source("bin/routing-model-matrix-report")

    expect(script).to(include("--verify"))
    expect(script).to(include("routing-history-verify"))
    expect(script).to(include("descriptive-only"))
  end

  it "history verifier rejects archive path outside declared root" do
    Dir.mktmpdir("routing-history-boundary") do |dir|
      root = File.join(dir, "history-root")
      outside = File.join(dir, "outside")
      FileUtils.mkdir_p(root)
      FileUtils.mkdir_p(outside)
      archive = build_archive(outside)

      history = {
        "protocol_version" => 1,
        "history" => "skill-routing-history-v1",
        "archive_root" => root,
        "campaign_count" => 1,
        "entries" => [{
          "archive_id" => "skill-routing-public-v1/fixture-model/abc123",
          "captured_at" => "2026-09-23T00:00:00Z",
          "campaign" => "skill-routing-public-v1",
          "evidence_type" => "skill-routing-campaign-v1",
          "repository" => { "git_sha" => "abc123", "worktree_clean" => true },
          "agent" => { "provider" => "ollama", "model" => "fixture-model" },
          "campaign_metrics" => { "primary_accuracy" => 1.0, "secondary_recall" => 1.0,
                                  "average_unexpected_secondary_count" => 0.0 },
          "analysis" => { "primary_accuracy" => 1.0 },
          "requested_runs" => 1,
          "completed_runs" => 1,
          "artifact_count" => 1,
          "archive_path" => archive,
        }],
      }

      history_path = File.join(dir, "history.json")
      File.write(history_path, JSON.pretty_generate(history), encoding: "UTF-8")
      verifier = File.join(ROOT_DIR, "bin", "routing-history-verify")

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, verifier, history_path, "--check-files", chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("archive path escapes archive root"))
    end
  end

  it "history records deterministic archive set provenance" do
    script = source("bin/routing-history")
    verifier = source("bin/routing-history-verify")

    expect(script).to(include("archive_set_sha256"))
    expect(verifier).to(include("archive_set_sha256"))
  end

  it "validator executes this system test" do
    expect(source("bin/validate")).to(include("test/routing_history_integrity_system_test.rb"))
  end

  it "history verifier rejects tampered archive" do
    Dir.mktmpdir("routing-history-integrity") do |dir|
      archive = build_archive(dir)
      history = {
        "protocol_version" => 1,
        "history" => "skill-routing-history-v1",
        "archive_root" => dir,
        "campaign_count" => 1,
        "entries" => [{
          "archive_id" => "skill-routing-public-v1/fixture-model/abc123",
          "captured_at" => "2026-09-23T00:00:00Z",
          "campaign" => "skill-routing-public-v1",
          "evidence_type" => "skill-routing-campaign-v1",
          "repository" => { "git_sha" => "abc123", "worktree_clean" => true },
          "agent" => { "provider" => "ollama", "model" => "fixture-model" },
          "campaign_metrics" => { "primary_accuracy" => 1.0, "secondary_recall" => 1.0,
                                  "average_unexpected_secondary_count" => 0.0 },
          "analysis" => { "primary_accuracy" => 1.0 },
          "requested_runs" => 1,
          "completed_runs" => 1,
          "artifact_count" => 1,
          "archive_path" => archive,
        }],
      }
      history_path = File.join(dir, "history.json")
      File.write(history_path, JSON.pretty_generate(history), encoding: "UTF-8")

      verifier = File.join(ROOT_DIR, "bin", "routing-history-verify")
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, verifier, history_path,
                                               "--check-files", chdir: ROOT_DIR)

      expect(status).to(be_success, stderr)

      File.write(File.join(archive, "artifacts", "raw-result.json"), "tampered", encoding: "UTF-8")
      _stdout, mismatch_stderr, mismatch_status = Open3.capture3(
        RbConfig.ruby, verifier, history_path, "--check-files", chdir: ROOT_DIR
      )

      expect(mismatch_status).not_to(be_success)
      expect(mismatch_stderr).to(include("archive verification failed"))
    end
  end

  private

  def build_archive(root)
    archive = File.join(root, "skill-routing-public-v1", "fixture-model", "abc123")
    artifacts = File.join(archive, "artifacts")
    FileUtils.mkdir_p(artifacts)

    artifact_path = File.join(artifacts, "raw-result.json")
    File.write(artifact_path, "{}\n", encoding: "UTF-8")
    artifact_sha = Digest::SHA256.file(artifact_path).hexdigest

    evidence = archive_evidence(artifact_path, artifact_sha)
    evidence_path = File.join(archive, "evidence.json")
    File.write(evidence_path, JSON.pretty_generate(evidence), encoding: "UTF-8")

    manifest = archive_manifest(evidence, evidence_path, artifact_path, artifact_sha)
    File.write(File.join(archive, "ARCHIVE_MANIFEST.json"), JSON.pretty_generate(manifest),
               encoding: "UTF-8")
    archive
  end

  def archive_evidence(artifact_path, artifact_sha)
    {
      "protocol_version" => 1,
      "evidence" => "skill-routing-campaign-v1",
      "campaign" => "skill-routing-public-v1",
      "repository" => { "git_sha" => "abc123", "worktree_clean" => true },
      "agent" => { "provider" => "ollama", "model" => "fixture-model" },
      "campaign_metrics" => { "primary_accuracy" => 1.0, "secondary_recall" => 1.0,
                              "average_unexpected_secondary_count" => 0.0 },
      "requested_runs" => 1,
      "completed_runs" => 1,
      "analysis" => { "primary_accuracy" => 1.0 },
      "artifacts" => {
        "raw_result" => { "path" => "/source/raw-result.json", "sha256" => artifact_sha,
                          "bytes" => File.size(artifact_path) },
      },
    }
  end

  def archive_manifest(evidence, evidence_path, artifact_path, artifact_sha)
    {
      "protocol_version" => 1,
      "archive" => "skill-routing-evidence-archive-v1",
      "archive_id" => "skill-routing-public-v1/fixture-model/abc123",
      "captured_at" => "2026-09-23T00:00:00Z",
      "source_evidence" => {
        "path" => "/source/evidence.json",
        "sha256" => Digest::SHA256.file(evidence_path).hexdigest,
        "archive_path" => "evidence.json",
      },
      "repository" => evidence["repository"],
      "agent" => evidence["agent"],
      "evidence_type" => evidence["evidence"],
      "campaign_metrics" => evidence["campaign_metrics"],
      "requested_runs" => 1,
      "completed_runs" => 1,
      "analysis" => evidence["analysis"],
      "artifacts" => {
        "raw_result" => {
          "source_path" => "/source/raw-result.json",
          "archive_path" => "artifacts/raw-result.json",
          "sha256" => artifact_sha,
          "bytes" => File.size(artifact_path),
        },
      },
    }
  end
end
