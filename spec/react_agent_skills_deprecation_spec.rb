# frozen_string_literal: true

require "yaml"

RSpec.describe "ReactAgentSkillsDeprecation" do
  ROOT_e26c4e = File.expand_path("..", __dir__)

  MAPPINGS = {
    "typescript-core-engineering" => "react-agent-skills / typescript-core-engineering",
    "typescript-type-design" => "react-agent-skills / typescript-type-design",
    "typescript-runtime-contracts" => "react-agent-skills / typescript-runtime-contracts",
    "react-component-engineering" => "react-agent-skills / react-component-engineering",
    "react-state-effects" => "react-agent-skills / react-hooks-effects + react-state-management",
    "react-data-fetching" => "react-agent-skills / react-data-fetching",
    "react-testing-engineering" => "react-agent-skills / react-testing-engineering + frontend-e2e",
    "react-accessibility-performance" =>
      "react-agent-skills / react-accessibility + react-performance",
    "react-architecture" => "react-agent-skills / react-architecture"
  }.freeze

  it "manifest relocates every frontend skill" do
    manifest = YAML.safe_load_file(File.join(ROOT_e26c4e, "skill-manifest.yml"))

    expect(manifest.fetch("relocated_skills")).to eq(MAPPINGS)
    expect(manifest.fetch("deprecations")).to be_empty
    expect(manifest.fetch("skills").keys & MAPPINGS.keys).to be_empty
  end

  it "relocated skill directories are removed" do
    MAPPINGS.each_key do |skill|
      expect(File.exist?(File.join(ROOT_e26c4e, "skills", skill))).to be false
    end
  end

  it "routing cases never expect a relocated skill" do
    cases = YAML.safe_load_file(File.join(ROOT_e26c4e, "router",
                                          "ROUTING_CASES.yml")).fetch("cases")

    cases.each do |routing_case|
      expected = Array(routing_case["primary_skills"]) + Array(routing_case["secondary_skills"])

      expect(expected & MAPPINGS.keys).to be_empty
    end
  end

  it "retained content never depends on a relocated skill" do
    names = MAPPINGS.keys.join("|")
    retained = Dir[File.join(ROOT_e26c4e, "{skills,patterns,evals}", "**", "*.{md,yml}")]
    pattern = /(?<![a-z-])(?:#{names})(?![a-z-])/

    retained.each do |path|
      text = File.read(path, encoding: "UTF-8").gsub(%r{react-agent-skills / [a-z0-9+ -]+}, "")

      expect(text).not_to match(pattern)
    end
  end

  it "migration document exists and matches the mapping" do
    document = File.read(File.join(ROOT_e26c4e, "docs", "REACT_AGENT_SKILLS_MIGRATION.md"))

    MAPPINGS.each do |skill, replacement|
      expect(document).to include("| #{skill} | #{replacement} |")
    end
    expect(document).to include("relocated out of `agentic-rails-pack`")
  end
end
