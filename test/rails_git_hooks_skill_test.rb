#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"

class RailsGitHooksSkillTest < Minitest::Test
  SKILL_PATH = File.expand_path("../skills/rails-git-hooks/SKILL.md", __dir__)

  def test_skill_file_exists
    assert(File.file?(SKILL_PATH))
  end

  def test_skill_has_correct_name
    skip("skill file missing") unless File.file?(SKILL_PATH)

    assert_match(/^name:\s*rails-git-hooks$/, File.read(SKILL_PATH))
  end

  def test_names_lefthook_strong_migrations_bullet
    skip("skill file missing") unless File.file?(SKILL_PATH)
    content = File.read(SKILL_PATH)

    assert_match(/lefthook/i, content)
    assert_match(/strong_migrations/i, content)
    assert_match(/Bullet/i, content)
  end

  def test_skill_registered_in_manifest
    assert_match(/rails-git-hooks/, File.read(File.expand_path("../skill-manifest.yml", __dir__)))
  end

  def test_contract_evaluation_exists
    assert(File.file?(File.expand_path("../evals/stack-minimality/rails-git-hooks-contract.yml",
                                       __dir__)))
  end

  def test_routing_row_exists
    assert_match(/rails-git-hooks/, File.read(File.expand_path("../router/ROUTING.md", __dir__)))
  end
end
