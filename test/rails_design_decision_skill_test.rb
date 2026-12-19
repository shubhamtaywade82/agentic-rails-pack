#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsDesignDecisionSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-design-decision/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)

    assert_match(/^name:\s*rails-design-decision$/, File.read(SKILL_PATH))
  end

  def test_defines_scope_tiers
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[S0 S1 S2 S3].each { |tier| assert_match(/#{tier}/, content) }
    assert_match(/30 LOC/i, content)
  end

  def test_provides_idd_report_template
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/Implementation Design Decision/i, content)
    assert_match(/rejected alternative/i, content)
    assert_match(/reuse/i, content)
  end

  def test_states_tie_breaking_rules
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/tie.break/i, content)
    assert_match(/ADR/i, content)
    assert_match(/Vanilla Rails/i, content)
  end

  def test_skill_registered_in_manifest
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    assert_match(/rails-design-decision/, content)
  end

  def test_contract_evaluation_exists
    path = File.expand_path("../evals/stack-minimality/rails-design-decision-contract.yml", __dir__)

    assert(File.file?(path))
  end

  def test_routing_row_exists
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    assert_match(/rails-design-decision/, content)
  end
end
