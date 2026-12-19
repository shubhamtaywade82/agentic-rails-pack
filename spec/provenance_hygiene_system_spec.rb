# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "ProvenanceHygieneSystem" do
  ROOT_a6d4f1 = File.expand_path("..", __dir__)
  def audit_path; File.join(ROOT_a6d4f1, "scripts", "audit_provenance_hygiene.rb"); end

  it "repository passes provenance hygiene audit" do
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, audit_path, chdir: ROOT_a6d4f1)

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Provenance hygiene audit passed.")
  end

  it "audit rejects invisible unicode citation tokens" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "SKILL.md"), "guide. \uE200cite\uE202turn0search0\uE201 done\n")

      _stdout, _stderr, status = Open3.capture3(RbConfig.ruby, audit_path, dir, chdir: ROOT_a6d4f1)

      expect(status).not_to be_success
    end
  end

  it "audit rejects escaped backticks and literal newlines" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "SKILL.md"), "use `Mutex` here\n| a | b |\n| c | d \\n| e |\n")

      _stdout, _stderr, status = Open3.capture3(RbConfig.ruby, audit_path, dir, chdir: ROOT_a6d4f1)

      expect(status).not_to be_success
    end
  end

  it "audit allows legitimate escapes inside code fences" do
    Dir.mktmpdir do |dir|
      File.write(
        File.join(dir, "check.rb"),
        "lines = text.split(\"\\n\")\nputs lines\n"
      )
      File.write(
        File.join(dir, "doc.md"),
        "```ruby\nsplit(\"\\n\") if s.include?(\"\\t\")\n```\n"
      )

      stdout, _stderr, status = Open3.capture3(RbConfig.ruby, audit_path, dir, chdir: ROOT_a6d4f1)

      expect(status).to be_success, stdout
      expect(stdout).to include("Provenance hygiene audit passed.")
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_a6d4f1, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/provenance_hygiene_system_test.rb")
  end
end
