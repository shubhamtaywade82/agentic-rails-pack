#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsGradualTypingSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-gradual-typing/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)

    assert_match(/^name:\s*rails-gradual-typing$/, File.read(SKILL_PATH))
  end

  def test_names_sorbet_and_rbs
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/Sorbet/, content)
    assert_match(/RBS/i, content)
    assert_match(/Steep/i, content)
  end

  def test_states_selective_seam_principle
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/selective.*seam|seam.*typing/i, content)
  end

  def test_skill_registered_in_manifest
    assert_match(/rails-gradual-typing/,
                 File.read(File.expand_path("../skill-manifest.yml", __dir__)))
  end

  def test_contract_evaluation_exists
    assert(File.file?(File.expand_path(
                        "../evals/stack-minimality/rails-gradual-typing-contract.yml", __dir__
                      )))
  end

  def test_routing_row_exists
    assert_match(/rails-gradual-typing/,
                 File.read(File.expand_path("../router/ROUTING.md", __dir__)))
  end
end
