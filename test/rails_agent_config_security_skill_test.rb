#!/usr/bin/env ruby
# frozen_string_literal: true

# Test for SKILL-002: rails-agent-config-security skill invariants.

require "minitest/autorun"

class RailsAgentConfigSecuritySkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-agent-config-security/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name_in_frontmatter
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/^name:\s*rails-agent-config-security$/, content)
  end

  def test_description_covers_trigger_keywords
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[agent.config security rules.poisoning hidden unicode CODEOWNERS
       agent settings supply chain instruction].each do |kw|
      assert_match(/#{kw.tr('.', '.')}/i, content)
    end
  end

  def test_names_dangerous_unicode_codepoints
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/200B.*200F|zero.width/i, content)
    assert_match(/202A.*202E|bidirectional|bidi/i, content)
    assert_match(/E0000.*E007F|tag character/i, content)
  end

  def test_lists_codeowners_paths
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[AGENTS.md .claude .cursor .codex .opencode .agents].each do |path|
      assert_match(/#{Regexp.escape(path)}/, content)
    end
  end

  def test_states_instruction_vs_settings_distinction
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/instruction.*file.*persuade|persuade.*model/i, content)
    assert_match(/settings.*file.*execute|execute.*without.*model/i, content)
  end

  def test_references_owning_skills
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/rails-security/, content)
  end

  def test_scanner_template_exists
    ref = File.expand_path(
      "../skills/rails-agent-config-security/references/unicode-scanner-template.md", __dir__
    )

    assert(File.file?(ref))
  end

  def test_skill_registered_in_manifest
    manifest = File.expand_path("../skill-manifest.yml", __dir__)

    assert(File.file?(manifest))
    content = File.read(manifest)

    assert_match(/rails-agent-config-security/, content)
  end

  def test_contract_evaluation_exists
    eval_path = File.expand_path(
      "../evals/stack-minimality/rails-agent-config-security-contract.yml", __dir__
    )

    assert(File.file?(eval_path))
  end

  def test_routing_row_exists
    routing = File.expand_path("../router/ROUTING.md", __dir__)

    assert(File.file?(routing))
    content = File.read(routing)

    assert_match(/rails-agent-config-security/, content)
  end
end
