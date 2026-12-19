#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsStructuralAnalysisSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-structural-analysis/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)

    assert_match(/^name:\s*rails-structural-analysis$/, File.read(SKILL_PATH))
  end

  def test_names_three_tools_with_failure_modes
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[Flay Reek Flog].each { |tool| assert_match(/#{tool}/, content) }
    assert_match(/duplication/i, content)
    assert_match(/smell/i, content)
  end

  def test_describes_rubycritic_branch_delta
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/RubyCritic/i, content)
    assert_match(/mode.ci/i, content)
  end

  def test_provides_reek_rails_config
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/reek/i, content)
    assert_match(/IrresponsibleModule/i, content)
  end

  def test_skill_registered_in_manifest
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    assert_match(/rails-structural-analysis/, content)
  end

  def test_contract_evaluation_exists
    path = File.expand_path("../evals/stack-minimality/rails-structural-analysis-contract.yml",
                            __dir__)

    assert(File.file?(path))
  end

  def test_routing_row_exists
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    assert_match(/rails-structural-analysis/, content)
  end
end
