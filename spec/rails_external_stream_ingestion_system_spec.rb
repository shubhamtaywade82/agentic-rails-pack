# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsExternalStreamIngestionSystem") do
  let(:required_paths) do
    %w[
      skills/rails-external-stream-ingestion/SKILL.md
      skills/rails-external-stream-ingestion/references/connection-lifecycle.md
      skills/rails-external-stream-ingestion/references/buffering-and-ordering.md
      skills/rails-external-stream-ingestion/references/freshness-and-recovery.md
      skills/rails-external-stream-ingestion/references/state-and-testing.md
    ].freeze
  end

  let(:feed_triggers) do
    [
      "external stream",
      "market data feed",
      "feed reconnection",
      "feed backpressure",
      "stale feed",
    ].freeze
  end

  let(:evaluation_paths) do
    %w[
      evals/external-stream-ingestion/reconnect-resubscription-contract.yml
      evals/external-stream-ingestion/feed-freshness-failure-semantics.yml
    ].freeze
  end

  let(:skill_contract_sections) do
    %w[
      Connection ownership Bounded buffering Freshness contract Stale-feed detection
      Missing events and gaps Event time versus processing time Failure semantics
    ].freeze
  end

  let(:state_and_testing_sections) do
    %w[
      ## Subscription registry ## Thread-safe feed state ## Cache consistency
      ## Deterministic fake-client tests
    ].freeze
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill with feed triggers" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-external-stream-ingestion")

    expect(skill.fetch("path")).to(eq("skills/rails-external-stream-ingestion/SKILL.md"))
    feed_triggers.each do |trigger|
      expect(skill.fetch("triggers")).to(include(trigger))
    end
  end

  it "manifest registers evaluations" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    paths = manifest.fetch("evaluations").fetch("external-stream-ingestion").fetch("paths")

    expect(paths).to(eq(evaluation_paths))
  end

  it "router routes feed ingestion away from action cable" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("External stream ingestion"))
    expect(routing).to(include("rails-external-stream-ingestion"))
    expect(routing).to(include("External stream ingestion owns the consuming side"))
  end

  it "routing case routes feed client to ingestion skill" do
    entry = routing_case("external-feed-client-not-action-cable")

    expect(entry.fetch("primary_skills").first).to(eq("rails-external-stream-ingestion"))
    expect(Array(entry.fetch("secondary_skills"))).to(include("rails-action-cable"))
  end

  it "routing case routes stale feed guard to ingestion skill" do
    entry = routing_case("stale-feed-order-guard")

    expect(entry.fetch("primary_skills").first).to(eq("rails-external-stream-ingestion"))
    expect(Array(entry.fetch("secondary_skills"))).to(include("rails-reliability-engineering"))
  end

  it "skill covers stream contract sections" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-external-stream-ingestion/SKILL.md"),
                      encoding: "UTF-8")

    skill_contract_sections.each { |section| expect(skill).to(include(section)) }
  end

  it "state and testing reference covers subscription and testing contract" do
    reference = read_skill_reference("state-and-testing.md")

    state_and_testing_sections.each { |section| expect(reference).to(include(section)) }
  end

  it "skill states stream failure invariants" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-external-stream-ingestion/SKILL.md"),
                      encoding: "UTF-8")

    expect(skill).to(include("Never let a feed callback block"))
    expect(skill).to(include("Do not treat a live connection as proof of fresh data"))
    expect(skill).to(include("External stream ingestion changes"))
  end

  it "evaluations declare feed contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))

      expect(Array(data.fetch("skills")).first).to(eq("rails-external-stream-ingestion"))
      expect(Array(data.fetch("checks"))).to(include("functional"))
      expect(Array(data.fetch("checks"))).to(include("tests"))
    end
  end

  def read_skill_reference(name)
    File.read(File.join(ROOT_DIR, "skills", "rails-external-stream-ingestion", "references", name),
              encoding: "UTF-8")
  end

  def routing_case(id)
    cases = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    ).fetch("cases")
    cases.find { |entry| entry["id"] == id } ||
      raise(RSpec::Expectations::ExpectationNotMetError, "missing routing case #{id}")
  end
end
