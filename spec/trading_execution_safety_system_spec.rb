# frozen_string_literal: true

require "yaml"

RSpec.describe("TradingExecutionSafetySystem") do
  let(:required_paths) do
    %w[
      skills/trading-execution-safety/SKILL.md
      skills/trading-execution-safety/references/intent-and-identity.md
      skills/trading-execution-safety/references/submission-and-fills.md
      skills/trading-execution-safety/references/retries-and-reconciliation.md
      skills/trading-execution-safety/references/paper-live-and-testing.md
    ]
  end

  let(:execution_triggers) do
    ["order execution", "client order ID", "paper trading", "live trading",
     "partial fill", "broker reconciliation"]
  end

  let(:evaluation_paths) do
    %w[
      evals/trading-execution-safety/duplicate-order-prevention-contract.yml
      evals/trading-execution-safety/uncertain-outcome-reconciliation-contract.yml
    ]
  end

  let(:skill_invariants) do
    [
      "Never submit without a durable, uniquely identified intent recorded first.",
      "Never resubmit an order whose submission outcome is unknown; reconcile instead.",
      "Never let a live submission path be reachable by default",
    ]
  end

  let(:manifest) do
    YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill and family" do
    skill = manifest.fetch("skills").fetch("trading-execution-safety")

    expect(skill.fetch("path")).to(eq("skills/trading-execution-safety/SKILL.md"))
    expect(skill.fetch("family")).to(eq("trading"))
    execution_triggers.each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }
  end

  it "manifest registers execution evaluations" do
    evaluation = manifest.fetch("evaluations").fetch("trading-execution-safety")

    expect(evaluation.fetch("paths")).to(eq(evaluation_paths))
  end

  it "router routes execution safety" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("Trading execution safety"))
    expect(routing).to(include("trading-execution-safety"))
    expect(routing).to(include("where a defect has direct financial consequences"))
  end

  it "timeout routing case routes to execution safety" do
    entry = routing_case("broker-timeout-not-safe-retry")

    expect(entry.fetch("primary_skills")).to(eq(["trading-execution-safety"]))
  end

  it "live gate routing case routes to execution safety" do
    entry = routing_case("live-trading-fails-closed")

    expect(entry.fetch("primary_skills")).to(eq(["trading-execution-safety"]))
  end

  it "skill states execution invariants" do
    skill = File.read(File.join(ROOT_DIR, "skills/trading-execution-safety/SKILL.md"),
                      encoding: "UTF-8")

    skill_invariants.each { |invariant| expect(skill).to(include(invariant)) }
    expect(skill).to(include("Trading execution safety changes"))
  end

  it "references cover identity and fill contracts" do
    identity = read_reference("intent-and-identity.md")

    expect(identity).to(include("## Client order ID generation"))
    expect(identity).to(include("## Duplicate prevention at three layers"))
  end

  it "references cover fill semantics" do
    fills = read_reference("submission-and-fills.md")

    expect(fills).to(include("## Acknowledgement versus fill"))
    expect(fills).to(include("## Partial fills"))
  end

  it "paper live reference covers gates and testing" do
    reference = read_reference("paper-live-and-testing.md")

    expect(reference).to(include("## Paper/live separation"))
    expect(reference).to(include("## Fail-closed gates"))
    expect(reference).to(include("## Execution testing"))
  end

  it "evaluations declare execution contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))
      checks = Array(data.fetch("checks"))

      expect(Array(data.fetch("skills")).first).to(eq("trading-execution-safety"))
      expect(checks).to(include("functional"))
      expect(checks).to(include("tests"))
    end
  end

  private

  def read_reference(name)
    File.read(File.join(ROOT_DIR, "skills", "trading-execution-safety", "references", name),
              encoding: "UTF-8")
  end

  def routing_case(id)
    cases = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    ).fetch("cases")
    entry = cases.find { |candidate| candidate["id"] == id }
    expect(entry).not_to(be_nil, "missing routing case #{id}")
    entry
  end
end
