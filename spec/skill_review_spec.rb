# frozen_string_literal: true

require "json"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/skill_review"

RSpec.describe("SkillReview") do
  it "active inventory includes rails and ruby skills" do
    names = RubyAgentSkills::SkillReview.active_inventory(root: ROOT_DIR).map { |e| e.fetch("id") }

    expect(names).to(include("rails-active-record"))
    expect(names).to(include("ruby-clean-code"))
    expect(names.length).to(be >= 90)
  end

  it "active inventory excludes deprecated frontend skills" do
    names = RubyAgentSkills::SkillReview.active_inventory(root: ROOT_DIR).map { |e| e.fetch("id") }

    expect(names).not_to(include("typescript-core-engineering"))
    expect(names).not_to(include("react-component-engineering"))
  end

  it "builds bounded review unit compatible with ci agent" do
    unit = RubyAgentSkills::SkillReview.build_review_unit(
      root: ROOT_DIR, skill_id: "rails-active-record", source_sha: "0" * 40,
    )

    expect(unit.fetch("id")).to(eq("rails-active-record"))
    expect(unit.fetch("primaryPaths")).to(eq(["skills/rails-active-record/SKILL.md"]))
    expect(unit.fetch("unitHash")).to(match(/\A[0-9a-f]{64}\z/))
  end

  it "review unit paths exist on disk" do
    unit = RubyAgentSkills::SkillReview.build_review_unit(
      root: ROOT_DIR, skill_id: "rails-active-record", source_sha: "0" * 40,
    )
    paths = unit.fetch("primaryPaths") + unit.fetch("contextPaths")

    expect(paths.all? { |rel| File.file?(File.join(ROOT_DIR, rel)) }).to(be(true))
  end

  it "selector prioritizes unseen then stale hash" do
    Dir.mktmpdir do |dir|
      ledger = File.join(dir, "ledger.json")
      seed_ledger(ledger)
      picked = RubyAgentSkills::SkillReview.select_next_from_catalog(
        catalog: sample_catalog, ledger_path: ledger,
      )

      expect(picked.fetch("id")).to(eq("gamma"))
    end
  end

  it "selector picks changed unit hash once all reviewed" do
    Dir.mktmpdir do |dir|
      ledger = File.join(dir, "ledger.json")
      seed_ledger_with_gamma(ledger)
      picked = RubyAgentSkills::SkillReview.select_next_from_catalog(
        catalog: sample_catalog, ledger_path: ledger,
      )

      expect(picked.fetch("id")).to(eq("beta"))
    end
  end

  private

  def sample_catalog
    [
      { "id" => "alpha", "unitHash" => "h1" },
      { "id" => "beta", "unitHash" => "h2" },
      { "id" => "gamma", "unitHash" => "h3" },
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
      ledger_path: ledger, skill_id:, source_sha: "sha1",
      unit_hash:, meta: { reviewed_at: }
    )
  end
end
