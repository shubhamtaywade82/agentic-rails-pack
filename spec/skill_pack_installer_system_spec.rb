# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("SkillPackInstallerSystem") do
  let(:installer) { File.join(ROOT_DIR, "bin", "install") }
  let(:verifier) { File.join(ROOT_DIR, "bin", "skill-pack-verify") }

  def git(repo, *)
    _out, err, status = Open3.capture3("git", "-C", repo, *)
    abort("git failed: #{err}") unless status.success?
  end

  def build_source(skill_name: "demo-skill", retired: {}, relocated: {})
    dir = Dir.mktmpdir("ruby-agent-skills-source")
    create_source_directories(dir, skill_name)
    write_source_files(dir, skill_name)
    copy_source_tools(dir)
    File.write(File.join(dir, "skill-manifest.yml"), source_manifest(skill_name, retired, relocated),
               encoding: "UTF-8")
    initialize_source_repository(dir)
    dir
  end

  def create_source_directories(dir, skill_name)
    FileUtils.mkdir_p(File.join(dir, "skills", skill_name, "references"))
    FileUtils.mkdir_p(File.join(dir, "patterns", "ruby"))
    FileUtils.mkdir_p(File.join(dir, "router"))
    FileUtils.mkdir_p(File.join(dir, "docs"))
    FileUtils.mkdir_p(File.join(dir, "bin"))
    FileUtils.mkdir_p(File.join(dir, "lib", "ruby_agent_skills"))
  end

  def write_source_files(dir, skill_name)
    files = {
      "skills/#{skill_name}/SKILL.md" =>
        "---\nname: #{skill_name}\ndescription: Test skill.\n---\n\n# Demo\n",
      "skills/#{skill_name}/references/detail.md" => "# Detail\n",
      "patterns/ruby/demo.md" => "# Demo pattern\n",
      "router/ROUTING.md" => "# Routing\n",
      "docs/SKILL_CONTRACT.md" => "# Contract\n",
      "AGENTS.md" => "# Agents\n",
    }
    files.each { |relative, content| write_source_file(dir, relative, content) }
  end

  def write_source_file(dir, relative, content)
    path = File.join(dir, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content, encoding: "UTF-8")
  end

  def copy_source_tools(dir)
    FileUtils.cp(verifier, File.join(dir, "bin", "skill-pack-verify"))
    File.write(File.join(dir, "bin", "stack-minimality"), "#!/usr/bin/env ruby\nputs \"ok\"\n",
               encoding: "UTF-8")
    FileUtils.cp(
      File.join(ROOT_DIR, "bin", "skill-pack-compatibility"),
      File.join(dir, "bin", "skill-pack-compatibility"),
    )
    FileUtils.cp(File.join(ROOT_DIR, "bin", "verify-change"), File.join(dir, "bin", "verify-change"))
    %w[change_verifier runtime_profile version_constraint].each do |name|
      FileUtils.cp(File.join(ROOT_DIR, "lib", "ruby_agent_skills", "#{name}.rb"),
                   File.join(dir, "lib", "ruby_agent_skills", "#{name}.rb"))
    end
  end

  def source_manifest(skill_name, retired, relocated)
    retired_block = retired_manifest_lines(retired)
    relocated_block = relocated_manifest_lines(relocated)
    <<~YAML
      version: 2
      name: test-pack
      #{retired_block}
      #{relocated_block}
      patterns:
        testing:
          paths: []
        ruby:
          paths:
            - patterns/ruby/demo.md
      skills:
        #{skill_name}:
          family: ruby
          path: skills/#{skill_name}/SKILL.md
          triggers:
            - demo
      evaluations: {}
    YAML
  end

  def retired_manifest_lines(retired)
    return "" if retired.empty?

    "retired_skills:\n#{retired.map { |old, new_name| "  #{old}: #{new_name}" }.join("\n")}"
  end

  def relocated_manifest_lines(relocated)
    return "" if relocated.empty?

    "relocated_skills:\n#{relocated.map { |old, target| "  #{old}: #{target}" }.join("\n")}"
  end

  def initialize_source_repository(dir)
    git(dir, "init", "-b", "main")
    git(dir, "config", "user.email", "test@example.com")
    git(dir, "config", "user.name", "Test")
    git(dir, "add", ".")
    git(dir, "commit", "-m", "test source")
  end

  def install(source, project, ref: "main")
    ENV["RUBY_AGENT_SKILLS_REPO"] = source
    Open3.capture3(
      "bash", installer,
      "--scope", "project",
      "--agent", "agents",
      "--project", project,
      "--ref", ref,
      chdir: ROOT_DIR
    )
  ensure
    ENV.delete("RUBY_AGENT_SKILLS_REPO")
  end

  it "installer copies skills patterns and provenance" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")
    target = File.join(project, ".agents", "skills")

    expect(File.file?(File.join(target, "demo-skill", "SKILL.md"))).to(be(true))
    expect(File.file?(File.join(target, ".ruby-agent-skills", "patterns", "ruby", "demo.md")))
      .to(be(true))
    expect(File.file?(File.join(target, ".ruby-agent-skills", "skill-manifest.yml"))).to(be(true))
    expect(File.file?(File.join(target, ".ruby-agent-skills", "skill-pack-verify"))).to(be(true))
    expect(File.file?(File.join(target, ".ruby-agent-skills", "bin", "stack-minimality")))
      .to(be(true))

    verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).to(be_success, "#{verify_out}\n#{verify_err}")

    metadata = JSON.parse(File.read(File.join(target, ".ruby-agent-skills", "INSTALLATION.json"),
                                    encoding: "UTF-8"))

    expect(metadata.fetch("protocol_version")).to(eq(1))
    expect(metadata.fetch("inventory").fetch("skills")).to(eq(1))
    expect(metadata.fetch("inventory").fetch("patterns")).to(eq(1))
    expect(metadata.fetch("source").fetch("resolved_git_sha").length).to(eq(40))
  end

  it "installer accepts a commit sha ref" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    source_sha = `git -C #{source} rev-parse HEAD`.strip

    out, err, status = install(source, project, ref: source_sha)

    expect(status).to(be_success, "#{out}\n#{err}")
    target = File.join(project, ".agents", "skills")
    metadata = JSON.parse(File.read(File.join(target, ".ruby-agent-skills", "INSTALLATION.json"),
                                    encoding: "UTF-8"))

    expect(metadata.fetch("source").fetch("resolved_git_sha")).to(eq(source_sha))
  end

  it "verifier rejects tampered skill" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")
    skill_path = File.join(target, "demo-skill", "SKILL.md")
    File.open(skill_path, "a", encoding: "UTF-8") { |file| file.write("tampered\n") }

    _verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).not_to(be_success)
    expect(verify_err).to(include("skill"))
  end

  it "installer records skill references" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")
    target = File.join(project, ".agents", "skills")

    expect(File.file?(File.join(target, "demo-skill", "references", "detail.md"))).to(be(true))

    metadata = JSON.parse(File.read(File.join(target, ".ruby-agent-skills", "INSTALLATION.json"),
                                    encoding: "UTF-8"))
    recorded = metadata.fetch("integrity").fetch("skill_files").map { |entry| entry.fetch("path") }

    expect(recorded.sort).to(eq(["demo-skill/SKILL.md", "demo-skill/references/detail.md"]))
  end

  it "verifier rejects tampered skill reference" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")
    File.open(File.join(target, "demo-skill", "references", "detail.md"), "a",
              encoding: "UTF-8") do |file|
      file.write("tampered\n")
    end

    _verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).not_to(be_success)
    expect(verify_err)
      .to(include("skill file SHA-256 mismatch: demo-skill/references/detail.md"))
  end

  it "verifier rejects injected skill reference" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")
    File.write(File.join(target, "demo-skill", "references", "injected.md"), "# Injected\n",
               encoding: "UTF-8")

    _verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).not_to(be_success)
    expect(verify_err)
      .to(include("unrecorded skill file: demo-skill/references/injected.md"))
  end

  it "verifier rejects tampered minimality tool" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")
    tool_path = File.join(target, ".ruby-agent-skills", "bin", "stack-minimality")
    File.open(tool_path, "a", encoding: "UTF-8") { |file| file.write("tampered\n") }

    _verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).not_to(be_success)
    expect(verify_err).to(include("tool SHA-256 mismatch"))
  end

  it "installed verify change runs from the pack and is hash verified" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    pack = File.join(project, ".agents", "skills", ".ruby-agent-skills")
    listed, list_status = Open3.capture2(RbConfig.ruby,
                                         File.join(pack, "bin", "verify-change"),
                                         "--list-checks")
    metadata = JSON.parse(File.read(File.join(pack, "INSTALLATION.json"), encoding: "UTF-8"))
    hashed = metadata.dig("integrity", "tools").map { |tool| tool.fetch("path") }

    expect(list_status).to(be_success)
    expect(listed.split).to(include("rubocop"))
    expect(hashed).to(include("lib/ruby_agent_skills/change_verifier.rb"))
    File.open(File.join(pack, "lib", "ruby_agent_skills", "change_verifier.rb"), "a") do |file|
      file.write("#\n")
    end
    _out, verify_err, verify_status = Open3.capture3(RbConfig.ruby, verifier, "--root",
                                                     File.dirname(pack), chdir: ROOT_DIR)

    expect(verify_status).not_to(be_success)
    expect(verify_err).to(include("tool SHA-256 mismatch"))
  end

  it "verifier rejects tampered pattern" do
    source = build_source
    project = Dir.mktmpdir("ruby-agent-skills-project")
    out, err, status = install(source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")
    pattern_path = File.join(target, ".ruby-agent-skills", "patterns", "ruby", "demo.md")
    File.open(pattern_path, "a", encoding: "UTF-8") { |file| file.write("tampered\n") }

    _verify_out, verify_err, verify_status = Open3.capture3(
      RbConfig.ruby, verifier, "--root", target, chdir: ROOT_DIR
    )

    expect(verify_status).not_to(be_success)
    expect(verify_err).to(include("pattern file SHA-256 mismatch"))
  end

  it "installer removes skills missing from new source" do
    old_source = build_source(skill_name: "old-skill")
    new_source = build_source(skill_name: "new-skill")
    project = Dir.mktmpdir("ruby-agent-skills-project")

    out, err, status = install(old_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")
    out, err, status = install(new_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    target = File.join(project, ".agents", "skills")

    expect(Dir.exist?(File.join(target, "old-skill"))).to(be(false))
    expect(Dir.exist?(File.join(target, "new-skill"))).to(be(true))
  end

  it "installer reports retired skill replacement" do
    old_source = build_source(skill_name: "old-skill")
    new_source = build_source(skill_name: "new-skill", retired: { "old-skill" => "new-skill" })
    project = Dir.mktmpdir("ruby-agent-skills-project")

    out, err, status = install(old_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")
    out, err, status = install(new_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    expect(Dir.exist?(File.join(project, ".agents", "skills", "old-skill"))).to(be(false))
    expect(out).to(include("Removed retired skill old-skill (merged into new-skill)."))
  end

  it "installer reports skill relocated to another pack" do
    old_source = build_source(skill_name: "old-skill")
    new_source = build_source(skill_name: "new-skill",
                              relocated: { "old-skill" => "other-pack / old-skill" })
    project = Dir.mktmpdir("ruby-agent-skills-project")

    out, err, status = install(old_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")
    out, err, status = install(new_source, project)

    expect(status).to(be_success, "#{out}\n#{err}")

    expect(Dir.exist?(File.join(project, ".agents", "skills", "old-skill"))).to(be(false))
    expect(out)
      .to(include("Removed relocated skill old-skill (moved to other-pack / old-skill;"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/skill_pack_installer_system_test.rb"))
    expect(validator).to(include("test/skill_pack_verification_system_test.rb"))
  end
end
