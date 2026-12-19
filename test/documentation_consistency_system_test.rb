# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"

module DocumentationAuditSupport
  ROOT = File.expand_path("..", __dir__)
  AUDIT = File.join(ROOT, "scripts", "audit_documentation_consistency.rb")

  def source(path)
    File.read(File.join(ROOT, path), encoding: "UTF-8")
  end

  # Builds a temporary repository root from the real documents, applying
  # per-file edits, and returns the audit's [stderr, status].
  def audit_with(edits = {})
    Dir.mktmpdir("documentation-consistency") do |dir|
      copy_repository_inputs(dir)
      audited_documents.each do |path|
        text = source(path)
        text = edits[path].call(text) if edits.key?(path)
        File.write(File.join(dir, path), text, encoding: "UTF-8")
      end

      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, AUDIT, "--root", dir, chdir: ROOT)
      [stderr, status]
    end
  end

  def copy_repository_inputs(dir)
    %w[skills patterns evals test router].each { |path| FileUtils.cp_r(File.join(ROOT, path), dir) }
    FileUtils.mkdir_p(File.join(dir, "docs"))
    FileUtils.cp_r(File.join(ROOT, "docs", "releases"), File.join(dir, "docs"))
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

class DocumentationConsistencySystemTest < Minitest::Test
  include DocumentationAuditSupport

  def test_documentation_audit_is_registered_and_executable
    script = source("scripts/audit_documentation_consistency.rb")

    assert_includes(script, "CHANGELOG.md")
    assert_includes(script, "IMPLEMENTATION_HANDOFF.md")
    assert_includes(script, "evaluation_count")
    assert_includes(script, "Current milestone")
    assert_includes(script, "ITERATIONS.md")
    assert_includes(script, "docs/INSTALLATION.md")
    assert_includes(script, "canonical_release")
  end

  def test_documentation_audit_passes_current_repository_state
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, AUDIT, chdir: ROOT)

    assert_predicate(status, :success?, "#{stdout}\n#{stderr}")
    assert_includes(stdout, "Documentation consistency audit passed.")
  end

  def test_validator_invokes_this_system_test
    assert_includes(source("bin/validate"), "test/documentation_consistency_system_test.rb")
  end
end

# Each case applies one stale or malformed edit to a copy of the real documents
# and requires the audit to fail with a specific message.
class DocumentationDriftSystemTest < Minitest::Test
  include DocumentationAuditSupport

  def test_documentation_audit_detects_stale_routing_campaign_run_count
    stderr, status = audit_with(
      # Off by one from whatever the current documented count is.
      "docs/IMPLEMENTATION_HANDOFF.md" => lambda do |text|
        text.sub(/(\d+) public cases × 3 repetitions = \d+/) do
          stale = Regexp.last_match(1).to_i + 1
          "#{stale} public cases × 3 repetitions = #{stale * 3}"
        end
      end,
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "public routing campaign run-count documentation drift")
  end

  def test_documentation_audit_detects_stale_handoff_inventory
    stderr, status = audit_with(
      "docs/IMPLEMENTATION_HANDOFF.md" => lambda { |text|
        text.sub(/\d+ evaluation cases/, "1 evaluation cases")
      },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "IMPLEMENTATION_HANDOFF.md")
  end

  def test_documentation_audit_rejects_iteration_history_in_readme
    stderr, status = audit_with("README.md" => lambda { |text|
      "#{text}\n## Iteration 131 — Something\n"
    })

    refute_predicate(status, :success?)
    assert_includes(stderr, "README.md mentions iterations")
  end

  def test_documentation_audit_requires_ordered_iterations_with_latest_section
    stderr, status = audit_with(
      "docs/ITERATIONS.md" => lambda do |text|
        text.sub(/^## Iteration 41 — /, "## Iteration 999 — ")
            .sub(/^## Iteration (\d+) — (?!.*^## Iteration)/m, "## Iteration 0 — ")
      end,
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "not in ascending order")
    assert_includes(stderr, "has no section for Iteration")
  end

  def test_documentation_audit_detects_stale_release_inventory
    stderr, status = audit_with(
      "RELEASE.md" => lambda { |text|
        text.sub(/\d+ agent-executable skills/, "91 agent-executable skills")
      },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "RELEASE.md skills count drift")
  end

  def test_documentation_audit_detects_stale_quick_start_release
    stderr, status = audit_with("README.md" => ->(text) { text.gsub(/v\d+\.\d+\.\d+/, "v1.1.0") })

    refute_predicate(status, :success?)
    assert_includes(stderr, "README.md references stale release v1.1.0")
  end

  def test_documentation_audit_detects_stale_installation_ref
    stderr, status = audit_with(
      "docs/INSTALLATION.md" => ->(text) { text.sub(/--ref v\d+\.\d+\.\d+/, "--ref v1.0.0") },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "docs/INSTALLATION.md references stale release v1.0.0")
  end

  def test_documentation_audit_requires_a_release_reference
    stderr, status = audit_with("README.md" => ->(text) { text.gsub(/v\d+\.\d+\.\d+/, "vX.Y.Z") })

    refute_predicate(status, :success?)
    assert_includes(stderr, "README.md names no release version")
  end

  def test_documentation_audit_detects_stale_pattern_count_in_current_docs
    stderr, status = audit_with(
      "docs/PUBLISHING.md" => ->(text) { text.sub("430-pattern catalog", "446-pattern catalog") },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "docs/PUBLISHING.md states [446] for implementation patterns")
  end

  def test_documentation_audit_detects_stale_rails_campaign_inventory
    stderr, status = audit_with(
      "docs/RAILS_BENCHMARK_COVERAGE.md" => ->(text) { text.sub("**280 cases**", "**268 cases**") },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "docs/RAILS_BENCHMARK_COVERAGE.md states [268] for Rails cases")
  end

  def test_documentation_audit_detects_stale_routing_inventory_in_publishing_guide
    stderr, status = audit_with(
      "docs/PUBLISHING.md" => lambda { |text|
        text.sub("50 cases × 3 repetitions = 150", "33 cases × 3 repetitions = 99")
      },
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "docs/PUBLISHING.md states [33, 3, 99] for routing campaign")
  end
end
