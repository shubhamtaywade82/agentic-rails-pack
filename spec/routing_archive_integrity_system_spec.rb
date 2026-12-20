# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingArchiveIntegritySystem") do
  let(:verifier) { File.join(ROOT_DIR, "bin", "routing-archive-verify") }

  def run_verifier(archive_dir)
    Open3.capture3(RbConfig.ruby, verifier, archive_dir, chdir: ROOT_DIR)
  end

  it "verifier accepts intact campaign archive" do
    Dir.mktmpdir("routing-archive") do |dir|
      archive = build_archive(dir)
      stdout, stderr, status = run_verifier(archive)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(stdout).to(include("Routing evidence archive verification passed."))
    end
  end

  it "verifier rejects tampered archived artifact" do
    Dir.mktmpdir("routing-archive") do |dir|
      archive = build_archive(dir)
      artifact = File.join(archive, "artifacts", "raw-result.json")
      File.write(artifact, "tampered", encoding: "UTF-8")

      _stdout, stderr, status = run_verifier(archive)

      expect(status).not_to(be_success)
      expect(stderr).to(include("artifact raw_result SHA-256 mismatch"))
    end
  end

  it "verifier rejects manifest artifact path escape" do
    Dir.mktmpdir("routing-archive") do |dir|
      archive = build_archive(dir)
      manifest_path = File.join(archive, "ARCHIVE_MANIFEST.json")
      manifest = JSON.parse(File.read(manifest_path, encoding: "UTF-8"))
      manifest.fetch("artifacts").fetch("raw_result")["archive_path"] = "../outside.json"
      File.write(manifest_path, "#{JSON.pretty_generate(manifest)}\n", encoding: "UTF-8")

      _stdout, stderr, status = run_verifier(archive)

      expect(status).not_to(be_success)
      expect(stderr).to(include("archive path must be relative and stay within archive"))
    end
  end

  it "verifier rejects symlinked artifact directory" do
    Dir.mktmpdir("routing-archive") do |dir|
      archive = build_archive(dir)
      outside = File.join(dir, "outside")
      FileUtils.mkdir_p(outside)
      FileUtils.rm_rf(File.join(archive, "artifacts"))
      File.symlink(outside, File.join(archive, "artifacts"))

      _stdout, stderr, status = run_verifier(archive)

      expect(status).not_to(be_success)
      expect(stderr).to(include("archive path traverses a symlink"))
    end
  end

  it "verifier rejects tampered evidence" do
    Dir.mktmpdir("routing-archive") do |dir|
      archive = build_archive(dir)
      evidence_path = File.join(archive, "evidence.json")
      evidence = JSON.parse(File.read(evidence_path, encoding: "UTF-8"))
      evidence["analysis"]["primary_accuracy"] = 0.0
      File.write(evidence_path, "#{JSON.pretty_generate(evidence)}\n", encoding: "UTF-8")

      _stdout, stderr, status = run_verifier(archive)

      expect(status).not_to(be_success)
      expect(stderr).to(include("source evidence SHA-256 mismatch"))
    end
  end

  it "archive writer self verifies and release gate verifies supplied archive" do
    archive_source = File.read(File.join(ROOT_DIR, "bin", "routing-archive"), encoding: "UTF-8")
    release_source = File.read(File.join(ROOT_DIR, "bin", "routing-release-check"),
                               encoding: "UTF-8")

    expect(archive_source).to(include("routing-archive-verify"))
    expect(release_source).to(include("ARCHIVE_VERIFIER"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_archive_integrity_system_test.rb"))
  end

  private

  def build_archive(root)
    archive = File.join(root, "skill-routing-public-v1", "fixture-model", "abc123")
    artifact_path = write_artifact(archive)
    evidence = evidence_document(artifact_path)
    evidence_path = write_evidence(archive, evidence)
    manifest = manifest_document(evidence, artifact_path, evidence_path)
    File.write(
      File.join(archive, "ARCHIVE_MANIFEST.json"),
      "#{JSON.pretty_generate(manifest)}\n",
      encoding: "UTF-8",
    )

    archive
  end

  def write_artifact(archive)
    artifact_dir = File.join(archive, "artifacts")
    FileUtils.mkdir_p(artifact_dir)

    artifact_path = File.join(artifact_dir, "raw-result.json")
    File.write(artifact_path, "{}\n", encoding: "UTF-8")
    artifact_path
  end

  def evidence_document(artifact_path)
    {
      "protocol_version" => 1,
      "evidence" => "skill-routing-campaign-v1",
      "campaign" => "skill-routing-public-v1",
      "campaign_version" => 1,
      "repository" => { "git_sha" => "abc123", "worktree_clean" => true },
      "agent" => { "provider" => "ollama", "model" => "fixture-model" },
      "campaign_metrics" => {
        "primary_accuracy" => 1.0,
        "secondary_recall" => 1.0,
        "average_unexpected_secondary_count" => 0.0,
      },
      "analysis" => { "primary_accuracy" => 1.0 },
      "requested_runs" => 1,
      "completed_runs" => 1,
      "artifacts" => {
        "raw_result" => {
          "path" => "/source/raw-result.json",
          "sha256" => Digest::SHA256.file(artifact_path).hexdigest,
          "bytes" => File.size(artifact_path),
        },
      },
    }
  end

  def write_evidence(archive, evidence)
    evidence_path = File.join(archive, "evidence.json")
    File.write(evidence_path, "#{JSON.pretty_generate(evidence)}\n", encoding: "UTF-8")
    evidence_path
  end

  def manifest_document(evidence, artifact_path, evidence_path)
    evidence_sha = Digest::SHA256.file(evidence_path).hexdigest
    artifact_sha = Digest::SHA256.file(artifact_path).hexdigest
    {
      "protocol_version" => 1,
      "archive" => "skill-routing-evidence-archive-v1",
      "archive_id" => "skill-routing-public-v1/fixture-model/abc123",
      "source_evidence" => {
        "path" => "/source/evidence.json",
        "sha256" => evidence_sha,
        "archive_path" => "evidence.json",
      },
      "repository" => evidence["repository"],
      "agent" => evidence["agent"],
      "evidence_type" => evidence["evidence"],
      "campaign_metrics" => evidence["campaign_metrics"],
      "requested_runs" => evidence["requested_runs"],
      "completed_runs" => evidence["completed_runs"],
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
