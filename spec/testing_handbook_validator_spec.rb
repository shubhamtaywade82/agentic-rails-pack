# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

module TestingHandbookValidatorSupport
  VALIDATOR = File.join(ROOT_DIR, "scripts", "validate_testing_handbooks.rb")

  def with_validator_workspace
    Dir.mktmpdir("testing-handbook-validator") do |root|
      write_validator_fixture(root)
      yield(root)
    end
  end

  def write_validator_fixture(root)
    docs_dir = File.join(root, "docs", "testing")
    FileUtils.mkdir_p(docs_dir)
    File.write(
      File.join(docs_dir, "README.md"),
      "# Testing documentation\n\n**Current documentation release: 1.0.0**\n\nRSpec and Minitest references.\n",
    )
    %w[RSPEC MINITEST].each do |framework|
      File.write(
        File.join(docs_dir, "#{framework}.md"),
        "# #{framework} testing guide\n\n> **Version:** 1.0.0\n\n## 1. Purpose and boundaries\n\nGuidance.\n",
      )
    end
    File.write(File.join(root, "Gemfile.lock"), "GEM\n  specs:\n    rspec-core (3.13.7)\n")
  end

  def run_standalone_validator(root)
    Open3.capture3(RbConfig.ruby, VALIDATOR, "--root", root)
  end

  def validator_succeeds_standalone?(root)
    stdout, _stderr, status = run_standalone_validator(root)
    status.success? && stdout.include?("Testing handbook validation passed.")
  end

  def validator_rejects_edit?(relative_path, message, appendix)
    with_validator_workspace do |root|
      path = File.join(root, "docs", "testing", relative_path)
      File.write(path, File.read(path) + appendix)
      _stdout, stderr, status = run_standalone_validator(root)
      !status.success? && stderr.include?(message)
    end
  end

  def duplicate_heading_rejected?(message)
    validator_rejects_edit?("RSPEC.md", message, "\n## Repeated topic\n\n## Repeated topic\n")
  end

  def broken_link_rejected?(message)
    validator_rejects_edit?("README.md", message, "\n[Missing](DOES_NOT_EXIST.md)\n")
  end
end

RSpec.describe("TestingHandbookValidator") do
  include TestingHandbookValidatorSupport

  it("runs successfully in a fresh Ruby process without ambient Set loading") do
    result = with_validator_workspace { |root| validator_succeeds_standalone?(root) }
    expect(result).to(be(true))
  end

  it("rejects duplicate headings that create ambiguous generated anchors") do
    expect(duplicate_heading_rejected?("duplicate heading anchor")).to(be(true))
  end

  it("names the duplicated heading slug in the error") do
    expect(duplicate_heading_rejected?("repeated-topic")).to(be(true))
  end

  it("rejects broken relative Markdown links in the handbooks and README") do
    expect(broken_link_rejected?("broken local Markdown link")).to(be(true))
  end

  it("names the broken Markdown link target in the error") do
    expect(broken_link_rejected?("DOES_NOT_EXIST.md")).to(be(true))
  end
end
