#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsExecutableArchitectureSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-executable-architecture/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/^name:\s*rails-executable-architecture$/, content)
  end

  def test_description_covers_trigger_keywords
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[ArchSpec Packwerk architecture specification layer boundar domain boundar].each do |kw|
      assert_match(/#{kw}/i, content)
    end
  end

  def test_names_four_archspec_rule_types
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[cannot_use must_be_empty cannot_reference_constants can_only_use].each do |rule|
      assert_match(/#{rule}/, content)
    end
  end

  def test_describes_archspec_todo_ratchet
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/archspec_todo/, content)
    assert_match(/check.todo/, content)
  end

  def test_describes_packwerk_boundaries
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/Packwerk/i, content)
    assert_match(/enforce_dependencies/i, content)
    assert_match(/constant.reference/i, content)
  end

  def test_states_vertical_vs_horizontal
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/vertical/i, content)
    assert_match(/horizontal/i, content)
  end

  def test_skill_registered_in_manifest
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    assert_match(/rails-executable-architecture/, content)
  end

  def test_contract_evaluation_exists
    path = File.expand_path("../evals/stack-minimality/rails-executable-architecture-contract.yml",
                            __dir__)

    assert(File.file?(path))
  end

  def test_routing_row_exists
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    assert_match(/rails-executable-architecture/, content)
  end
end
