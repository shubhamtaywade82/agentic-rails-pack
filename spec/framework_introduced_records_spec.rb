# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "yaml"
require_relative "../lib/ruby_agent_skills/framework_drift_audit"

# Positive (introduced) records and the floor-contradiction check, exercised through
# FrameworkDriftAudit#errors against temporary repositories and the committed registry.
module FrameworkIntroducedRecordsSupport
  GENERATES_TOKEN_FOR = "generates_token_for :password_reset, expires_in: 15.minutes do"
  REMOVED_CONFIG_LINE = "Rails.application.config.active_job." \
                        "enqueue_after_transaction_commit = true"

  def audit_errors(files, introduced: generates_token_record, entries: {},
                   scan_introduced_roots: %w[patterns])
    Dir.mktmpdir do |root|
      write_fixture_tree(root, files)
      registry_path = File.join(root, "framework-drift.yml")
      File.write(registry_path, registry(introduced:, entries:,
                                         scan_introduced_roots:))
      RubyAgentSkills::FrameworkDriftAudit.new(root:, registry_path:).errors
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
        "default_framework" => "rails",
      },
      "entries" => entries,
      "introduced" => introduced,
    )
  end

  def generates_token_record(overrides = {})
    {
      "rails-generates-token-for" => {
        "framework" => "rails",
        "version" => "7.1",
        "symbol" => "ActiveRecord::Base.generates_token_for",
        "match" => '\bgenerates_token_for\b',
        "example" => GENERATES_TOKEN_FOR,
        "source_url" => "https://guides.rubyonrails.org/7_1_release_notes.html",
        "source_section" => "2.3. Add ActiveRecord::Base.generates_token_for",
      }.merge(overrides),
    }
  end

  def data_value_record
    {
      "ruby-data-value-object" => {
        "framework" => "ruby",
        "version" => "3.2",
        "symbol" => "Data",
        "match" => '\bData\.define\b',
        "example" => "Point = Data.define(:x, :y)",
        "source_url" => "https://www.ruby-lang.org/en/news/2022/12/25/ruby-3-2-0-released/",
        "source_section" => "Other notable changes since 3.1 / Data",
      },
    }
  end

  def removed_config_entry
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
        "source_section" => "12.1. Removals",
      },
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

RSpec.describe("FrameworkIntroducedRecords") do
  include FrameworkIntroducedRecordsSupport

  it "committed registry passes the audit" do
    errors = RubyAgentSkills::FrameworkDriftAudit.new(
      root: ROOT_DIR,
      registry_path: File.join(ROOT_DIR, "framework-drift.yml"),
    ).errors

    expect(errors).to(be_empty)
  end

  it "rejects declared floor below introduced version" do
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => ">= 7.0" },
                              body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}"),
                            ),
                          })

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include('patterns/rails/tokens.md declares rails ">= 7.0"'))
    expect(errors.first).to(include("but uses rails-generates-token-for, introduced in 7.1"))
  end

  it "accepts declared floor at introduced version" do
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => ">= 7.1" },
                              body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}"),
                            ),
                          })

    expect(errors).to(be_empty)
  end

  it "does not flag a pattern that declares no floor" do
    errors = audit_errors({
                            "patterns/rails/tokens.md" =>
                              pattern(body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}")),
                          })

    expect(errors).to(be_empty)
  end

  it "rejects requirement without a lower bound" do
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => "< 9" },
                              body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}"),
                            ),
                          })

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include('declares rails "< 9"'))
  end

  it "reports unparseable declared requirement without raising" do
    errors = audit_errors({
                            "patterns/rails/tokens.md" => pattern(
                              compatibility: { "rails" => "bogus" },
                              body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}"),
                            ),
                          })

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include('declares rails "bogus"'))
  end

  it "checks only pattern roots for introduced records" do
    errors = audit_errors({
                            "skills/sample/SKILL.md" => pattern(
                              compatibility: "Rails 7.0 or later",
                              body: fenced_ruby("  #{FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR}"),
                            ),
                          })

    expect(errors).to(be_empty)
  end

  it "rejects introduced record with non https source" do
    record = generates_token_record(
      "source_url" => "http://guides.rubyonrails.org/7_1_release_notes.html",
    )
    errors = audit_errors({}, introduced: record)

    expect(errors).to(include("introduced rails-generates-token-for source_url must be HTTPS"))
  end

  it "rejects ruby floor below introduced version" do
    errors = audit_errors(
      {
        "patterns/ruby-design/value.md" => pattern(
          compatibility: { "ruby" => ">= 3.1" },
          body: fenced_ruby("Point = Data.define(:x, :y)"),
        ),
      },
      introduced: data_value_record,
    )

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include('declares ruby ">= 3.1" but uses ruby-data-value-object'))
  end

  it "rejects introduced record with unparseable version without raising" do
    errors = audit_errors({}, introduced: generates_token_record("version" => "seven"))

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include('version must be a dotted version, got "seven"'))
  end

  it "reports introduced record missing its match without raising" do
    record = generates_token_record
    record["rails-generates-token-for"].delete("match")
    errors = audit_errors({}, introduced: record)

    expect(errors).to(include("introduced rails-generates-token-for missing match"))
  end

  it "removed config key is detected inside a code fence" do
    errors = audit_errors(
      { "patterns/rails/enqueue.md" => pattern(body: fenced_ruby(
        FrameworkIntroducedRecordsSupport::REMOVED_CONFIG_LINE,
      )) },
      entries: removed_config_entry,
    )

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include("rails-active-job-enqueue-after-commit-config (removed Rails 8.1)"))
  end

  it "removed config key in prose is not flagged" do
    errors = audit_errors(
      {
        "patterns/rails/enqueue.md" => pattern(
          body: "Do not set config.active_job.enqueue_after_transaction_commit; it was removed.",
        ),
      },
      entries: removed_config_entry,
    )

    expect(errors).to(be_empty)
  end

  it "rejects skill section marker below introduced version" do
    body = "## Fallback notes\n\n<!-- compatibility: rails >= 7.0 -->\n\n" \
           "#{fenced_ruby(FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR)}"
    errors = audit_errors(
      { "skills/sample/SKILL.md" => skill_doc(body) },
      scan_introduced_roots: %w[patterns skills],
    )

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include("skills/sample/SKILL.md"))
    expect(errors.first).to(include("rails-generates-token-for"))
  end

  it "rejects versioned skill heading below introduced version" do
    body = "## Rails 7.0 fallback\n\n#{fenced_ruby(FrameworkIntroducedRecordsSupport::GENERATES_TOKEN_FOR)}\n\n" \
           "## Rails 8.1 considerations\n\n#{fenced_ruby('include ActiveJob::Continuable')}"
    errors = audit_errors(
      { "skills/sample/SKILL.md" => skill_doc(body) },
      scan_introduced_roots: %w[patterns skills],
    )

    expect(errors.length).to(eq(1))
    expect(errors.first).to(include("rails-generates-token-for"))
  end

  it "committed registry scans skills and covers modern drift" do
    data = YAML.safe_load_file(File.join(ROOT_DIR, "framework-drift.yml"))
    roots = data.dig("policy", "introduced_scan_roots")

    expect(roots).to(include("skills"))
    %w[rails-application-secrets rails-read-encrypted-secrets ruby-cgi-full-library].each do |id|
      expect(data.fetch("entries").key?(id)).to(be(true), "missing entry #{id}")
    end
    %w[rails-allow-browser rails-local-ci rails-deprecated-associations
       ruby-ractor-port ruby-box].each do |id|
      expect(data.fetch("introduced").key?(id)).to(be(true), "missing introduced #{id}")
    end
  end
end
