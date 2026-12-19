# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "ruby_agent_skills/skill_pack"

RSpec.describe("SkillPackDualRegisteredPatternSystem") do
  let(:manifest_yaml) do
    <<~YAML
      version: 2
      patterns:
        ruby:
          paths:
            - patterns/one/cross-listed.md
        testing:
          paths:
            - patterns/one/cross-listed.md
      skills:
        demo:
          family: ruby
          path: skills/demo/SKILL.md
          triggers:
            - demo
      evaluations: {}
    YAML
  end

  def build_pack
    root = Dir.mktmpdir("skill-pack-dual")
    FileUtils.mkdir_p(File.join(root, "skills", "demo"))
    FileUtils.mkdir_p(File.join(root, "patterns", "one"))
    File.write(File.join(root, "skills", "demo", "SKILL.md"),
               "---\nname: demo\ndescription: Demo.\n---\n\n# Demo\n")
    File.write(File.join(root, "patterns", "one", "cross-listed.md"), "# Cross-listed\n")
    File.write(File.join(root, "skill-manifest.yml"), manifest_yaml)
    root
  end

  it "resolves without ambiguity" do
    pack = RubyAgentSkills::SkillPack.new(root: build_pack)

    expect(pack.__send__(:resolve_pattern, "cross-listed")).to(eq("patterns/one/cross-listed.md"))
  end

  it "materialize succeeds" do
    root = build_pack
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.materialize(
      evaluation: { "prompt" => "Demo", "skills" => ["demo"],
                    "patterns" => ["pattern:cross-listed"] },
      workspace: Dir.mktmpdir("workspace"),
    )

    expect(File.read(File.join(result.fetch("patterns_dir"), "one", "cross-listed.md"),
                     encoding: "UTF-8")).to(eq("# Cross-listed\n"))
  end
end
