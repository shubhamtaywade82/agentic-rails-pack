# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"

RSpec.describe "TestingHandbooks" do
  let(:validator) { File.join(ROOT_DIR, "scripts", "validate_testing_handbooks.rb") }
  let(:source_docs) { File.join(ROOT_DIR, "docs", "testing") }

  def with_handbook_root
    Dir.mktmpdir("testing-handbooks") do |root|
      docs_target = File.join(root, "docs", "testing")
      FileUtils.mkdir_p(File.dirname(docs_target))
      FileUtils.cp_r(source_docs, docs_target)
      FileUtils.mkdir_p(File.join(root, "skills"))
      FileUtils.mkdir_p(File.join(root, "patterns"))
      FileUtils.cp_r(
        File.join(ROOT_DIR, "skills", "rails-test-engineering"),
        File.join(root, "skills"),
      )
      FileUtils.cp_r(
        File.join(ROOT_DIR, "patterns", "testing"),
        File.join(root, "patterns"),
      )
      yield root, docs_target
    end
  end

  def run_validator(root)
    Open3.capture3(RbConfig.ruby, validator, "--root", root, chdir: ROOT_DIR)
  end

  it "validates the checked-in framework-specific handbooks" do
    stdout, stderr, status = run_validator(ROOT_DIR)

    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    expect(stdout).to(include("Testing handbook validation passed."))
    expect(stdout).to(include("RSpec Ruby blocks: 152"))
    expect(stdout).to(include("Minitest Ruby blocks: 148"))
  end

  it "is wired into the canonical validation command" do
    validator_script = File.read(File.join(ROOT_DIR, "bin", "validate"))

    expect(validator_script).to(include("scripts/validate_testing_handbooks.rb"))
  end

  it "rejects documentation version drift" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "MINITEST.md")
      File.write(path, File.read(path).sub("Version:** 2.42.0", "Version:** 2.41.0"))

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("does not match README release"))
    end
  end

  it "rejects unclosed Markdown fences" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "RSPEC.md")
      File.open(path, "a") { |file| file.write("\n```ruby\n") }

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("unclosed Markdown code fence"))
    end
  end

  it "rejects syntactically invalid Ruby examples" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "RSPEC.md")
      File.open(path, "a") { |file| file.write("\n```ruby\nclass Broken <\n```\n") }

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("Ruby block"))
      expect(stderr).to(include("not syntactically valid"))
    end
  end

  it "rejects framework-specific examples in the wrong handbook" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "MINITEST.md")
      File.open(path, "a") do |file|
        file.write("\n```ruby\nRSpec.describe(\"wrong framework\") {}\n```\n")
      end

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("MINITEST.md contains RSpec-specific"))
    end
  end

  it "rejects broken repository-local links" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "README.md")
      File.open(path, "a") { |file| file.write("\n[missing](missing-reference.md)\n") }

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("broken local link"))
    end
  end

  it "rejects gaps in top-level section numbering" do
    with_handbook_root do |root, docs|
      path = File.join(docs, "RSPEC.md")
      text = File.read(path).sub(/^## 2\. /, "## 99. ")
      File.write(path, text)

      _stdout, stderr, status = run_validator(root)

      expect(status).not_to(be_success)
      expect(stderr).to(include("top-level sections are not contiguous"))
    end
  end
end
