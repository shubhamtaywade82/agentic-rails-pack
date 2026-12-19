# frozen_string_literal: true

require "open3"
require "tmpdir"
require "fileutils"

RSpec.describe "PackReferenceIntegritySystem" do
  ROOT_0297ed = File.expand_path("..", __dir__)
  def audit_path; File.join(ROOT_0297ed, "scripts", "audit_pack_reference_integrity.rb"); end

  def run_audit(root)
    out, _err, status = Open3.capture3("ruby", audit_path, "--root", root)
    { out: out, status: status }
  end

  def write_skill(root, relative, text)
    path = File.join(root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  it "shipped skills and patterns pass the audit" do
    result = run_audit(ROOT_0297ed)

    expect(result[:status]).to be_success
    expect(result[:out]).to include("Pack reference integrity audit passed.")
  end

  it "flags restated pack argv" do
    Dir.mktmpdir do |root|
      write_skill(root, "skills/demo/SKILL.md", "Run `bundle exec rubocop` before commit.\n")
      result = run_audit(root)

      expect(result[:status]).not_to be_success
      expect(result[:out]).to include("skills/demo/SKILL.md:1")
      expect(result[:out]).to include("restates pack-owned command data")
    end
  end

  it "pack references are clean" do
    Dir.mktmpdir do |root|
      write_skill(root, "skills/demo/SKILL.md",
                  "Run the pack lint command (`agentic-rails-pack#commands.lint`).\n")
      result = run_audit(root)

      expect(result[:status]).to be_success
    end
  end

  it "exempt template requires its marker" do
    Dir.mktmpdir do |root|
      relative = "skills/rails-quality-gate/references/gate-script-template.md"
      write_skill(root, relative, "# Gate Script Template\n\nbundle exec rubocop\n")
      result = run_audit(root)

      expect(result[:status]).not_to be_success
      expect(result[:out]).to include("missing its cd04-exempt marker comment")
    end
  end

  it "exempt template with marker is skipped" do
    Dir.mktmpdir do |root|
      relative = "skills/rails-quality-gate/references/gate-script-template.md"
      write_skill(root, relative, "<!-- cd04-exempt: generated template -->\nbundle exec rubocop\n")
      result = run_audit(root)

      expect(result[:status]).to be_success
    end
  end
end
