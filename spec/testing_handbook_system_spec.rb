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

  def ci_workflow_runs_handbook_examples?
    workflow_path = File.join(ROOT_DIR, ".github", "workflows", "reusable-ruby-ci.yml")
    workflow = File.read(workflow_path, encoding: "UTF-8")
    expected_step = "      - name: Execute RSpec and Minitest handbook examples\n        " \
                    "run: bundle exec ruby scripts/execute_testing_handbook_examples.rb"
    workflow.include?(expected_step)
  end

  def validator_accepts?(root)
    stdout, _stderr, status = run_handbook_validator(root)
    status.success? && stdout.include?("Testing handbook validation passed.")
  end

  def standalone_archive_guidance_complete?
    readme = File.read(File.join(ROOT_DIR, "docs", "testing", "README.md"), encoding: "UTF-8")
    guidance = readme.lines.find { |line| line.include?("standalone documentation archive") }
    required_paths = %w[
      docs/testing/examples/
      scripts/execute_testing_handbook_examples.rb
      spec/testing_handbook_examples/slug_normalizer_spec.rb
    ]
    guidance && required_paths.all? { |path| guidance.include?(path) }
  end

  def validator_rejects_edit?(relative_path, expected_error)
    with_handbook_workspace do |root|
      path = File.join(root, "docs", "testing", relative_path)
      text = File.read(path, encoding: "UTF-8")
      File.write(path, yield(text), encoding: "UTF-8")
      _stdout, stderr, status = run_handbook_validator(root)
      !status.success? && stderr.include?(expected_error)
    end
  end
end

RSpec.describe("TestingHandbookSystem") do
  include TestingHandbookAuditSupport

  it("validates the complete handbook release against the locked RSpec baseline") do
    expect(validator_accepts?(ROOT_DIR)).to(be(true))
  end

  it("rejects a README and handbook version mismatch") do
    result = validator_rejects_edit?("README.md", "does not match README release") do |text|
      text.sub(/\*\*Current documentation release: \d+\.\d+\.\d+\*\*/,
               "**Current documentation release: 0.0.0**")
    end
    expect(result).to(be(true))
  end

  it("rejects invalid Ruby examples") do
    result = validator_rejects_edit?("RSPEC.md", "Ruby syntax error") do |text|
      "#{text}\n\n\x60\x60\x60ruby\ndef (\n\x60\x60\x60\n"
    end
    expect(result).to(be(true))
  end

  it("rejects RSpec examples embedded in the Minitest handbook") do
    result = validator_rejects_edit?("MINITEST.md", "RSpec example/API embedded in Minitest handbook") do |text|
      "#{text}\n\n\x60\x60\x60ruby\nRSpec.describe(\"framework leak\") {}\n\x60\x60\x60\n"
    end
    expect(result).to(be(true))
  end

  it("rejects broken coverage-index anchors") do
    result = validator_rejects_edit?("README.md", "does not match a handbook heading") do |text|
      text.sub("RSPEC.md#1-purpose-and-boundaries", "RSPEC.md#missing-anchor")
    end
    expect(result).to(be(true))
  end

  it("executes the RSpec and Minitest handbook examples in the Ruby CI matrix") do
    expect(ci_workflow_runs_handbook_examples?).to(be(true))
  end

  it("documents every support path required by the standalone executable-example archive") do
    expect(standalone_archive_guidance_complete?).to(be(true))
  end

  it("is part of the repository's standard validation entry point") do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")
    expect(validator).to(include('ruby "$ROOT/scripts/validate_testing_handbooks.rb"'))
  end
end
