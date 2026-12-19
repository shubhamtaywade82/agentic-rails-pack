# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/skill_review_queue"

# Deterministic review-unit selection (RA-001/RA-002). The tests pin the
# priority order, ledger validation, and the rule that only recorded reviews
# change what is selected. No model is involved at any point.
module SkillReviewTestHelpers
  ROOT = File.expand_path("..", __dir__)
  BIN = File.join(ROOT, "bin", "skill-review-next")
  REVIEWED_AT = Time.utc(2026, 5, 1)

  def ledger_for(units)
    { "schemaVersion" => 1, "reviewProtocol" => "skill-review-v1", "units" => units }
  end

  def unit(digest, at, findings: 0)
    {
      "reviewedDigest" => digest,
      "lastReviewedAt" => at,
      "status" => "reviewed",
      "findings" => findings,
    }
  end

  def synthetic_queue
    RubyAgentSkills::SkillReviewQueue.new(
      skill_ids: %w[alpha beta gamma],
      digests: { "alpha" => "a1", "beta" => "b1", "gamma" => "g1" },
    )
  end
end

class SkillReviewQueueTest < Minitest::Test
  include SkillReviewTestHelpers

  def queue
    synthetic_queue
  end

  def test_empty_ledger_selects_the_first_skill_by_id_as_never_reviewed
    selection = queue.select

    assert_equal("alpha", selection.skill_id)
    assert_equal("never-reviewed", selection.reason)
    assert_equal("a1", selection.content_digest)
  end

  def test_never_reviewed_outranks_every_reviewed_skill
    ledger = ledger_for(
      "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
      "beta" => unit("b1", "2026-01-02T00:00:00Z"),
    )

    selection = queue.select(ledger)

    assert_equal("gamma", selection.skill_id)
    assert_equal("never-reviewed", selection.reason)
  end

  def test_content_change_outranks_unchanged_skills_and_older_reviews
    ledger = ledger_for(
      "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
      "beta" => unit("stale-digest", "2026-03-01T00:00:00Z"),
      "gamma" => unit("g1", "2026-02-01T00:00:00Z"),
    )

    selection = queue.select(ledger)

    assert_equal("beta", selection.skill_id)
    assert_equal("content-changed", selection.reason)
  end

  def test_among_changed_skills_the_oldest_review_is_chosen
    ledger = ledger_for(
      "alpha" => unit("old", "2026-04-01T00:00:00Z"),
      "beta" => unit("old", "2026-02-01T00:00:00Z"),
      "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
    )

    assert_equal("beta", queue.select(ledger).skill_id)
  end

  def test_when_nothing_changed_the_oldest_review_is_chosen_with_id_tie_break
    ledger = ledger_for(
      "alpha" => unit("a1", "2026-03-01T00:00:00Z"),
      "beta" => unit("b1", "2026-01-01T00:00:00Z"),
      "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
    )

    selection = queue.select(ledger)

    assert_equal("beta", selection.skill_id)
    assert_equal("oldest-review", selection.reason)
  end

  def test_ledger_entries_for_unregistered_skills_are_ignored
    ledger = ledger_for(
      "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
      "beta" => unit("b1", "2026-01-01T00:00:00Z"),
      "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
      "retired-skill" => unit("x", "2020-01-01T00:00:00Z"),
    )

    assert_equal("alpha", queue.select(ledger).skill_id)
  end

  def test_record_review_stores_the_reviewed_digest_and_findings
    recorded = queue.record_review(ledger_for({}), "alpha", reviewed_at: REVIEWED_AT, findings: 2)

    assert_equal("a1", recorded.dig("units", "alpha", "reviewedDigest"))
    assert_equal(2, recorded.dig("units", "alpha", "findings"))
    assert_equal("2026-05-01T00:00:00Z", recorded.dig("units", "alpha", "lastReviewedAt"))
  end

  def test_record_review_does_not_mutate_the_input_ledger
    ledger = ledger_for({})

    queue.record_review(ledger, "alpha", reviewed_at: REVIEWED_AT, findings: 2)

    assert_empty(ledger["units"], "input ledger must not change")
  end

  def test_record_review_does_not_mutate_the_caller_time_object
    reviewed_at = Time.new(2026, 5, 1, 12, 0, 0, "+05:30")

    queue.record_review(ledger_for({}), "alpha", reviewed_at:, findings: 0)

    assert_equal(330, reviewed_at.utc_offset / 60)
  end

  def test_recorded_review_moves_selection_to_the_next_skill
    recorded = queue.record_review(ledger_for({}), "alpha", reviewed_at: REVIEWED_AT, findings: 0)

    assert_equal("beta", queue.select(recorded).skill_id)
  end

  def test_select_refuses_a_malformed_ledger
    error = assert_raises(RubyAgentSkills::SkillReviewQueue::Error) do
      queue.select(ledger_for({}).merge("schemaVersion" => 2))
    end

    assert_includes(error.message, "schemaVersion")
  end

  def test_explicit_selection_requires_a_registered_skill
    assert_equal("requested", queue.explicit("beta").reason)

    error = assert_raises(RubyAgentSkills::SkillReviewQueue::Error) { queue.explicit("rails-missing") }
    assert_includes(error.message, "not a registered skill")
  end

  def test_recording_an_unregistered_skill_is_refused
    assert_raises(RubyAgentSkills::SkillReviewQueue::Error) do
      queue.record_review(ledger_for({}), "rails-missing", reviewed_at: Time.now, findings: 0)
    end
  end
