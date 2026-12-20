# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

# Runs scripts/validate_skills.rb against mutated copies of the repository.
module SkillSizePolicyFixture
  VALIDATOR = File.join(ROOT_DIR, "scripts", "validate_skills.rb")
  SKILL = "rails-active-record"

  def run_validator(root)
    Open3.capture3(RbConfig.ruby, VALIDATOR, "--root", root, chdir: ROOT_DIR)
  end

  # Copies the real skills and manifest into a temporary root, applies the
  # mutation to the copied skill directory, and returns [stdout, stderr, status].
  def validate_with
    Dir.mktmpdir("skill-size-policy") do |dir|
      FileUtils.cp_r(File.join(ROOT_DIR, "skills"), dir)
      FileUtils.cp(File.join(ROOT_DIR, "skill-manifest.yml"), dir)
      yield(File.join(dir, "skills", SKILL))
      run_validator(dir)
    end
  end

  def append(path, text)
    File.open(path, "a", encoding: "UTF-8") { |file| file.write(text) }
  end
end

RSpec.describe("SkillSizePolicySystem") do
  include SkillSizePolicyFixture

  it "validator passes current repository and reports policy" do
    stdout, stderr, status = run_validator(ROOT_DIR)

    expect(status).to(be_success, "#{stdout}\n#{stderr}")
    expect(stdout).to(include("Size policy: SKILL.md <= 500 lines and <= ~5000 estimated tokens"))
    expect(stdout).to(include("one level deep"))
  end

  it "every skill is within the hard limits" do
    Dir[File.join(ROOT_DIR, "skills", "*", "SKILL.md")].each do |path|
      text = File.read(path, encoding: "UTF-8")

      expect(text.lines.length).to(be <= 500, path)
      expect((text.bytesize / 4.0).ceil).to(be <= 5_000, path)
    end
  end

  it "rejects skill over line limit" do
    _stdout, stderr, status = validate_with do |dir|
      append(File.join(dir, "SKILL.md"), "- line\n" * 400)
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("exceeds the 500-line SKILL.md limit"))
  end

  it "rejects skill over token limit" do
    _stdout, stderr, status = validate_with do |dir|
      append(File.join(dir, "SKILL.md"), "#{'x' * 7_000}\n")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("exceeds the 5000-token SKILL.md limit"))
  end

  it "rejects reference not linked from skill" do
    _stdout, stderr, status = validate_with do |dir|
      File.write(File.join(dir, "references", "orphan.md"), "# Orphan\n", encoding: "UTF-8")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("references/orphan.md is not linked from SKILL.md"))
  end

  it "rejects link to missing reference" do
    _stdout, stderr, status = validate_with do |dir|
      append(File.join(dir, "SKILL.md"), "\nSee [gone](references/gone.md).\n")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("reference references/gone.md does not exist"))
  end

  it "rejects nested reference directory" do
    _stdout, stderr, status = validate_with do |dir|
      FileUtils.mkdir_p(File.join(dir, "references", "deeper"))
      File.write(File.join(dir, "references", "deeper", "detail.md"), "# Detail\n")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("references/deeper must be a Markdown file directly under references/"))
  end

  it "rejects reference chaining" do
    _stdout, stderr, status = validate_with do |dir|
      append(File.join(dir, "references", "testing.md"),
             "\nContinue in [callbacks](persistence-lifecycle-and-callbacks.md).\n")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("reference files must stay one level deep"))
  end

  it "rejects oversized reference" do
    _stdout, stderr, status = validate_with do |dir|
      append(File.join(dir, "references", "testing.md"), "- item\n" * 500)
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("exceeds the 500-line reference limit"))
  end

  it "rejects unregistered pattern in reference index" do
    _stdout, stderr, status = validate_with do |dir|
      path = File.join(dir, "SKILL.md")
      text = File.read(path, encoding: "UTF-8").sub("`active-record-testing`",
                                                    "`active-record-imaginary`")
      File.write(path, text, encoding: "UTF-8")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("References names unregistered pattern active-record-imaginary"))
  end

  it "rejects unexpected skill entry" do
    _stdout, stderr, status = validate_with do |dir|
      File.write(File.join(dir, "NOTES.md"), "# Notes\n", encoding: "UTF-8")
    end

    expect(status).not_to(be_success)
    expect(stderr).to(include("unexpected skill entry NOTES.md"))
  end

  it "validator is registered" do
    validate = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validate).to(include("scripts/validate_skills.rb"))
    expect(validate).to(include("test/skill_size_policy_system_test.rb"))
  end
end
