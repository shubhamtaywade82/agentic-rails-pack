# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("RoutingReleaseBundleSystem") do
  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  it "release scripts parse as ruby" do
    %w[
      bin/routing-hidden-benchmark-receipt-verify
      bin/routing-release-bundle
      bin/routing-release-bundle-verify
    ].each do |path|
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, "-c", File.join(ROOT_DIR, path),
                                               chdir: ROOT_DIR)

      expect(status).to(be_success, "#{path}: #{stderr}")
    end
  end

  it "hidden receipt has standalone verifier" do
    script = source("bin/routing-hidden-benchmark-receipt-verify")

    expect(script).to(include("external-only"))
    expect(script).to(include("gold_labels"))
    expect(script).to(include("artifact"))
  end

  it "hidden receipt verifier accepts intact receipt and rejects tamper" do
    Dir.mktmpdir("hidden-receipt") do |dir|
      artifact = File.join(dir, "artifact.json")
      File.write(artifact, '{"runs":1}', encoding: "UTF-8")
      receipt = {
        "protocol_version" => 1,
        "receipt" => "skill-routing-hidden-benchmark-intake-v1",
        "benchmark" => "skill-routing-hidden-v1",
        "verification" => {
          "passed" => true,
          "source" => "external-only",
          "repository_storage" => "forbidden",
          "gold_labels_in_repository" => false,
          "hidden_cases_in_repository" => false,
        },
        "external_execution" => {
          "case_count" => 1,
          "repetitions" => 1,
          "completed_runs" => 1,
          "provider" => "ollama",
          "model" => "external-model",
        },
        "artifact" => {
          "path" => artifact,
          "sha256" => Digest::SHA256.file(artifact).hexdigest,
          "bytes" => File.size(artifact),
        },
      }
      receipt_path = File.join(dir, "receipt.json")
      File.write(receipt_path, JSON.pretty_generate(receipt), encoding: "UTF-8")
      verifier = File.join(ROOT_DIR, "bin", "routing-hidden-benchmark-receipt-verify")

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, verifier, receipt_path, "--check-files", chdir: ROOT_DIR
      )

      expect(status).to(be_success, stderr)

      File.write(artifact, '{"runs":2}', encoding: "UTF-8")
      _stdout, mismatch_stderr, mismatch_status = Open3.capture3(
        RbConfig.ruby, verifier, receipt_path, "--check-files", chdir: ROOT_DIR
      )

      expect(mismatch_status).not_to(be_success)
      expect(mismatch_stderr).to(include("artifact SHA-256 mismatch"))
    end
  end

  it "release bundle requires public evidence" do
    script = source("bin/routing-release-bundle")

    expect(script).to(include("--public-evidence"))
    expect(script).to(include("routing-release-check"))
    expect(script).to(include("routing-campaign-evidence-verify"))
  end

  it "release bundle can include matrix and hidden receipt" do
    script = source("bin/routing-release-bundle")

    expect(script).to(include("--matrix-evidence"))
    expect(script).to(include("--hidden-receipt"))
    expect(script).to(include("routing-model-matrix-evidence-verify"))
    expect(script).to(include("routing-hidden-benchmark-receipt-verify"))
  end

  it "release bundle self verifies after creation" do
    script = source("bin/routing-release-bundle")

    expect(script).to(include("routing-release-bundle-verify"))
    expect(script).to(include("RELEASE_MANIFEST.json"))
  end

  it "release check accepts a finished bundle" do
    script = source("bin/routing-release-check")

    expect(script).to(include("--bundle"))
    expect(script).to(include("routing-release-bundle-verify"))
  end

  it "release bundle verifier requires public component" do
    script = source("bin/routing-release-bundle-verify")

    expect(script).to(include("public release component is required"))
  end

  it "release bundle verifier binds public evidence to archive identity" do
    script = source("bin/routing-release-bundle-verify")

    expect(script).to(include("source_evidence"))
    expect(script).to(include("archive evidence hash does not match bundled public evidence"))
    expect(script).to(include("archive campaign does not match bundled public evidence"))
    expect(script).to(include("archive repository SHA does not match bundled public evidence"))
    expect(script).to(include("archive agent identity does not match bundled public evidence"))
  end

  it "release bundle verifier rechecks every component" do
    script = source("bin/routing-release-bundle-verify")

    expect(script).to(include("public campaign evidence verification failed"))
    expect(script).to(include("routing-model-matrix-evidence-verify"))
    expect(script).to(include("routing-hidden-benchmark-receipt-verify"))
    expect(script).to(include("SHA-256 mismatch"))
  end

  it "release bundle binds optional matrix evidence to public release identity" do
    script = source("bin/routing-release-bundle-verify")

    expect(script).to(include("matrix campaign does not match public campaign"))
    expect(script).to(include("matrix repository SHA does not match public evidence"))
  end

  it "release bundle preserves external hidden boundary" do
    script = source("bin/routing-release-bundle-verify")

    expect(script).to(include("HIDDEN_RECEIPT_VERIFIER"))
    expect(script).to(include("hidden benchmark receipt verification failed"))
  end

  it "validator executes this system test" do
    expect(source("bin/validate")).to(include("test/routing_release_bundle_system_test.rb"))
  end
end
