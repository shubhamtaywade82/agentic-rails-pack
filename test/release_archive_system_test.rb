# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

class ReleaseArchiveSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  BUILDER = File.join(ROOT, "scripts", "build_release_archive.rb")
  INSTALLER = File.join(ROOT, "bin", "install")

  VERSION = "v9.9.9-test"
  ARCHIVE_DIR = "agentic-rails-pack-#{VERSION}".freeze

  def manifest
    YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"),
                   permitted_classes: [], aliases: false)
  end

  def expected_skill_count
    manifest.fetch("skills").length
  end

  def git_sha
    out, _err, status = Open3.capture3("git", "-C", ROOT, "rev-parse", "HEAD")
    raise("git rev-parse failed") unless status.success?

    out.strip
  end

  def build_archive(output_dir)
    out, err, status = Open3.capture3(
      RbConfig.ruby, BUILDER,
      "--version", VERSION,
      "--output", output_dir,
      chdir: ROOT
    )

    assert_predicate(status, :success?, "#{out}\n#{err}")
    File.join(output_dir, "agentic-rails-pack-#{VERSION}.tar.gz")
  end

  def install_from(extracted, project)
    Open3.capture3(
      { "RUBY_AGENT_SKILLS_REPO" => extracted },
      "bash", INSTALLER,
      "--scope", "project",
      "--agent", "agents",
      "--project", project,
      chdir: ROOT
    )
  end

  def test_archive_builds_with_provenance_and_checksum
    Dir.mktmpdir("release-archive") do |dir|
      archive = build_archive(dir)

      assert(File.file?(archive))
      assert(File.file?(File.join(dir, "SHA256SUMS")))
      assert(File.file?(File.join(dir, "release-notes.md")))

      sums = File.read(File.join(dir, "SHA256SUMS"), encoding: "UTF-8")
      recorded = sums[/\A([0-9a-f]{64})  /, 1]
      require("digest")

      assert_equal(Digest::SHA256.file(archive).hexdigest, recorded)

      Dir.mktmpdir("release-extract") do |extracted|
        _out, err, status = Open3.capture3("tar", "-xzf", archive, "-C", extracted)

        assert_predicate(status, :success?, err)

        archive_root = File.join(extracted, ARCHIVE_DIR)

        assert(File.directory?(archive_root), "archive must extract into #{ARCHIVE_DIR}/")

        release = JSON.parse(File.read(File.join(archive_root, "RELEASE.json"), encoding: "UTF-8"))

        assert_equal(VERSION, release.fetch("version"))
        assert_equal(git_sha, release.fetch("git_sha"))
        assert_equal(expected_skill_count, release.fetch("skills"))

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
          assert(File.file?(File.join(archive_root, path)), "archive missing #{path}")
        end
        assert(File.file?(File.join(archive_root, "skills", "ruby-clean-code", "SKILL.md")))
        assert(File.executable?(File.join(archive_root, "bin", "mcp-preflight")))
        refute_path_exists(File.join(archive_root, ".git"), "archive must not ship git history")
      end
    end
  end

  def test_offline_install_from_extracted_archive_records_release_provenance
    Dir.mktmpdir("release-archive") do |dir|
      archive = build_archive(dir)

      Dir.mktmpdir("release-extract") do |extracted|
        _out, err, status = Open3.capture3("tar", "-xzf", archive, "-C", extracted)

        assert_predicate(status, :success?, err)

        project = File.join(dir, "project")
        FileUtils.mkdir_p(project)
        archive_root = File.join(extracted, ARCHIVE_DIR)
        out, err, status = install_from(archive_root, project)

        assert_predicate(status, :success?, "#{out}\n#{err}")

        target = File.join(project, ".agents", "skills")
        metadata = JSON.parse(File.read(
                                File.join(target, ".ruby-agent-skills",
                                          "INSTALLATION.json"), encoding: "UTF-8"
                              ))

        assert_equal(VERSION, metadata.dig("source", "requested_ref"))
        assert_equal(git_sha, metadata.dig("source", "resolved_git_sha"))
        assert_equal(expected_skill_count, metadata.fetch("inventory").fetch("skills"))

        verify = File.join(target, ".ruby-agent-skills", "skill-pack-verify")
        vout, verr, vstatus = Open3.capture3(RbConfig.ruby, verify, "--root", target)

        assert_predicate(vstatus, :success?, "#{vout}\n#{verr}")
      end
    end
  end

  def test_archive_build_is_reproducible
    Dir.mktmpdir("release-archive") do |dir|
      build_archive(dir)
      require("digest")
      first = Digest::SHA256.file(File.join(dir, "agentic-rails-pack-#{VERSION}.tar.gz")).hexdigest
      build_archive(dir)
      second = Digest::SHA256.file(File.join(dir, "agentic-rails-pack-#{VERSION}.tar.gz")).hexdigest

      assert_equal(first, second)
    end
  end

  def test_release_notes_include_version_specific_notes_when_present
    Dir.mktmpdir("release-notes") do |dir|
      notes_dir = File.join(dir, "notes")
      FileUtils.mkdir_p(notes_dir)
      File.write(File.join(notes_dir, "#{VERSION}.md"), "### Deprecated\n\nold-skill moved.\n")
      out, err, status = Open3.capture3(RbConfig.ruby, BUILDER, "--version", VERSION,
                                        "--output", File.join(dir, "dist"),
                                        "--notes-dir", notes_dir, chdir: ROOT)

      assert_predicate(status, :success?, "#{out}\n#{err}")
      notes = File.read(File.join(dir, "dist", "release-notes.md"), encoding: "UTF-8")

      assert_includes(notes, "## Changes in this release\n\n### Deprecated\n\nold-skill moved.")
    end
  end

  # The release notes must still document where deprecated and relocated
  # skills moved so upgrading users always have a migration path.
  def test_next_release_notes_name_every_deprecation_replacement
    notes = File.read(File.join(ROOT, "docs", "releases", "v1.2.0.md"), encoding: "UTF-8")
    manifest = YAML.safe_load_file(File.join(ROOT, "skill-manifest.yml"))
    targets = manifest.fetch("deprecations").transform_values { |entry| entry.fetch("replacement") }
                      .merge(manifest.fetch("relocated_skills"))

    targets.each do |skill, full_target|
      replacement = full_target.delete_prefix("react-agent-skills / ")

      assert_includes(notes, "| #{skill} | #{replacement} |")
    end
  end

  def test_validator_executes_this_system_test
    validator = File.read(File.join(ROOT, "bin", "validate"), encoding: "UTF-8")

    assert_includes(validator, "test/release_archive_system_test.rb")
  end
end
