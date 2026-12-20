# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe("ReleaseArchiveSystem") do
  let(:builder) { File.join(ROOT_DIR, "scripts", "build_release_archive.rb") }
  let(:installer) { File.join(ROOT_DIR, "bin", "install") }

  let(:version) { "v9.9.9-test" }
  let(:archive_dir) { "agentic-rails-pack-#{version}" }

  def manifest
    YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"),
                   permitted_classes: [], aliases: false)
  end

  def expected_skill_count
    manifest.fetch("skills").length
  end

  def git_sha
    out, _err, status = Open3.capture3("git", "-C", ROOT_DIR, "rev-parse", "HEAD")
    raise(StandardError, "git rev-parse failed") unless status.success?

    out.strip
  end

  def build_archive(output_dir)
    out, err, status = Open3.capture3(
      RbConfig.ruby, builder,
      "--version", version,
      "--output", output_dir,
      chdir: ROOT_DIR
    )

    expect(status).to(be_success, "#{out}\n#{err}")
    File.join(output_dir, "agentic-rails-pack-#{version}.tar.gz")
  end

  def install_from(extracted, project)
    Open3.capture3(
      { "RUBY_AGENT_SKILLS_REPO" => extracted },
      "bash", installer,
      "--scope", "project",
      "--agent", "agents",
      "--project", project,
      chdir: ROOT_DIR
    )
  end

  it "archive builds with provenance and checksum" do
    Dir.mktmpdir("release-archive") do |dir|
      archive = build_archive(dir)

      expect(File.file?(archive)).to(be(true))
      expect(File.file?(File.join(dir, "SHA256SUMS"))).to(be(true))
      expect(File.file?(File.join(dir, "release-notes.md"))).to(be(true))

      sums = File.read(File.join(dir, "SHA256SUMS"), encoding: "UTF-8")
      recorded = sums[/\A([0-9a-f]{64})  /, 1]

      expect(recorded).to(eq(Digest::SHA256.file(archive).hexdigest))

      Dir.mktmpdir("release-extract") do |extracted|
        _out, err, status = Open3.capture3("tar", "-xzf", archive, "-C", extracted)

        expect(status).to(be_success, err)

        archive_root = File.join(extracted, archive_dir)

        expect(File.directory?(archive_root)).to(be(true),
                                                 "archive must extract into #{archive_dir}/")

        release = JSON.parse(File.read(File.join(archive_root, "RELEASE.json"),
                                       encoding: "UTF-8"))

        expect(release.fetch("version")).to(eq(version))
        expect(release.fetch("git_sha")).to(eq(git_sha))
        expect(release.fetch("skills")).to(eq(expected_skill_count))

        %w[
          AGENTS.md LICENSE README.md CHANGELOG.md SECURITY.md CONTRIBUTING.md
          skill-manifest.yml router/ROUTING.md docs/EVAL_RESULT_SCHEMA.md
          docs/RUNTIME_COMPATIBILITY.md docs/SKILL_CONTRACT.md
          docs/VERIFY_CHANGE.md
          bin/install bin/skill-pack-compatibility bin/skill-pack-verify
          bin/skill-pack-doctor bin/stack-minimality
          bin/mcp-preflight mcp/permissions.yml
          lib/ruby_agent_skills/mcp_preflight.rb
          lib/ruby_agent_skills/mcp_preflight/constants.rb
          lib/ruby_agent_skills/mcp_preflight/discovery_result.rb
          lib/ruby_agent_skills/mcp_preflight/tool_inventory.rb
          lib/ruby_agent_skills/mcp_preflight/stdio_client.rb
          lib/ruby_agent_skills/mcp_preflight/stdio_environment.rb
          lib/ruby_agent_skills/mcp_preflight/http_transport.rb
          lib/ruby_agent_skills/mcp_preflight/legacy_http_probe.rb
          lib/ruby_agent_skills/mcp_preflight/policy.rb
          lib/ruby_agent_skills/mcp_preflight/policy_validator.rb
          lib/ruby_agent_skills/mcp_preflight/json_line_reader.rb
          lib/ruby_agent_skills/mcp_preflight/stdio_protocol.rb
          lib/ruby_agent_skills/mcp_preflight/stdio_tool_list.rb
          lib/ruby_agent_skills/mcp_preflight/stdio_probe.rb
          lib/ruby_agent_skills/mcp_preflight/http_response.rb
          lib/ruby_agent_skills/mcp_preflight/streamable_http_probe.rb
          lib/ruby_agent_skills/mcp_preflight/server_probe.rb
          lib/ruby_agent_skills/mcp_preflight/runner.rb
        ].each do |path|
          expect(File.file?(File.join(archive_root, path))).to(be(true), "archive missing #{path}")
        end
        expect(File.file?(File.join(archive_root, "skills", "ruby-clean-code",
                                    "SKILL.md"))).to(be(true))
        expect(File.executable?(File.join(archive_root, "bin", "mcp-preflight"))).to(be(true))
        expect(File.exist?(File.join(archive_root, ".git"))).to(be(false),
                                                                "archive must not ship git history")
      end
    end
  end

  it "offline install from extracted archive records release provenance" do
    Dir.mktmpdir("release-archive") do |dir|
      archive = build_archive(dir)

      Dir.mktmpdir("release-extract") do |extracted|
        _out, err, status = Open3.capture3("tar", "-xzf", archive, "-C", extracted)

        expect(status).to(be_success, err)

        project = File.join(dir, "project")
        FileUtils.mkdir_p(project)
        archive_root = File.join(extracted, archive_dir)
        out, err, status = install_from(archive_root, project)

        expect(status).to(be_success, "#{out}\n#{err}")

        target = File.join(project, ".agents", "skills")
        metadata = JSON.parse(File.read(
                                File.join(target, ".ruby-agent-skills",
                                          "INSTALLATION.json"), encoding: "UTF-8"
                              ))

        expect(metadata.dig("source", "requested_ref")).to(eq(version))
        expect(metadata.dig("source", "resolved_git_sha")).to(eq(git_sha))
        expect(metadata.fetch("inventory").fetch("skills")).to(eq(expected_skill_count))

        verify = File.join(target, ".ruby-agent-skills", "skill-pack-verify")
        vout, verr, vstatus = Open3.capture3(RbConfig.ruby, verify, "--root", target)

        expect(vstatus).to(be_success, "#{vout}\n#{verr}")
      end
    end
  end

  it "archive builds reproducibly" do
    Dir.mktmpdir("release-archive") do |dir|
      build_archive(dir)
      first = Digest::SHA256.file(File.join(dir, "agentic-rails-pack-#{version}.tar.gz")).hexdigest
      build_archive(dir)
      second = Digest::SHA256.file(File.join(dir, "agentic-rails-pack-#{version}.tar.gz")).hexdigest

      expect(second).to(eq(first))
    end
  end

  it "release notes include version-specific notes when present" do
    Dir.mktmpdir("release-notes") do |dir|
      notes_dir = File.join(dir, "notes")
      FileUtils.mkdir_p(notes_dir)
      File.write(File.join(notes_dir, "#{version}.md"), "### Deprecated\n\nold-skill moved.\n")
      out, err, status = Open3.capture3(RbConfig.ruby, builder, "--version", version,
                                        "--output", File.join(dir, "dist"),
                                        "--notes-dir", notes_dir, chdir: ROOT_DIR)

      expect(status).to(be_success, "#{out}\n#{err}")
      notes = File.read(File.join(dir, "dist", "release-notes.md"), encoding: "UTF-8")

      expect(notes).to(include("## Changes in this release\n\n### Deprecated\n\nold-skill moved."))
    end
  end

  # The release notes must still document where deprecated and relocated
  # skills moved so upgrading users always have a migration path.
  it "next release notes name every deprecation replacement" do
    notes = File.read(File.join(ROOT_DIR, "docs", "releases", "v1.2.0.md"), encoding: "UTF-8")
    manifest = YAML.safe_load_file(File.join(ROOT_DIR, "skill-manifest.yml"))
    targets = manifest.fetch("deprecations").transform_values { |entry| entry.fetch("replacement") }
                      .merge(manifest.fetch("relocated_skills"))

    targets.each do |skill, full_target|
      replacement = full_target.delete_prefix("react-agent-skills / ")

      expect(notes).to(include("| #{skill} | #{replacement} |"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/release_archive_system_test.rb"))
  end
end
