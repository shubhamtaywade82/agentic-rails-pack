# frozen_string_literal: true

require "minitest/autorun"
require "yaml"

class ReactAgentSkillsDeprecationTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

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
    "react-architecture" => "react-agent-skills / react-architecture",
  }.freeze

  def test_manifest_relocates_every_frontend_skill
    manifest = YAML.safe_load_file(File.join(ROOT, "skill-manifest.yml"))

    assert_equal(MAPPINGS, manifest.fetch("relocated_skills"))
    assert_empty(manifest.fetch("deprecations"))
    assert_empty(manifest.fetch("skills").keys & MAPPINGS.keys)
  end

  def test_relocated_skill_directories_are_removed
    MAPPINGS.each_key do |skill|
      refute_path_exists(File.join(ROOT, "skills", skill))
    end
  end

  def test_routing_cases_never_expect_a_relocated_skill
    cases = YAML.safe_load_file(File.join(ROOT, "router", "ROUTING_CASES.yml")).fetch("cases")

    cases.each do |routing_case|
      expected = Array(routing_case["primary_skills"]) + Array(routing_case["secondary_skills"])

      assert_empty(expected & MAPPINGS.keys,
                   "#{routing_case.fetch('id')} expects a relocated skill")
    end
  end

  def test_retained_content_never_depends_on_a_relocated_skill
    names = MAPPINGS.keys.join("|")
    retained = Dir[File.join(ROOT, "{skills,patterns,evals}", "**", "*.{md,yml}")]
    pattern = /(?<![a-z-])(?:#{names})(?![a-z-])/

    retained.each do |path|
      text = File.read(path, encoding: "UTF-8").gsub(%r{react-agent-skills / [a-z0-9+ -]+}, "")

      refute_match(pattern, text, "#{path.delete_prefix("#{ROOT}/")} depends on a relocated skill")
    end
  end

  def test_migration_document_exists_and_matches_the_mapping
    document = File.read(File.join(ROOT, "docs", "REACT_AGENT_SKILLS_MIGRATION.md"))

    MAPPINGS.each do |skill, replacement|
      assert_includes(document, "| #{skill} | #{replacement} |")
    end
    assert_includes(document, "relocated out of `agentic-rails-pack`")
  end
end
