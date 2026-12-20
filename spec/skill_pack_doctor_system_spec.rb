# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("SkillPackDoctorSystem") do
  let(:installer) { File.join(ROOT_DIR, "bin", "install") }
  let(:doctor) { File.join(ROOT_DIR, "bin", "skill-pack-doctor") }
  let(:verifier) { File.join(ROOT_DIR, "bin", "skill-pack-verify") }

  def build_source
    dir = Dir.mktmpdir("agentic-rails-pack-source")
    %w[skills/demo patterns/ruby router docs bin].each do |path|
      FileUtils.mkdir_p(File.join(dir, path))
    end
    write_demo_skill(dir)
    write_demo_pattern(dir)
    write_fixture_files(dir)
    FileUtils.cp(verifier, File.join(dir, "bin", "skill-pack-verify"))
    write_manifest(dir)
    commit_source(dir)
    dir
  end

  def write_demo_skill(dir)
    File.write(File.join(dir, "skills", "demo", "SKILL.md"), <<~MARKDOWN, encoding: "UTF-8")
      ---
      name: demo
      description: Demo skill.
      family: test
      ---

      # Demo
    MARKDOWN
  end

  def write_demo_pattern(dir)
    File.write(File.join(dir, "patterns", "ruby", "demo.md"), <<~MARKDOWN, encoding: "UTF-8")
      ---
      name: demo
      description: Demo pattern.
      family: test
      ---

      # Demo
      ## Problem
      A test boundary.
      ## Use when
      Testing.
      ## Do not use when
      Not testing.
      ## Repository inspection
      Inspect.
      ## Implementation procedure
      Implement.
      ## Failure modes
      Fail.
      ## Testing
      Test.
      ## Review checklist
      Review.
      ## Related skills
      demo
    MARKDOWN
  end

  def write_fixture_files(dir)
    File.write(File.join(dir, "router", "ROUTING.md"), "# Routing
", encoding: "UTF-8")
    File.write(File.join(dir, "docs", "SKILL_CONTRACT.md"), "# Contract
", encoding: "UTF-8")
    File.write(File.join(dir, "AGENTS.md"), "# Agents
", encoding: "UTF-8")
  end

  def write_manifest(dir)
    File.write(File.join(dir, "skill-manifest.yml"), <<~YAML, encoding: "UTF-8")
      version: 2
      name: test-pack
      patterns:
        ruby:
          paths:
            - patterns/ruby/demo.md
      skills:
        demo:
          family: test
          path: skills/demo/SKILL.md
          triggers:
            - demo
      evaluations: {}
    YAML
  end

  def commit_source(dir)
    Open3.capture3("git", "-C", dir, "init", "-b", "main")
    Open3.capture3("git", "-C", dir, "config", "user.email", "test@example.com")
    Open3.capture3("git", "-C", dir, "config", "user.name", "Test")
    Open3.capture3("git", "-C", dir, "add", ".")
    stdout, stderr, status = Open3.capture3("git", "-C", dir, "commit", "-m", "test source")
    return if status.success?

    abort("git commit failed: #{stdout}
#{stderr}")
  end

  def install(source, project)
    previous = ENV.fetch("RUBY_AGENT_SKILLS_REPO", nil)
    ENV["RUBY_AGENT_SKILLS_REPO"] = source
    Open3.capture3(
      "bash", installer,
      "--scope", "project",
      "--agent", "agents",
      "--project", project
    )
  ensure
    previous ? ENV["RUBY_AGENT_SKILLS_REPO"] = previous : ENV.delete("RUBY_AGENT_SKILLS_REPO")
  end

  it "doctor passes for a verified installation" do
    source = build_source
    project = Dir.mktmpdir("agentic-rails-pack-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}
#{err}")

    target = File.join(project, ".agents", "skills")
    stdout, stderr, doctor_status = Open3.capture3(
      RbConfig.ruby, doctor, "--root", target, chdir: ROOT_DIR
    )

    expect(doctor_status).to(be_success, "#{stdout}
#{stderr}")
    expect(stdout).to(include("Ruby Agent Skills doctor passed"))
    expect(stdout).to(include("content verification: passed"))
  end

  it "doctor fails for a tampered installation" do
    source = build_source
    project = Dir.mktmpdir("agentic-rails-pack-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}
#{err}")

    target = File.join(project, ".agents", "skills")
    File.open(File.join(target, "demo", "SKILL.md"), "a", encoding: "UTF-8") do |file|
      file.write("tampered
")
    end

    _stdout, stderr, doctor_status = Open3.capture3(
      RbConfig.ruby, doctor, "--root", target, chdir: ROOT_DIR
    )

    expect(doctor_status).not_to(be_success)
    expect(stderr).to(include("skill"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/skill_pack_doctor_system_test.rb"))
  end
end
