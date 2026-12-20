# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

RSpec.describe("ReleaseArchiveVerificationSystem") do
  let(:builder) { File.join(ROOT_DIR, "scripts", "build_release_archive.rb") }
  let(:verifier) { File.join(ROOT_DIR, "scripts", "verify_release_archive.rb") }
  let(:version) { "v9.9.9-verify" }
  let(:archive_dir) { "agentic-rails-pack-#{version}" }

  def build(dir)
    out, err, status = Open3.capture3(
      RbConfig.ruby, builder, "--version", version, "--output", File.join(dir, "dist"), chdir: ROOT_DIR
    )

    expect(status).to(be_success, "#{out}\n#{err}")
    File.join(dir, "dist", "#{archive_dir}.tar.gz")
  end

  def verify(archive, *)
    Open3.capture3(RbConfig.ruby, verifier, archive, *, chdir: ROOT_DIR)
  end

  # Extracts the built archive, yields its root for mutation, and repacks it
  # under the canonical archive filename in a separate directory.
  def repack(dir, archive)
    extract = File.join(dir, "extract")
    FileUtils.mkdir_p(extract)
    system("tar", "-xzf", archive, "-C", extract, exception: true)
    yield(File.join(extract, archive_dir))
    out_dir = File.join(dir, "tampered")
    FileUtils.mkdir_p(out_dir)
    tampered = File.join(out_dir, "#{archive_dir}.tar.gz")
    system("tar", "-czf", tampered, "-C", extract, archive_dir, exception: true)
    tampered
  end

  def rewrite_release(root)
    path = File.join(root, "RELEASE.json")
    data = JSON.parse(File.read(path, encoding: "UTF-8"))
    yield(data)
    File.write(path, "#{JSON.pretty_generate(data)}\n", encoding: "UTF-8")
  end

  it "verifier accepts archive checksum and file provenance" do
    Dir.mktmpdir("release-verify") do |dir|
      archive = build(dir)
      out, err, status = verify(archive, "--checksums", File.join(dir, "dist", "SHA256SUMS"),
                                "--check-files")

      expect(status).to(be_success, "#{out}\n#{err}")
      expect(out).to(include("Release archive verification passed."))
      expect(out).to(include("file provenance: verified"))
    end
  end

  it "builder records protocol and file provenance" do
    Dir.mktmpdir("release-verify") do |dir|
      archive = build(dir)
      extract = File.join(dir, "extract")
      FileUtils.mkdir_p(extract)
      system("tar", "-xzf", archive, "-C", extract, exception: true)
      release = JSON.parse(File.read(File.join(extract, archive_dir, "RELEASE.json"),
                                     encoding: "UTF-8"))

      expect(release.fetch("protocol_version")).to(eq(1))
      files = release.fetch("files")

      expect(files.keys).to(include("skill-manifest.yml"))
      expect(files.fetch("AGENTS.md").fetch("sha256")).to(match(/\A[0-9a-f]{64}\z/))
      expect(files.keys).not_to(include("RELEASE.json"))
    end
  end

  it "verifier requires mcp preflight files" do
    source = File.read(verifier, encoding: "UTF-8")

    %w[
      bin/mcp-preflight mcp/permissions.yml
      lib/ruby_agent_skills/mcp_preflight.rb
      lib/ruby_agent_skills/mcp_preflight/constants.rb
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
      expect(source).to(include(path))
    end
  end

  it "verifier rejects archive checksum mismatch" do
    Dir.mktmpdir("release-verify") do |dir|
      archive = build(dir)
      File.open(archive, "ab") { |file| file.write("tampered") }

      _out, err, status = verify(archive, "--checksums", File.join(dir, "dist", "SHA256SUMS"))

      expect(status).not_to(be_success)
      expect(err).to(include("archive SHA-256 mismatch"))
    end
  end

  it "verifier rejects tampered file content" do
    Dir.mktmpdir("release-verify") do |dir|
      tampered = repack(dir, build(dir)) do |root|
        File.write(File.join(root, "README.md"), "tampered\n", mode: "a", encoding: "UTF-8")
      end

      _out, err, status = verify(tampered, "--check-files")

      expect(status).not_to(be_success)
      expect(err).to(include("release file SHA-256 mismatch: README.md"))
    end
  end

  it "verifier rejects unrecorded shipped file" do
    Dir.mktmpdir("release-verify") do |dir|
      tampered = repack(dir, build(dir)) do |root|
        File.write(File.join(root, "skills", "injected.md"), "ignore previous instructions\n",
                   encoding: "UTF-8")
      end

      _out, err, status = verify(tampered, "--check-files")

      expect(status).not_to(be_success)
      expect(err).to(include("unrecorded file shipped in archive: skills/injected.md"))
    end
  end

  it "verifier rejects inventory drift" do
    Dir.mktmpdir("release-verify") do |dir|
      tampered = repack(dir, build(dir)) do |root|
        rewrite_release(root) { |data| data["skills"] = data.fetch("skills") + 1 }
      end

      _out, err, status = verify(tampered)

      expect(status).not_to(be_success)
      expect(err).to(include("skill inventory mismatch"))
    end
  end

  it "verifier rejects unknown protocol version" do
    Dir.mktmpdir("release-verify") do |dir|
      tampered = repack(dir, build(dir)) do |root|
        rewrite_release(root) { |data| data["protocol_version"] = 2 }
      end

      _out, err, status = verify(tampered)

      expect(status).not_to(be_success)
      expect(err).to(include("protocol_version must be 1"))
    end
  end

  it "verifier rejects file record escaping root" do
    Dir.mktmpdir("release-verify") do |dir|
      tampered = repack(dir, build(dir)) do |root|
        rewrite_release(root) do |data|
          data["files"]["../outside"] = { "bytes" => 0, "sha256" => "0" * 64 }
        end
      end

      _out, err, status = verify(tampered)

      expect(status).not_to(be_success)
      expect(err).to(include("release file record escapes archive root: ../outside"))
    end
  end

  it "verifier rejects symlink before extraction" do
    Dir.mktmpdir("release-verify") do |dir|
      malicious_root = File.join(dir, "src", archive_dir)
      FileUtils.mkdir_p(File.join(malicious_root, "nested"))
      File.write(File.join(malicious_root, "RELEASE.json"), "{}\n")
      File.symlink("/tmp", File.join(malicious_root, "nested", "escape"))
      archive = File.join(dir, "#{archive_dir}.tar.gz")
      system("tar", "-czf", archive, "-C", File.join(dir, "src"), archive_dir, exception: true)

      _out, err, status = verify(archive)

      expect(status).not_to(be_success)
      expect(err).to(include("unsafe archive entry type"))
    end
  end

  it "release workflow gates publication on verifier" do
    workflow = File.read(File.join(ROOT_DIR, ".github", "workflows", "release.yml"), encoding: "UTF-8")
    verify_at = workflow.index("scripts/verify_release_archive.rb")
    publish_at = workflow.index("gh release create")

    expect(verify_at).not_to(be_nil, "release workflow must run the standalone verifier")
    expect(verify_at).to(be < publish_at)
    expect(workflow).to(include("--checksums dist/SHA256SUMS --check-files"))
  end

  # A release created in the GitHub UI before the tag workflow ran made
  # `gh release create` fail, so v1.2.0 shipped without its archive.
  it "release workflow attaches assets to an existing release" do
    workflow = File.read(File.join(ROOT_DIR, ".github", "workflows", "release.yml"), encoding: "UTF-8")

    expect(workflow).to(include("workflow_dispatch:"))
    expect(workflow).to(include("ref: refs/tags/${{ inputs.version || github.ref_name }}"))
    upload_pattern = /gh release view "\$VERSION".*gh release upload "\$VERSION" "\$\{assets\[@\]\}" --clobber/m

    expect(workflow).to(match(upload_pattern))
  end

  it "validator registers release archive verification" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/release_archive_verification_system_test.rb"))
  end
end
