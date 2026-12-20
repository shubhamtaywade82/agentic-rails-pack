# frozen_string_literal: true

require "json"
require "tmpdir"
require "yaml"
require_relative "../lib/ruby_agent_skills/skill_pack"

RSpec.describe("SkillPackSystem") do
  def capture_error
    yield
    nil
  rescue StandardError => e
    e
  end

  # Compatibility scenarios intentionally share one integration boundary.
  def set_skill_compatibility(manifest, requirement)
    data = YAML.safe_load(
      File.read(manifest, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
    data.fetch("skills").fetch("demo")["compatibility"] = { "ruby" => requirement }
    File.write(manifest, YAML.dump(data), encoding: "UTF-8")
  end

  def build_pack
    root = Dir.mktmpdir("skill-pack")
    %w[skills/demo skills/demo/references patterns/one patterns/two].each do |path|
      FileUtils.mkdir_p(File.join(root, path))
    end
    {
      "skills/demo/SKILL.md" => "---\nname: demo\ndescription: Demo.\n---\n\n# Demo\n",
      "skills/demo/references/detail.md" => "# Detail\n",
      "patterns/one/shared.md" => "# One\n",
      "patterns/two/shared.md" => "# Two\n",
    }.each do |path, content|
      File.write(File.join(root, path), content)
    end
    File.write(
      File.join(root, "skill-manifest.yml"),
      <<~YAML,
        version: 2
        patterns:
          ruby:
            paths:
              - patterns/one/shared.md
              - patterns/two/shared.md
        skills:
          demo:
            family: ruby
            path: skills/demo/SKILL.md
            triggers:
              - demo
        evaluations: {}
      YAML
    )
    root
  end

  it "materialized manifest records skill manifest digest" do
    root = build_pack
    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.materialize(
      evaluation: { "prompt" => "Demo", "skills" => ["demo"],
                    "patterns" => ["pattern:patterns/one/shared"] },
      workspace:,
    )

    manifest = JSON.parse(File.read(result.fetch("manifest"), encoding: "UTF-8"))

    expect(manifest.fetch("skill_manifest_sha256"))
      .to(eq(Digest::SHA256.file(File.join(root, "skill-manifest.yml")).hexdigest))
    expect(File.directory?(result.fetch("skills_dir"))).to(be(true))
    expect(File.directory?(result.fetch("patterns_dir"))).to(be(true))
  end

  it "materialized skill carries its references" do
    root = build_pack
    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.materialize(
      evaluation: { "prompt" => "Demo", "skills" => ["demo"],
                    "patterns" => [] }, workspace:
    )

    reference = File.join(result.fetch("skills_dir"), "demo", "references", "detail.md")

    expect(File.read(reference, encoding: "UTF-8")).to(eq("# Detail\n"))

    entry = JSON.parse(File.read(result.fetch("manifest"), encoding: "UTF-8")).fetch("skills").first

    paths = entry.fetch("references").map do |ref|
      ref.fetch("path")
    end
    expect(paths).to(eq([".ruby-agent-eval/skill-pack/skills/demo/references/detail.md"]))
    reference_path = File.join(root, "skills", "demo", "references", "detail.md")
    reference_digest = Digest::SHA256.file(reference_path).hexdigest
    expect(entry.fetch("references").first.fetch("sha256")).to(eq(reference_digest))
    expect(File.read(result.fetch("context"), encoding: "UTF-8"))
      .to(include("References for demo load on demand"))
  end

  it "materialized patterns preserve relative paths" do
    root = build_pack
    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)

    result = pack.materialize(
      evaluation: {
        "prompt" => "Demo",
        "skills" => ["demo"],
        "patterns" => [
          "pattern:patterns/one/shared",
          "pattern:patterns/two/shared",
        ],
      },
      workspace:,
    )

    one = File.join(result.fetch("patterns_dir"), "one", "shared.md")
    two = File.join(result.fetch("patterns_dir"), "two", "shared.md")

    expect(File.read(one, encoding: "UTF-8")).to(eq("# One\n"))
    expect(File.read(two, encoding: "UTF-8")).to(eq("# Two\n"))
  end

  it "baseline materialization creates empty skill and pattern directories" do
    root = build_pack
    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.write_baseline_context(
      evaluation: { "prompt" => "Demo" },
      workspace:,
    )

    expect(File.directory?(result.fetch("skills_dir"))).to(be(true))
    expect(File.directory?(result.fetch("patterns_dir"))).to(be(true))
    manifest = JSON.parse(File.read(result.fetch("manifest"), encoding: "UTF-8"))

    expect(manifest.fetch("skills_enabled")).to(be_falsey)
    expect(manifest.fetch("skill_manifest_sha256"))
      .to(eq(Digest::SHA256.file(File.join(root, "skill-manifest.yml")).hexdigest))
  end

  it "materialize rejects known incompatible skill" do
    root = build_pack
    manifest = File.join(root, "skill-manifest.yml")
    set_skill_compatibility(manifest, ">= 4.0")

    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    runtime_profile = {
      "ruby" => { "resolved" => "3.3.12", "status" => "resolved" },
    }

    error = capture_error do
      pack.materialize(
        evaluation: { "prompt" => "Demo", "skills" => ["demo"], "patterns" => [] },
        workspace:,
        runtime_profile:,
      )
    end

    expect(error).to(be_a(RubyAgentSkills::SkillPack::IncompatibleError))
    expect(error.message).to(include("demo"))
    expect(error.message).to(include("ruby"))
  end

  it "materialize allows unknown runtime without strict mode" do
    root = build_pack
    manifest = File.join(root, "skill-manifest.yml")
    set_skill_compatibility(manifest, ">= 4.0")

    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.materialize(
      evaluation: { "prompt" => "Demo", "skills" => ["demo"], "patterns" => [] },
      workspace:,
      runtime_profile: { "ruby" => { "resolved" => nil, "status" => "unknown" } },
    )

    manifest = JSON.parse(File.read(result.fetch("manifest"), encoding: "UTF-8"))
    actual = manifest.dig("compatibility", "requirements", "demo", "requirements", "ruby", "status")

    expect(actual).to(eq("unknown"))
  end

  it "strict materialize rejects unknown runtime" do
    root = build_pack
    manifest = File.join(root, "skill-manifest.yml")
    set_skill_compatibility(manifest, ">= 4.0")

    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)

    expect {
      pack.materialize(
        evaluation: { "prompt" => "Demo", "skills" => ["demo"], "patterns" => [] },
        workspace:,
        runtime_profile: { "ruby" => { "resolved" => nil, "status" => "unknown" } },
        strict_compatibility: true,
      )
    }.to(raise_error(RubyAgentSkills::SkillPack::IncompatibleError))
  end

  it "compatibility report is available without materializing" do
    root = build_pack
    manifest = File.join(root, "skill-manifest.yml")
    set_skill_compatibility(manifest, ">= 3.2")

    pack = RubyAgentSkills::SkillPack.new(root:)
    report = pack.compatibility_report(
      evaluation: { "skills" => ["demo"], "patterns" => [] },
      runtime_profile: { "ruby" => { "resolved" => "3.3.12", "status" => "resolved" } },
    )

    expect(report.fetch("status")).to(eq("supported"))
    expect(report.dig("requirements", "demo", "requirements", "ruby", "status")).to(eq("supported"))
  end

  it "compatible version bound pattern materializes" do
    root = build_pack
    pattern = File.join(root, "patterns/one/shared.md")
    File.write(
      pattern,
      File.read(pattern, encoding: "UTF-8").sub("# One", <<~MARKDOWN.chomp),
        ---
        name: shared
        description: Version-bound pattern
        family: rails
        compatibility:
          rails: ">= 8.1"
        ---
        # One
      MARKDOWN
    )

    workspace = Dir.mktmpdir("workspace")
    pack = RubyAgentSkills::SkillPack.new(root:)
    result = pack.materialize(
      evaluation: { "prompt" => "Demo", "skills" => [], "patterns" => ["patterns/one/shared"] },
      workspace:,
      runtime_profile: { "rails" => { "resolved" => "8.1.4", "status" => "resolved" } },
    )

    manifest = JSON.parse(File.read(result.fetch("manifest"), encoding: "UTF-8"))

    expect(manifest.dig("compatibility", "status")).to(eq("supported"))
  end

  it "ambiguous basename pattern is rejected" do
    root = build_pack
    pack = RubyAgentSkills::SkillPack.new(root:)

    error = capture_error { pack.__send__(:resolve_pattern, "shared") }

    expect(error).to(be_a(RubyAgentSkills::SkillPack::Error))
    expect(error.message).to(include("ambiguous pattern"))
  end
end
