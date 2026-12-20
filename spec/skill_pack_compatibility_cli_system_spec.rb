# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require "fileutils"
require "rbconfig"

RSpec.describe("SkillPackCompatibilityCliSystem") do
  describe "SkillPackCompatibilityCliSystemTest" do
    # The CLI tests exercise the complete external boundary.
    def build_project
      root = Dir.mktmpdir("runtime-compatibility-project-")
      FileUtils.mkdir_p(File.join(root, "skills", "fixture"))
      root
    end

    def run_cli(project, *)
      Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "skill-pack-compatibility"),
        project,
        *,
        chdir: ROOT_DIR,
      )
    end

    it "cli reports supported pattern for matching runtime" do
      project = build_project
      File.write(
        File.join(project, "Gemfile.lock"),
        <<~LOCK,
          GEM
            specs:
              rails (8.1.4)

          RUBY VERSION
             ruby 3.3.12p0
        LOCK
      )

      stdout, stderr, status = run_cli(
        project,
        "--pattern",
        "patterns/rails/active-job-continuation-contract",
        "--json",
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      report = JSON.parse(stdout)

      expect(report.fetch("status")).to(eq("supported"))

      expect(
        report.dig(
          "requirements",
          "patterns/rails/active-job-continuation-contract",
          "requirements",
          "rails",
          "status",
        ),
      ).to(eq("supported"))
    end

    it "cli fails for known incompatible runtime" do
      project = build_project
      File.write(
        File.join(project, "Gemfile.lock"),
        <<~LOCK,
          GEM
            specs:
              rails (8.0.4)
        LOCK
      )

      stdout, stderr, status = run_cli(
        project,
        "--pattern",
        "patterns/rails/active-job-continuation-contract",
      )

      expect(status).not_to(be_success)
      expect(stderr).to(eq(""))
      expect(stdout).to(include("status: unsupported"))
    end

    it "cli strict mode fails when runtime is unknown" do
      project = build_project

      _stdout, _stderr, status = run_cli(
        project,
        "--pattern", "patterns/rails/active-job-continuation-contract",
        "--strict"
      )

      expect(status).not_to(be_success)
    end

    it "validator executes this system test" do
      validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

      expect(validator).to(include("test/skill_pack_compatibility_cli_system_test.rb"))
    end
  end

  describe "SkillVersionedCompatibilityCliSystemTest" do
    let(:temp_dirs) { [] }

    after do
      temp_dirs.each do |dir|
        FileUtils.remove_entry(dir)
      rescue StandardError
        nil
      end
    end

    def lockfile_project(ruby_version:, rails_version:)
      root = Dir.mktmpdir("skill-compat-project-")
      temp_dirs << root
      File.write(
        File.join(root, "Gemfile.lock"),
        "GEM\n  specs:\n    rails (#{rails_version})\n\nRUBY VERSION\n   ruby #{ruby_version}\n",
      )
      root
    end

    def run_skill_cli(project, skill)
      Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "skill-pack-compatibility"),
        project, "--skill", skill, "--json",
        chdir: ROOT_DIR
      )
    end

    it "cli reports supported for versioned skill" do
      project = lockfile_project(ruby_version: "3.3.12p0", rails_version: "8.1.4")
      stdout, stderr, status = run_skill_cli(project, "rails-active-job")

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(JSON.parse(stdout).fetch("status")).to(eq("supported"))
    end

    it "cli reports unsupported for legacy runtime" do
      project = lockfile_project(ruby_version: "3.1.4p0", rails_version: "6.1.7")
      stdout, _stderr, status = run_skill_cli(project, "rails-active-job")

      expect(status).not_to(be_success)
      expect(JSON.parse(stdout).fetch("status")).to(eq("unsupported"))
    end
  end
end
