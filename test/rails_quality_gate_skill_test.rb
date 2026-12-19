#!/usr/bin/env ruby
# frozen_string_literal: true

# Test for SKILL-001: rails-quality-gate skill invariants.
# Run: ruby -Itest test/rails_quality_gate_skill_test.rb

require "minitest/autorun"

class RailsQualityGateSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-quality-gate/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH), "expected #{SKILL_PATH} to exist")
  end

  def test_skill_has_correct_name_in_frontmatter
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/^name:\s*rails-quality-gate$/, content)
  end

  def test_description_covers_trigger_keywords
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[quality.gate lint.gate verification entrypoint baseline ratchet].each do |kw|
      assert_match(/#{kw}/i, content)
    end
  end

  def test_names_at_least_five_cop_families
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)
    cop_families = %w[Lint/SuppressedException Rails/SkipsModelValidations Rails/FindEach
                      Metrics/AbcSize Metrics/MethodLength]
    named = cop_families.count { |cop| content.include?(cop) }

    assert_operator(named, :>=, 5)
  end

  def test_standardizes_exit_codes
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/exit\s+(code\s*)?0.*pass/i, content)
    assert_match(/exit\s+(code\s*)?2.*violation/i, content)
    assert_match(/exit\s+(code\s*)?1.*environment/i, content)
  end

  def test_states_baseline_shrink_only_rule
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)
    pattern = /shrink.only|only.*shrink|never.*grow|must.*not.*grow/i

    assert_match(pattern, content)
  end

  def test_references_owning_skills_without_duplicating
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/rubocop/, content)
    assert_match(/rails-security/, content)
  end

  def test_skill_registered_in_manifest
    manifest = File.expand_path("../skill-manifest.yml", __dir__)

    assert(File.file?(manifest))
    content = File.read(manifest)

    assert_match(/rails-quality-gate/, content)
  end

  def test_contract_evaluation_exists
    eval_path = File.expand_path("../evals/stack-minimality/rails-quality-gate-contract.yml",
                                 __dir__)

    assert(File.file?(eval_path))
  end

  def test_routing_row_exists
    routing = File.expand_path("../router/ROUTING.md", __dir__)

    assert(File.file?(routing))
    content = File.read(routing)

    assert_match(/rails-quality-gate/, content)
  end
end
