# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
require "yaml"
require_relative "../lib/ruby_agent_skills/framework_drift_audit"

# Positive (introduced) records and the floor-contradiction check, exercised through
# FrameworkDriftAudit#errors against temporary repositories and the committed registry.
class FrameworkIntroducedRecordsTest < Minitest::Test # rubocop:disable Metrics/ClassLength
  ROOT = File.expand_path("..", __dir__)
  GENERATES_TOKEN_FOR = "generates_token_for :password_reset, expires_in: 15.minutes do"
  REMOVED_CONFIG_LINE = "Rails.application.config.active_job." \
                        "enqueue_after_transaction_commit = true"

  def test_committed_registry_passes_the_audit
    errors = RubyAgentSkills::FrameworkDriftAudit.new(
      root: ROOT,
      registry_path: File.join(ROOT, "framework-drift.yml")
    ).errors

    assert_empty errors
  end

  def test_rejects_declared_floor_below_introduced_version
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => ">= 7.0" },
                              body: fenced_ruby("  #{GENERATES_TOKEN_FOR}")
                            )
                          })

    assert_equal 1, errors.length
    assert_includes errors.first, 'patterns/rails/tokens.md declares rails ">= 7.0"'
    assert_includes errors.first, "but uses rails-generates-token-for, introduced in 7.1"
  end

  def test_accepts_declared_floor_at_introduced_version
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => ">= 7.1" },
                              body: fenced_ruby("  #{GENERATES_TOKEN_FOR}")
                            )
                          })

    assert_empty errors
  end

  def test_does_not_flag_a_pattern_that_declares_no_floor
    errors = audit_errors({
                            "patterns/rails/tokens.md" =>
                              pattern(body: fenced_ruby("  #{GENERATES_TOKEN_FOR}"))
                          })

    assert_empty errors
  end

  def test_rejects_requirement_without_a_lower_bound
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => "< 9" },
                              body: fenced_ruby("  #{GENERATES_TOKEN_FOR}")
                            )
                          })

    assert_equal 1, errors.length
    assert_includes errors.first, 'declares rails "< 9"'
  end

  def test_reports_unparseable_declared_requirement_without_raising
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => "bogus" },
                              body: fenced_ruby("  #{GENERATES_TOKEN_FOR}")
                            )
                          })

    assert_equal 1, errors.length
    assert_includes errors.first, 'declares rails "bogus"'
  end

  def test_checks_only_pattern_roots_for_introduced_records
    errors = audit_errors({
                            "skills/sample/SKILL.md" => pattern(
                              compatibility: "Rails 7.0 or later",
                              body: fenced_ruby("  #{GENERATES_TOKEN_FOR}")
                            )
                          })

    assert_empty errors
  end

  def test_rejects_introduced_record_with_non_https_source
    record = generates_token_record(
      "source_url" => "http://guides.rubyonrails.org/7_1_release_notes.html"
    )
    errors = audit_errors({}, introduced: record)

    assert_includes errors, "introduced rails-generates-token-for source_url must be HTTPS"
  end

  def test_rejects_ruby_floor_below_introduced_version # rubocop:disable Metrics/MethodLength
    errors = audit_errors(
      {
        "patterns/ruby-design/value.md" => pattern(
          compatibility: { "ruby" => ">= 3.1" },
          body: fenced_ruby("Point = Data.define(:x, :y)")
        )
      },
      introduced: data_value_record
    )

    assert_equal 1, errors.length
    assert_includes errors.first, 'declares ruby ">= 3.1" but uses ruby-data-value-object'
  end

  def test_rejects_introduced_record_with_unparseable_version_without_raising
    errors = audit_errors({}, introduced: generates_token_record("version" => "seven"))

    assert_equal 1, errors.length
    assert_match(/version must be a dotted version, got "seven"/, errors.first)
  end

  def test_reports_introduced_record_missing_its_match_without_raising
    record = generates_token_record
    record["rails-generates-token-for"].delete("match")
    errors = audit_errors({}, introduced: record)

    assert_includes errors, "introduced rails-generates-token-for missing match"
  end

  def test_removed_config_key_is_detected_inside_a_code_fence
    errors = audit_errors(
      { "patterns/rails/enqueue.md" => pattern(body: fenced_ruby(REMOVED_CONFIG_LINE)) },
      entries: removed_config_entry
    )

    assert_equal 1, errors.length
    assert_includes errors.first, "rails-active-job-enqueue-after-commit-config (removed Rails 8.1)"
  end

  def test_removed_config_key_in_prose_is_not_flagged
    errors = audit_errors(
      {
        "patterns/rails/enqueue.md" => pattern(
          body: "Do not set config.active_job.enqueue_after_transaction_commit; it was removed."
        )
      },
      entries: removed_config_entry
    )

    assert_empty errors
  end

  def test_rejects_skill_section_marker_below_introduced_version
    body = "## Fallback notes\n\n<!-- compatibility: rails >= 7.0 -->\n\n" \
           "#{fenced_ruby(GENERATES_TOKEN_FOR)}"
    errors = audit_errors(
      { "skills/sample/SKILL.md" => skill_doc(body) },
      scan_introduced_roots: %w[patterns skills]
    )

    assert_equal 1, errors.length
    assert_includes errors.first, "skills/sample/SKILL.md"
    assert_includes errors.first, "rails-generates-token-for"
  end

  def test_rejects_versioned_skill_heading_below_introduced_version
    body = "## Rails 7.0 fallback\n\n#{fenced_ruby(GENERATES_TOKEN_FOR)}\n\n" \
           "## Rails 8.1 considerations\n\n#{fenced_ruby('include ActiveJob::Continuable')}"
    errors = audit_errors(
      { "skills/sample/SKILL.md" => skill_doc(body) },
      scan_introduced_roots: %w[patterns skills]
    )

    assert_equal 1, errors.length
    assert_includes errors.first, "rails-generates-token-for"
  end

  def test_committed_registry_scans_skills_and_covers_modern_drift
    data = YAML.safe_load_file(File.join(ROOT, "framework-drift.yml"))
    roots = data.dig("policy", "introduced_scan_roots")

    assert_includes roots, "skills"
    %w[rails-application-secrets rails-read-encrypted-secrets ruby-cgi-full-library].each do |id|
      assert data.fetch("entries").key?(id), "missing entry #{id}"
    end
    %w[rails-allow-browser rails-local-ci rails-deprecated-associations
       ruby-ractor-port ruby-box].each do |id|
      assert data.fetch("introduced").key?(id), "missing introduced #{id}"
    end
  end

  private

  def audit_errors(files, introduced: generates_token_record, entries: {},
                   scan_introduced_roots: %w[patterns])
    Dir.mktmpdir do |root|
      write_fixture_tree(root, files)
      registry_path = File.join(root, "framework-drift.yml")
      File.write(registry_path, registry(introduced: introduced, entries: entries,
                                         scan_introduced_roots: scan_introduced_roots))
      RubyAgentSkills::FrameworkDriftAudit.new(root: root, registry_path: registry_path).errors
    end
  end

  def write_fixture_tree(root, files)
    files.each do |relative, text|
      path = File.join(root, relative)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, text)
    end
  end

  def registry(introduced:, entries:, scan_introduced_roots: %w[patterns])
    YAML.dump(
      "version" => 1,
      "policy" => {
        "scan_roots" => %w[skills patterns],
        "introduced_scan_roots" => scan_introduced_roots,
        "default_framework" => "rails"
      },
      "entries" => entries,
      "introduced" => introduced
    )
  end

  def generates_token_record(overrides = {}) # rubocop:disable Metrics/MethodLength
    {
      "rails-generates-token-for" => {
        "framework" => "rails",
        "version" => "7.1",
        "symbol" => "ActiveRecord::Base.generates_token_for",
        "match" => '\bgenerates_token_for\b',
        "example" => GENERATES_TOKEN_FOR,
        "source_url" => "https://guides.rubyonrails.org/7_1_release_notes.html",
        "source_section" => "2.3. Add ActiveRecord::Base.generates_token_for"
      }.merge(overrides)
    }
  end

  def data_value_record # rubocop:disable Metrics/MethodLength
    {
      "ruby-data-value-object" => {
        "framework" => "ruby",
        "version" => "3.2",
        "symbol" => "Data",
        "match" => '\bData\.define\b',
        "example" => "Point = Data.define(:x, :y)",
        "source_url" => "https://www.ruby-lang.org/en/news/2022/12/25/ruby-3-2-0-released/",
        "source_section" => "Other notable changes since 3.1 / Data"
      }
    }
  end

  def removed_config_entry # rubocop:disable Metrics/MethodLength
    {
      "rails-active-job-enqueue-after-commit-config" => {
        "framework" => "rails",
        "status" => "removed",
        "version" => "8.1",
        "symbol" => "config.active_job.enqueue_after_transaction_commit",
        "match" => '\bconfig\.active_job\.enqueue_after_transaction_commit\b',
        "example" => REMOVED_CONFIG_LINE,
        "replacement" => "per-job setting on the job class",
        "source_url" => "https://guides.rubyonrails.org/8_1_release_notes.html",
        "source_section" => "12.1. Removals"
      }
    }
  end

  def pattern(body:, compatibility: nil)
    frontmatter = +"---\nname: sample\ndescription: Sample pattern.\nfamily: rails\n"
    frontmatter << compatibility_yaml(compatibility) unless compatibility.nil?
    "#{frontmatter}---\n\n# Sample\n\n#{body}"
  end

  def compatibility_yaml(compatibility)
    YAML.dump("compatibility" => compatibility).delete_prefix("---\n")
  end

  def skill_doc(body)
    "---\nname: sample\ndescription: Use when testing.\n---\n\n# Sample\n\n#{body}"
  end

  def fenced_ruby(code)
    "```ruby\n#{code}\n```\n"
  end
end
