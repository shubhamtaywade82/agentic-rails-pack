# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "tmpdir"

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "ruby_agent_skills/skill_review"

class SkillReviewTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_active_inventory_includes_rails_and_ruby_skills
    names = RubyAgentSkills::SkillReview.active_inventory(root: ROOT).map { |e| e.fetch("id") }

    assert_includes names, "rails-active-record"
    assert_includes names, "ruby-clean-code"
    assert_operator names.length, :>=, 90
  end

  def test_active_inventory_excludes_deprecated_frontend_skills
    names = RubyAgentSkills::SkillReview.active_inventory(root: ROOT).map { |e| e.fetch("id") }

    refute_includes names, "typescript-core-engineering"
    refute_includes names, "react-component-engineering"
  end

  def test_builds_bounded_review_unit_compatible_with_ci_agent
    unit = RubyAgentSkills::SkillReview.build_review_unit(
      root: ROOT, skill_id: "rails-active-record", source_sha: "0" * 40
    )

    assert_equal "rails-active-record", unit.fetch("id")
    assert_equal ["skills/rails-active-record/SKILL.md"], unit.fetch("primaryPaths")
    assert_match(/\A[0-9a-f]{64}\z/, unit.fetch("unitHash"))
  end

  def test_review_unit_paths_exist_on_disk
    unit = RubyAgentSkills::SkillReview.build_review_unit(
      root: ROOT, skill_id: "rails-active-record", source_sha: "0" * 40
    )
    paths = unit.fetch("primaryPaths") + unit.fetch("contextPaths")

    assert(paths.all? { |rel| File.file?(File.join(ROOT, rel)) })
  end

  def test_selector_prioritizes_unseen_then_stale_hash
    Dir.mktmpdir do |dir|
      ledger = File.join(dir, "ledger.json")
      seed_ledger(ledger)
      picked = RubyAgentSkills::SkillReview.select_next_from_catalog(
        catalog: sample_catalog, ledger_path: ledger
      )

      assert_equal "gamma", picked.fetch("id")
    end
  end

  def test_selector_picks_changed_unit_hash_once_all_reviewed
    Dir.mktmpdir do |dir|
      ledger = File.join(dir, "ledger.json")
      seed_ledger_with_gamma(ledger)
      picked = RubyAgentSkills::SkillReview.select_next_from_catalog(
        catalog: sample_catalog, ledger_path: ledger
      )

      assert_equal "beta", picked.fetch("id")
    end
  end

  private

  def sample_catalog
    [
      { "id" => "alpha", "unitHash" => "h1" },
      { "id" => "beta", "unitHash" => "h2" },
      { "id" => "gamma", "unitHash" => "h3" }
    ]
  end

  def seed_ledger(ledger)
    record(ledger, "alpha", "h1", "2026-12-01T00:00:00Z")
    record(ledger, "beta", "old-h2", "2026-12-02T00:00:00Z")
  end

  def seed_ledger_with_gamma(ledger)
    seed_ledger(ledger)
    record(ledger, "gamma", "h3", "2026-12-03T00:00:00Z")
  end

  def record(ledger, skill_id, unit_hash, reviewed_at)
    RubyAgentSkills::SkillReview.record_completion(
      ledger_path: ledger, skill_id: skill_id, source_sha: "sha1",
      unit_hash: unit_hash, meta: { reviewed_at: reviewed_at }
    )
  end
end
