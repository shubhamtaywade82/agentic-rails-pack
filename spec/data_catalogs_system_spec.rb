# frozen_string_literal: true

require "rspec"
require "open3"
require "fileutils"
require "tmpdir"

# A minimal valid catalog. `%<name>s` placeholders are filled per call so each
# test can break exactly one property and attribute the failure to it.
CATALOG_TEMPLATE = <<~YAML
  version: 1
  owner: %<owner>s
  source:
    ref: https://example.com
  tools:
    %<tool>s:
      category: %<category>s
      %<identifier>s
  selection:
    rules:
      - "rule one"
YAML

# Two `tool-a` keys: YAML keeps only the last definition, so the parsed mapping
# looks sound and only a count of the raw key lines exposes the duplicate.
DUPLICATED_TEMPLATE = <<~YAML
  version: 1
  owner: alpha
  source:
    ref: https://example.com
  tools:
    tool-a:
      category: cat_one
      gem: gem-a
    tool-a:
      category: cat_other
      gem: gem-z
  selection:
    rules:
      - "rule one"
YAML

RSpec.describe "DataCatalogsSystemTest" do
  let(:audit_script) { File.join(ROOT_DIR, "scripts", "audit_data_catalogs.rb") }

  it "test_repository_passes_data_catalog_audit" do
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, audit_script, chdir: ROOT_DIR)

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Data catalog audit passed.")
  end

  it "test_audit_accepts_the_untouched_fixture" do
    with_fixture do |dir|
      _stdout, stderr, status = audit(dir)

      expect(status).to be_success, stderr.to_s
    end
  end

  it "test_audit_rejects_an_owner_that_is_not_an_installed_skill" do
    with_fixture do |dir|
      make_catalog(dir, "alpha", catalog(owner: "missing-skill"))

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "an owner with no SKILL.md must fail"
      expect(stderr).to include("has no skills/")
    end
  end

  it "test_audit_rejects_a_catalog_missing_a_required_top_level_key" do
    with_fixture do |dir|
      make_catalog(dir, "alpha", catalog(owner: "alpha").sub(/^selection:.*\z/m, ""))

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "a missing top-level key must fail"
      expect(stderr).to include("missing top-level key(s)")
    end
  end

  it "test_audit_rejects_a_tool_without_a_category" do
    with_fixture do |dir|
      make_catalog(dir, "alpha", catalog(owner: "alpha").sub(/^    category: cat_one$\n/, ""))

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "a tool with no category must fail"
      expect(stderr).to include("has no category")
    end
  end

  it "test_audit_rejects_a_duplicate_key_that_yaml_collapses" do
    with_fixture do |dir|
      make_catalog(dir, "alpha", DUPLICATED_TEMPLATE)

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "a duplicate key must fail even though YAML hides it"
      expect(stderr).to include("duplicate key(s)")
    end
  end

  it "test_audit_rejects_conflicting_identifiers_for_one_key" do
    with_fixture do |dir|
      make_catalog(dir, "beta", catalog(owner: "beta", tool: "tool-a", command: "bin/different"))

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "the same key with two identifiers must fail"
      expect(stderr).to include("conflicting identifiers")
    end
  end

  it "test_audit_rejects_the_same_gem_registered_twice" do
    with_fixture do |dir|
      make_catalog(dir, "beta", catalog(owner: "beta", tool: "tool-b", gem: "gem-a"))

      _stdout, stderr, status = audit(dir)

      expect(status).not_to be_success, "one gem registered in two catalogs must fail"
      expect(stderr).to include("gem \"gem-a\" registered in")
    end
  end

  private

  def audit(dir)
    Open3.capture3(RbConfig.ruby, audit_script, "--root", dir, chdir: ROOT_DIR)
  end

  def audit_status(dir)
    audit(dir).last
  end

  # Builds a minimal repository holding both owner skills and two valid catalogs.
  def with_fixture
    Dir.mktmpdir do |dir|
      %w[skills/alpha skills/beta].each do |skill|
        FileUtils.mkdir_p(File.join(dir, skill))
        File.write(File.join(dir, skill, "SKILL.md"), "name: #{File.basename(skill)}\n")
      end

      make_catalog(dir, "alpha", catalog(owner: "alpha"))
      make_catalog(dir, "beta", catalog(owner: "beta", tool: "tool-b", command: "bin/run-b"))
      yield dir
    end
  end

  def make_catalog(dir, name, body)
    FileUtils.mkdir_p(File.join(dir, "data", name))
    File.write(File.join(dir, "data", name, "tools.yml"), body)
  end

  def catalog(owner:, tool: "tool-a", gem: "gem-a", command: nil, category: "cat_one")
    identifier = command ? "command: #{command}" : "gem: #{gem}"
    format(CATALOG_TEMPLATE, owner: owner, tool: tool, category: category,
                             identifier: identifier)
  end
end
