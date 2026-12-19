# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"
require "fileutils"

RSpec.describe("PublishReadinessSystem") do
  let(:required_tools) { %w[bash dirname git] }

  let(:tool_dir) { Dir.mktmpdir("toolless-path") }

  before do
    required_tools.each do |tool|
      path = ENV.fetch("PATH").split(File::PATH_SEPARATOR).map { |dir| File.join(dir, tool) }
                .find { |candidate| File.executable?(candidate) }
      File.symlink(path, File.join(tool_dir, tool))
    end
  end

  after do
    FileUtils.remove_entry(tool_dir)
  end

  it "spec check reports unavailable without skills ref" do
    _out, err, status = Open3.capture3({ "PATH" => tool_dir },
                                       File.join(ROOT_DIR, "bin", "skills-spec-check"))

    expect(status.exitstatus).to(eq(3))
    expect(err).to(include("skills-ref unavailable"))
  end

  it "readiness never reports missing tools as ready" do
    out, _err, status = Open3.capture3({ "PATH" => tool_dir }, RbConfig.ruby,
                                       File.join(ROOT_DIR, "bin", "publish-readiness"),
                                       "--only", "spec,cli_list,cli_install")

    expect(status).not_to(be_success)
    expect(out).to(include("| spec | unavailable |"))
    expect(out).to(match(/\| cli_list \| unavailable \| npx not found \|.*Result: NOT READY/m))
  end

  it "readiness rejects unknown checks" do
    _out, err, status = Open3.capture3(RbConfig.ruby,
                                       File.join(ROOT_DIR, "bin", "publish-readiness"),
                                       "--only", "publish")

    expect(status).not_to(be_success)
    expect(err).to(include("unknown checks: publish"))
  end

  it "every skill declares the repository license" do
    expect(File.read(File.join(ROOT_DIR, "LICENSE"),
                     encoding: "UTF-8")).to(match(/\AMIT License/))

    Dir[File.join(ROOT_DIR, "skills", "*", "SKILL.md")].each do |path|
      frontmatter = File.read(path, encoding: "UTF-8")[/\A---\n(.*?)\n---\n/m, 1]

      expect(YAML.safe_load(frontmatter)["license"]).to(eq("MIT"))
    end
  end

  it "ci runs the official specification check" do
    workflow = File.read(File.join(ROOT_DIR, ".github", "workflows", "validate.yml"),
                         encoding: "UTF-8")
    reusable = File.read(File.join(ROOT_DIR, ".github", "workflows", "reusable-ruby-ci.yml"),
                         encoding: "UTF-8")

    has_check = workflow.include?("bin/skills-spec-check") ||
                reusable.include?("bin/skills-spec-check")
    expect(has_check).to(be(true))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/publish_readiness_system_test.rb"))
  end
end