end

# The repository registry and CLI run against this checkout, so they pin the
# manifest's real shape: 99 registered skills, retired names excluded.
class SkillReviewRepositoryTest < Minitest::Test
  include SkillReviewTestHelpers

  RETIRED = %w[
    rails-activerecord rails-controllers rails-views rails-testing
    rails-best-practices rails-deployment
    rails-security-engineering rails-cross-boundary-authorization-security
    rails-staff-principal-architecture stack-minimality-audit
    stack-minimality-debt stack-minimality-evidence stack-minimality-help
  ].freeze

  def test_repository_registry_excludes_retired_skills_and_matches_the_manifest
    repository = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT)

    assert_equal(99, repository.skill_ids.length)
    assert_empty(repository.skill_ids & RETIRED)
    assert_equal(repository.skill_ids.sort, repository.skill_ids)
  end

  def test_repository_digests_are_stable_across_calls
    first = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT).select
    second = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT).select

    assert_equal(first.to_h, second.to_h)
    assert_match(/\A\h{64}\z/, first.content_digest)
  end

  def test_cli_selects_one_skill_and_prints_json
    stdout, stderr, status = Open3.capture3(RbConfig.ruby, BIN, chdir: ROOT)

    assert_predicate(status, :success?, stderr)
    selection = JSON.parse(stdout)
    expected = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT).select.to_h

    assert_equal(expected, selection)
    assert_equal("never-reviewed", selection["reason"])
  end

  def test_cli_refuses_an_unregistered_skill_id
    _stdout, stderr, status = Open3.capture3(
      RbConfig.ruby, BIN, "--skill-id", "rails-missing", chdir: ROOT
    )

    refute_predicate(status, :success?)
    assert_includes(stderr, "not a registered skill")
  end

  def test_cli_refuses_a_malformed_ledger_without_selecting
    Dir.mktmpdir("skill-review-ledger") do |dir|
      path = File.join(dir, "ledger.json")
      malformed = { "schemaVersion" => 1, "reviewProtocol" => "wrong", "units" => {} }
      File.write(path, JSON.generate(malformed))

      _stdout, stderr, status = Open3.capture3(RbConfig.ruby, BIN, "--ledger", path, chdir: ROOT)

      refute_predicate(status, :success?)
      assert_includes(stderr, "reviewProtocol must be skill-review-v1")
    end
  end
end

class SkillReviewLedgerTest < Minitest::Test
  include SkillReviewTestHelpers

  LEDGER = RubyAgentSkills::SkillReviewLedger

  def assert_rejected(ledger, message)
    error = assert_raises(LEDGER::Error) { LEDGER.validate!(ledger) }
    assert_includes(error.message, message)
  end

  def test_empty_ledger_is_valid
    assert_equal(LEDGER.empty, LEDGER.validate!(LEDGER.empty))
  end

  def test_rejects_a_ledger_that_is_not_a_mapping
    assert_rejected([], "ledger must be a mapping")
  end

  def test_rejects_a_wrong_schema_version
    assert_rejected(ledger_for({}).merge("schemaVersion" => 2), "schemaVersion")
  end

  def test_rejects_a_wrong_protocol
    assert_rejected(
      ledger_for({}).merge("reviewProtocol" => "wrong"), "reviewProtocol must be skill-review-v1"
    )
  end

  def test_rejects_units_that_are_not_a_mapping
    assert_rejected(ledger_for([]), "units must be a mapping")
  end

  def test_rejects_a_unit_that_is_not_a_mapping
    assert_rejected(ledger_for("alpha" => "a1"), "ledger unit alpha must be a mapping")
  end

  def test_rejects_a_unit_missing_its_reviewed_digest
    bad = unit("a1", "2026-01-01T00:00:00Z")
    bad.delete("reviewedDigest")

    assert_rejected(ledger_for("alpha" => bad), "missing reviewedDigest")
  end

  def test_rejects_a_unit_that_is_not_marked_reviewed
    bad = unit("a1", "2026-01-01T00:00:00Z").merge("status" => "attempted")

    assert_rejected(ledger_for("alpha" => bad), "status must be reviewed")
  end

  def test_rejects_a_non_string_digest
    bad = unit("a1", "2026-01-01T00:00:00Z").merge("reviewedDigest" => 7)

    assert_rejected(ledger_for("alpha" => bad), "reviewedDigest must be a string")
  end

  def test_rejects_an_unparseable_review_timestamp
    assert_rejected(ledger_for("alpha" => unit("a1", "yesterday")), "ISO 8601")
  end

  def test_rejects_negative_findings
    bad = unit("a1", "2026-01-01T00:00:00Z", findings: -1)

    assert_rejected(ledger_for("alpha" => bad), "findings must be a non-negative integer")
  end

  def test_rejects_non_integer_findings
    bad = unit("a1", "2026-01-01T00:00:00Z").merge("findings" => "2")

    assert_rejected(ledger_for("alpha" => bad), "findings must be a non-negative integer")
  end
end
