# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "fileutils"
require "tmpdir"

RSpec.describe "RoutingBenchmarkHistorySystem" do
  ROOT_d46ffa = File.expand_path("..", __dir__)

  it "history indexes campaign archives without ranking" do
    Dir.mktmpdir("routing-history") do |dir|
      archive = File.join(dir, "skill-routing-public-v1", "model-a", "sha")
      FileUtils.mkdir_p(archive)
      File.write(
        File.join(archive, "ARCHIVE_MANIFEST.json"),
        JSON.generate(
          "archive_id" => "skill-routing-public-v1/model-a/sha",
          "captured_at" => "2026-09-23T00:00:00Z",
          "evidence_type" => "skill-routing-campaign-v1",
          "repository" => { "git_sha" => "sha", "worktree_clean" => true },
          "agent" => { "provider" => "ollama", "model" => "model-a" },
          "campaign_metrics" => { "primary_accuracy" => 0.5, "secondary_recall" => 0.4 },
          "requested_runs" => 42,
          "completed_runs" => 42,
          "analysis" => {},
          "artifacts" => { "campaign" => {} }
        )
      )
      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, File.join(ROOT_d46ffa, "bin", "routing-history"), dir, chdir: ROOT_d46ffa
      )

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      history = JSON.parse(stdout)

      expect(history.fetch("campaign_count")).to eq(1)
    end
  end

  it "model report declares descriptive only" do
    source = File.read(File.join(ROOT_d46ffa, "bin", "routing-model-matrix-report"),
                       encoding: "UTF-8")

    expect(source).to include('"comparison" => "descriptive-only"')
    expect(source).not_to include("winner")
    expect(source).not_to include("ranking")
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_d46ffa, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_benchmark_history_system_test.rb")
  end
end
