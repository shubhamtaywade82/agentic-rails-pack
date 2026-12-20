# frozen_string_literal: true

require "yaml"

RSpec.describe("StackMinimalitySkillPackSystem") do
  let(:skills) { %w[stack-minimality stack-minimality-review] }
  let(:retired_minimality_skills) do
    {
      "stack-minimality-audit" => "stack-minimality-review",
      "stack-minimality-debt" => "stack-minimality",
      "stack-minimality-evidence" => "stack-minimality",
      "stack-minimality-help" => "stack-minimality",
    }
  end
  let(:pattern_family) { "stack-minimality" }

  def manifest
    YAML.safe_load(
      File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
  end

  it "stack minimality skills are registered and routed" do
    data = manifest
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    skills.each do |skill|
      expect(File.file?(File.join(ROOT_DIR, "skills", skill, "SKILL.md"))).to(be(true))
      expect(data.fetch("skills").key?(skill)).to(be(true))
      expect(routing).to(include(skill))
    end
  end

  it "retired stack minimality skills map to owners" do
    data = manifest
    retired = data.fetch("retired_skills")

    retired_minimality_skills.each do |old_id, owner|
      expect(retired.fetch(old_id)).to(eq(owner))
      expect(data.fetch("skills").key?(old_id)).to(be(false))
      expect(File.exist?(File.join(ROOT_DIR, "skills", old_id))).to(be(false))
    end
  end

  it "skill contracts have required sections" do
    skills.each do |skill|
      content = File.read(File.join(ROOT_DIR, "skills", skill, "SKILL.md"), encoding: "UTF-8")

      required_sections = [
        "Purpose",
        "Activate when",
        "Repository inspection",
        "Decision rules",
        "Implementation procedure",
        "Anti-patterns / failure modes",
        "Agent review checklist",
        "Verification",
        "Source foundation",
      ]

      required_sections.each do |section|
        expect(content).to(include("## #{section}"), "#{skill} missing #{section}")
      end
    end
  end

  it "stack minimality patterns are registered" do
    paths = manifest.fetch("patterns").fetch(pattern_family).fetch("paths")

    expect(paths.length).to(be >= 12)
    paths.each { |path| expect(File.file?(File.join(ROOT_DIR, path))).to(be(true)) }
  end

  it "stack minimality evaluations are registered" do
    entry = manifest.fetch("evaluations").fetch("stack-minimality")
    paths = Array(entry.fetch("paths"))

    expect(paths.length).to(eq(23))
    paths.each { |path| expect(File.file?(File.join(ROOT_DIR, path))).to(be(true)) }
  end

  it "all stack minimality evaluations have required contract shape" do
    Dir[File.join(ROOT_DIR, "evals", "stack-minimality", "*.yml")].each do |path|
      data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)

      # Versions increase when an evaluation's contract changes.
      expect(data.fetch("version")).to(be >= 1)
      expect(data.fetch("category")).to(eq("stack-minimality"))
      expect(data.fetch("skills").length).to(be >= 1)
      expect(data.fetch("cases").length).to(be >= 2)
      expect(data.fetch("checks")).to(eq(%w[functional tests contract scope_control]))
    end
  end

  it "project minimality contract is explicit" do
    content = File.read(
      File.join(ROOT_DIR, "skills", "stack-minimality", "SKILL.md"),
      encoding: "UTF-8",
    )

    %w[
      Rails
      Active Record
      PostgreSQL
      React
      TypeScript
      YAGNI
      security
      accessibility
      tests
    ].each do |term|
      expect(content).to(include(term))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/stack_minimality_system_test.rb"))
  end
end
