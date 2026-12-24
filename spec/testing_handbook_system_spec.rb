# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

module TestingHandbookAuditSupport
  VALIDATOR = File.join(ROOT_DIR, "scripts", "validate_testing_handbooks.rb")

  def with_handbook_workspace
    Dir.mktmpdir("testing-handbooks") do |root|
      docs_root = File.join(root, "docs")
      FileUtils.mkdir_p(docs_root)
      FileUtils.cp_r(File.join(ROOT_DIR, "docs", "testing"), docs_root)
      FileUtils.cp(File.join(ROOT_DIR, "Gemfile.lock"), root)
      yield(root)
    end
  end

  def run_handbook_validator(root)
    Open3.capture3(RbConfig.ruby, VALIDATOR, "--root", root, chdir: ROOT_DIR)
  end

  def expect_validator_success(root)
    stdout, stderr, status = run_handbook_validator(root)
    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    expect(stdout).to(include("Testing handbook validation passed."))
  end

  def expect_validator_rejection(root, expected_error)
    _stdout, stderr, status = run_handbook_validator(root)
    expect(status).not_to(be_success)
    expect(stderr).to(include(expected_error))
  end

  def reject_after_edit(relative_path, expected_error)
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", relative_path)
      text = File.read(path, encoding: "UTF-8")
      File.write(path, yield(text), encoding: "UTF-8")
      expect_validator_rejection(root, expected_error)
    end
  end
end

RSpec.describe("TestingHandbookSystem") do
  include TestingHandbookAuditSupport

  it("validates the complete handbook release against the locked RSpec baseline") do
    expect_validator_success(ROOT_DIR)
  end

  it("rejects a README and handbook version mismatch") do
    reject_after_edit("README.md", "does not match README release") do |text|
      text.sub("Current documentation release: 2.42.0",
               "Current documentation release: 2.41.0")
    end
  end

  it("rejects invalid Ruby examples") do
    reject_after_edit("RSPEC.md", "Ruby syntax error") do |text|
      "#{text}\n\n\x60\x60\x60ruby\ndef (\n\x60\x60\x60\n"
    end
  end

  it("rejects RSpec examples embedded in the Minitest handbook") do
    reject_after_edit("MINITEST.md", "RSpec example/API embedded in Minitest handbook") do |text|
      "#{text}\n\n\x60\x60\x60ruby\nRSpec.describe(\"framework leak\") {}\n\x60\x60\x60\n"
    end
  end

  it("rejects broken coverage-index anchors") do
    reject_after_edit("README.md", "does not match a handbook heading") do |text|
      text.sub("RSPEC.md#1-purpose-and-boundaries", "RSPEC.md#missing-anchor")
    end
  end

  it("is part of the repository's standard validation entry point") do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")
    expect(validator).to(include('ruby "$ROOT/scripts/validate_testing_handbooks.rb"'))
  end
end
