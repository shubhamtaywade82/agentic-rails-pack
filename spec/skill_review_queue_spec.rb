# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/skill_review_queue"

# Deterministic review-unit selection (RA-001/RA-002). The tests pin the
# priority order, ledger validation, and the rule that only recorded reviews
# change what is selected. No model is involved at any point.
module SkillReviewTestHelpers
  BIN = File.join(ROOT_DIR, "bin", "skill-review-next")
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

RSpec.describe("SkillReviewQueue") do
  include SkillReviewTestHelpers

  describe "SkillReviewQueueTest" do
    def queue
      synthetic_queue
    end

    it "empty ledger selects the first skill by id as never reviewed" do
      selection = queue.select

      expect(selection.skill_id).to(eq("alpha"))
      expect(selection.reason).to(eq("never-reviewed"))
      expect(selection.content_digest).to(eq("a1"))
    end

    it "never reviewed outranks every reviewed skill" do
      ledger = ledger_for(
        "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
        "beta" => unit("b1", "2026-01-02T00:00:00Z"),
      )

      selection = queue.select(ledger)

      expect(selection.skill_id).to(eq("gamma"))
      expect(selection.reason).to(eq("never-reviewed"))
    end

    it "content change outranks unchanged skills and older reviews" do
      ledger = ledger_for(
        "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
        "beta" => unit("stale-digest", "2026-03-01T00:00:00Z"),
        "gamma" => unit("g1", "2026-02-01T00:00:00Z"),
      )

      selection = queue.select(ledger)

      expect(selection.skill_id).to(eq("beta"))
      expect(selection.reason).to(eq("content-changed"))
    end

    it "among changed skills the oldest review is chosen" do
      ledger = ledger_for(
        "alpha" => unit("old", "2026-04-01T00:00:00Z"),
        "beta" => unit("old", "2026-02-01T00:00:00Z"),
        "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
      )

      expect(queue.select(ledger).skill_id).to(eq("beta"))
    end

    it "when nothing changed the oldest review is chosen with id tie break" do
      ledger = ledger_for(
        "alpha" => unit("a1", "2026-03-01T00:00:00Z"),
        "beta" => unit("b1", "2026-01-01T00:00:00Z"),
        "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
      )

      selection = queue.select(ledger)

      expect(selection.skill_id).to(eq("beta"))
      expect(selection.reason).to(eq("oldest-review"))
    end

    it "ledger entries for unregistered skills are ignored" do
      ledger = ledger_for(
        "alpha" => unit("a1", "2026-01-01T00:00:00Z"),
        "beta" => unit("b1", "2026-01-01T00:00:00Z"),
        "gamma" => unit("g1", "2026-01-01T00:00:00Z"),
        "retired-skill" => unit("x", "2020-01-01T00:00:00Z"),
      )

      expect(queue.select(ledger).skill_id).to(eq("alpha"))
    end

    it "record review stores the reviewed digest and findings" do
      recorded = queue.record_review(ledger_for({}), "alpha",
                                     reviewed_at: SkillReviewTestHelpers::REVIEWED_AT, findings: 2)

      expect(recorded.dig("units", "alpha", "reviewedDigest")).to(eq("a1"))
      expect(recorded.dig("units", "alpha", "findings")).to(eq(2))
      expect(recorded.dig("units", "alpha", "lastReviewedAt")).to(eq("2026-05-01T00:00:00Z"))
    end

    it "record review does not mutate the input ledger" do
      ledger = ledger_for({})

      queue.record_review(ledger, "alpha",
                          reviewed_at: SkillReviewTestHelpers::REVIEWED_AT, findings: 2)

      expect(ledger["units"]).to(be_empty, "input ledger must not change")
    end

    it "record review does not mutate the caller time object" do
      reviewed_at = Time.new(2026, 5, 1, 12, 0, 0, "+05:30")

      queue.record_review(ledger_for({}), "alpha", reviewed_at:, findings: 0)

      expect(reviewed_at.utc_offset / 60).to(eq(330))
    end

    it "recorded review moves selection to the next skill" do
      recorded = queue.record_review(ledger_for({}), "alpha",
                                     reviewed_at: SkillReviewTestHelpers::REVIEWED_AT, findings: 0)

      expect(queue.select(recorded).skill_id).to(eq("beta"))
    end

    it "select refuses a malformed ledger" do
      error = nil
      expect {
        queue.select(ledger_for({}).merge("schemaVersion" => 2))
      }.to(raise_error(RubyAgentSkills::SkillReviewQueue::Error) { |raised| error = raised })

      expect(error.message).to(include("schemaVersion"))
    end

    it "explicit selection requires a registered skill" do
      expect(queue.explicit("beta").reason).to(eq("requested"))

      error = nil
      expect {
        queue.explicit("rails-missing")
      }.to(raise_error(RubyAgentSkills::SkillReviewQueue::Error) { |raised| error = raised })
      expect(error.message).to(include("not a registered skill"))
    end

    it "recording an unregistered skill is refused" do
      expect {
        queue.record_review(ledger_for({}), "rails-missing",
                            reviewed_at: Time.now, findings: 0)
      }.to(raise_error(RubyAgentSkills::SkillReviewQueue::Error))
    end
  end

  # The repository registry and CLI run against this checkout, so they pin the
  # manifest's real shape: 99 registered skills, retired names excluded.
  describe "SkillReviewRepositoryTest" do
    let(:retired) do
      %w[
        rails-activerecord rails-controllers rails-views rails-testing
        rails-best-practices rails-deployment
        rails-security-engineering rails-cross-boundary-authorization-security
        rails-staff-principal-architecture stack-minimality-audit
        stack-minimality-debt stack-minimality-evidence stack-minimality-help
      ]
    end

    it "repository registry excludes retired skills and matches the manifest" do
      repository = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT_DIR)

      expect(repository.skill_ids.length).to(eq(100))
      expect(repository.skill_ids & retired).to(be_empty)
      expect(repository.skill_ids.sort).to(eq(repository.skill_ids))
    end

    it "repository digests are stable across calls" do
      first = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT_DIR).select
      second = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT_DIR).select

      expect(first.to_h).to(eq(second.to_h))
      expect(first.content_digest).to(match(/\A\h{64}\z/))
    end

    it "CLI selects one skill and prints JSON" do
      stdout, stderr, status = Open3.capture3(RbConfig.ruby, SkillReviewTestHelpers::BIN,
                                              chdir: ROOT_DIR)

      expect(status).to(be_success, stderr)
      selection = JSON.parse(stdout)
      expected = RubyAgentSkills::SkillReviewQueue.from_repository(ROOT_DIR).select.to_h

      expect(selection).to(eq(expected))
      expect(selection["reason"]).to(eq("never-reviewed"))
    end

    it "CLI refuses an unregistered skill id" do
      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby, SkillReviewTestHelpers::BIN, "--skill-id", "rails-missing", chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("not a registered skill"))
    end

    it "CLI refuses a malformed ledger without selecting" do
      Dir.mktmpdir("skill-review-ledger") do |dir|
        path = File.join(dir, "ledger.json")
        malformed = { "schemaVersion" => 1, "reviewProtocol" => "wrong", "units" => {} }
        File.write(path, JSON.generate(malformed))

        _stdout, stderr, status = Open3.capture3(RbConfig.ruby, SkillReviewTestHelpers::BIN,
                                                 "--ledger", path, chdir: ROOT_DIR)

        expect(status).not_to(be_success)
        expect(stderr).to(include("reviewProtocol must be skill-review-v1"))
      end
    end
  end

  describe "SkillReviewLedgerTest" do
    let(:ledger_class) { RubyAgentSkills::SkillReviewLedger }

    def assert_rejected(ledger, message)
      error = nil
      expect {
        ledger_class.validate!(ledger)
      }.to(raise_error(ledger_class::Error) { |raised| error = raised })
      expect(error.message).to(include(message))
    end

    it "empty ledger is valid" do
      expect(ledger_class.validate!(ledger_class.empty)).to(eq(ledger_class.empty))
    end

    it "rejects a ledger that is not a mapping" do
      assert_rejected([], "ledger must be a mapping")
    end

    it "rejects a wrong schema version" do
      assert_rejected(ledger_for({}).merge("schemaVersion" => 2), "schemaVersion")
    end

    it "rejects a wrong protocol" do
      assert_rejected(
        ledger_for({}).merge("reviewProtocol" => "wrong"), "reviewProtocol must be skill-review-v1"
      )
    end

    it "rejects units that are not a mapping" do
      assert_rejected(ledger_for([]), "units must be a mapping")
    end

    it "rejects a unit that is not a mapping" do
      assert_rejected(ledger_for("alpha" => "a1"), "ledger unit alpha must be a mapping")
    end

    it "rejects a unit missing its reviewed digest" do
      bad = unit("a1", "2026-01-01T00:00:00Z")
      bad.delete("reviewedDigest")

      assert_rejected(ledger_for("alpha" => bad), "missing reviewedDigest")
    end

    it "rejects a unit that is not marked reviewed" do
      bad = unit("a1", "2026-01-01T00:00:00Z").merge("status" => "attempted")

      assert_rejected(ledger_for("alpha" => bad), "status must be reviewed")
    end

    it "rejects a non-string digest" do
      bad = unit("a1", "2026-01-01T00:00:00Z").merge("reviewedDigest" => 7)

      assert_rejected(ledger_for("alpha" => bad), "reviewedDigest must be a string")
    end

    it "rejects an unparseable review timestamp" do
      assert_rejected(ledger_for("alpha" => unit("a1", "yesterday")), "ISO 8601")
    end

    it "rejects negative findings" do
      bad = unit("a1", "2026-01-01T00:00:00Z", findings: -1)

      assert_rejected(ledger_for("alpha" => bad), "findings must be a non-negative integer")
    end

    it "rejects non-integer findings" do
      bad = unit("a1", "2026-01-01T00:00:00Z").merge("findings" => "2")

      assert_rejected(ledger_for("alpha" => bad), "findings must be a non-negative integer")
    end
  end
end
