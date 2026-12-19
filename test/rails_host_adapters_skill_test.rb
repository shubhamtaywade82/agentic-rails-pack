#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsHostAdaptersSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-host-adapters/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)

    assert_match(/^name:\s*rails-host-adapters$/, File.read(SKILL_PATH))
  end

  def test_names_four_hosts
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    %w[Claude Code Cursor OpenCode Codex].each do |host|
      assert_match(/#{host}/, content)
    end
  end

  def test_states_thin_adapter_principle
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/thin.adapter|delegate.*gate|never.*duplicate.*lint/i, content)
  end

  def test_describes_exit_code_blocking
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/exit.*code.*2|exit.*2.*block/i, content)
  end

  def test_skill_registered_in_manifest
    content = File.read(File.expand_path("../skill-manifest.yml", __dir__))

    assert_match(/rails-host-adapters/, content)
  end

  def test_contract_evaluation_exists
    path = File.expand_path("../evals/stack-minimality/rails-host-adapters-contract.yml", __dir__)

    assert(File.file?(path))
  end

  def test_routing_row_exists
    content = File.read(File.expand_path("../router/ROUTING.md", __dir__))

    assert_match(/rails-host-adapters/, content)
  end
end
