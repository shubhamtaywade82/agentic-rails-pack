# frozen_string_literal: true

require "fileutils"
require "json"
require "rspec"
require "open3"
require "tmpdir"

module DocumentationAuditSupport
  AUDIT = File.join(ROOT_DIR, "scripts", "audit_documentation_consistency.rb")

  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  # Builds a temporary repository root from the real documents, applying
  # per-file edits, and returns the audit's [stderr, status].
  def audit_with(edits = {})
    Dir.mktmpdir("documentation-consistency") do |dir|
      copy_repository_inputs(dir)
      write_audited_documents(dir, edits)
      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, AUDIT, "--root", dir,
                                               chdir: ROOT_DIR)
      [stderr, status]
    end
  end

  def write_audited_documents(dir, edits)
    audited_documents.each do |path|
      text = source(path)
      text = edits[path].call(text) if edits.key?(path)
      File.write(File.join(dir, path), text, encoding: "UTF-8")
    end
  end

  def copy_repository_inputs(dir)
    %w[skills patterns evals test router].each do |path|
      FileUtils.cp_r(File.join(ROOT_DIR, path), dir)
    end
    FileUtils.mkdir_p(File.join(dir, "docs"))
    FileUtils.cp_r(File.join(ROOT_DIR, "docs", "releases"), File.join(dir, "docs"))
    FileUtils.mkdir_p(File.join(dir, "bin"))
    FileUtils.mkdir_p(File.join(dir, "benchmarks", "rails"))
  end

  def audited_documents
    %w[README.md RELEASE.md CHANGELOG.md skill-manifest.yml CLAUDE.md AGENTS.md
       docs/IMPLEMENTATION_HANDOFF.md docs/ITERATIONS.md
       docs/PUBLISHING.md docs/RAILS_BENCHMARK_COVERAGE.md
       benchmarks/rails/campaign.yml benchmarks/rails/fixtures.yml
       docs/INSTALLATION.md bin/install]
  end
end

RSpec.describe("DocumentationConsistency") do
  include DocumentationAuditSupport

  describe "DocumentationConsistencySystemTest" do
    it "test_documentation_audit_is_registered_and_executable" do
      script = source("scripts/audit_documentation_consistency.rb")

      expect(script).to(include("CHANGELOG.md"))
      expect(script).to(include("IMPLEMENTATION_HANDOFF.md"))
      expect(script).to(include("evaluation_count"))
      expect(script).to(include("Current milestone"))
      expect(script).to(include("ITERATIONS.md"))
      expect(script).to(include("docs/INSTALLATION.md"))
      expect(script).to(include("canonical_release"))
    end

    it "test_documentation_audit_passes_current_repository_state" do
      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, DocumentationAuditSupport::AUDIT, chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(stdout).to(include("Documentation consistency audit passed."))
    end

    it "test_validator_invokes_this_system_test" do
      expect(source("bin/validate")).to(include("test/documentation_consistency_system_test.rb"))
    end
  end

  describe "DocumentationDriftSystemTest" do
    it "test_documentation_audit_detects_stale_routing_campaign_run_count" do
      stderr, status = audit_with(
        # Off by one from whatever the current documented count is.
        "docs/IMPLEMENTATION_HANDOFF.md" => lambda do |text|
          text.sub(/(\d+) public cases × 3 repetitions = \d+/) do
            stale = Regexp.last_match(1).to_i + 1
            "#{stale} public cases × 3 repetitions = #{stale * 3}"
          end
        end,
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("public routing campaign run-count documentation drift"))
    end

    it "test_documentation_audit_detects_stale_handoff_inventory" do
      stderr, status = audit_with(
        "docs/IMPLEMENTATION_HANDOFF.md" => lambda { |text|
          text.sub(/\d+ evaluation cases/, "1 evaluation cases")
        },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("IMPLEMENTATION_HANDOFF.md"))
    end

    it "test_documentation_audit_rejects_iteration_history_in_readme" do
      stderr, status = audit_with("README.md" => lambda { |text|
        "#{text}\n## Iteration 131 — Something\n"
      })

      expect(status).not_to(be_success)
      expect(stderr).to(include("README.md mentions iterations"))
    end

    it "test_documentation_audit_requires_ordered_iterations_with_latest_section" do
      stderr, status = audit_with(
        "docs/ITERATIONS.md" => lambda do |text|
          text.sub(/^## Iteration 41 — /, "## Iteration 999 — ")
              .sub(/^## Iteration (\d+) — (?!.*^## Iteration)/m, "## Iteration 0 — ")
        end,
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("not in ascending order"))
      expect(stderr).to(include("has no section for Iteration"))
    end

    it "test_documentation_audit_detects_stale_release_inventory" do
      stderr, status = audit_with(
        "RELEASE.md" => lambda { |text|
          text.sub(/\d+ agent-executable skills/, "91 agent-executable skills")
        },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("RELEASE.md skills count drift"))
    end

    it "test_documentation_audit_detects_stale_quick_start_release" do
      stderr, status = audit_with("README.md" => ->(text) { text.gsub(/v\d+\.\d+\.\d+/, "v1.1.0") })

      expect(status).not_to(be_success)
      expect(stderr).to(include("README.md references stale release v1.1.0"))
    end

    it "test_documentation_audit_detects_stale_installation_ref" do
      stderr, status = audit_with(
        "docs/INSTALLATION.md" => ->(text) { text.sub(/--ref v\d+\.\d+\.\d+/, "--ref v1.0.0") },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("docs/INSTALLATION.md references stale release v1.0.0"))
    end

    it "test_documentation_audit_requires_a_release_reference" do
      stderr, status = audit_with("README.md" => ->(text) { text.gsub(/v\d+\.\d+\.\d+/, "vX.Y.Z") })

      expect(status).not_to(be_success)
      expect(stderr).to(include("README.md names no release version"))
    end

    it "test_documentation_audit_detects_stale_pattern_count_in_current_docs" do
      stderr, status = audit_with(
        "docs/PUBLISHING.md" => ->(text) { text.sub("430-pattern catalog", "446-pattern catalog") },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("docs/PUBLISHING.md states [446] for implementation patterns"))
    end

    it "test_documentation_audit_detects_stale_rails_campaign_inventory" do
      stderr, status = audit_with(
        "docs/RAILS_BENCHMARK_COVERAGE.md" => lambda { |text|
          text.sub("**280 cases**", "**268 cases**")
        },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("docs/RAILS_BENCHMARK_COVERAGE.md states [268] for Rails cases"))
    end

    it "test_documentation_audit_detects_stale_routing_inventory_in_publishing_guide" do
      stderr, status = audit_with(
        "docs/PUBLISHING.md" => lambda { |text|
          text.sub("50 cases × 3 repetitions = 150", "33 cases × 3 repetitions = 99")
        },
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("docs/PUBLISHING.md states [33, 3, 99] for routing campaign"))
    end
  end
end
