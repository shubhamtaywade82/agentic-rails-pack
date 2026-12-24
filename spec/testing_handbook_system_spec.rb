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
      yield root
    end
  end

  def run_handbook_validator(root)
    Open3.capture3(RbConfig.ruby, VALIDATOR, "--root", root, chdir: ROOT_DIR)
  end
end

RSpec.describe("TestingHandbookSystem") do
  include TestingHandbookAuditSupport

  it "validates the complete handbook release against the locked RSpec baseline" do
    stdout, stderr, status = run_handbook_validator(ROOT_DIR)

    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    expect(stdout).to(include("release: 2.42.0"))
    expect(stdout).to(include("locked RSpec Core: 3.13.7"))
    expect(stdout).to(include("Testing handbook validation passed."))
  end

  it "rejects a README and handbook version mismatch" do
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", "README.md")
      text = File.read(path, encoding: "UTF-8")
      File.write(path, text.sub("Current documentation release: 2.42.0",
                                "Current documentation release: 2.41.0"),
                 encoding: "UTF-8")

      _stdout, stderr, status = run_handbook_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("does not match README release"))
    end
  end

  it "rejects invalid Ruby examples" do
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", "RSPEC.md")
      File.open(path, "a", encoding: "UTF-8") do |file|
        file.write("\n\n\x60\x60\x60ruby\ndef (\n\x60\x60\x60\n")
      end

      _stdout, stderr, status = run_handbook_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("Ruby syntax error"))
    end
  end

  it "rejects RSpec examples embedded in the Minitest handbook" do
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", "MINITEST.md")
      File.open(path, "a", encoding: "UTF-8") do |file|
        file.write("\n\n\x60\x60\x60ruby\nRSpec.describe(\"framework leak\") {}\n\x60\x60\x60\n")
      end

      _stdout, stderr, status = run_handbook_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("RSpec example/API embedded in Minitest handbook"))
    end
  end

  it "rejects broken coverage-index anchors" do
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", "README.md")
      text = File.read(path, encoding: "UTF-8")
      File.write(path, text.sub("RSPEC.md#1-purpose-and-boundaries",
                                "RSPEC.md#missing-anchor"),
                 encoding: "UTF-8")

      _stdout, stderr, status = run_handbook_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("does not match a handbook heading"))
    end
  end

  it "is part of the repository's standard validation entry point" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include('ruby "$ROOT/scripts/validate_testing_handbooks.rb"'))
  end
end
