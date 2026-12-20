# frozen_string_literal: true

require "yaml"

RSpec.describe("RubyFinancialDataIntegritySystem") do
  let(:required_paths) do
    %w[
      skills/ruby-financial-data-integrity/SKILL.md
      skills/ruby-financial-data-integrity/references/numeric-representation.md
      skills/ruby-financial-data-integrity/references/ledger-and-balances.md
      skills/ruby-financial-data-integrity/references/fees-quantities-and-pnl.md
      skills/ruby-financial-data-integrity/references/reconciliation-and-testing.md
    ].freeze
  end

  let(:financial_triggers) do
    ["BigDecimal", "decimal precision", "rounding mode", "double-entry",
     "posting idempotency", "PnL"].freeze
  end

  let(:evaluation_paths) do
    %w[
      evals/financial-data-integrity/money-representation-and-rounding-contract.yml
      evals/financial-data-integrity/double-entry-posting-invariant-contract.yml
    ].freeze
  end

  let(:skill_invariants) do
    [
      "Never use `Float` for money or for any value that must survive arithmetic unchanged.",
      "Never mutate a balance outside a balancing journal transaction.",
      "Never post a business event twice",
    ].freeze
  end

  let(:manifest) do
    YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill and triggers" do
    skill = manifest.fetch("skills").fetch("ruby-financial-data-integrity")

    expect(skill.fetch("path")).to(eq("skills/ruby-financial-data-integrity/SKILL.md"))
    expect(skill.fetch("family")).to(eq("ruby"))
    financial_triggers.each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }
  end

  it "manifest registers financial evaluations" do
    evaluation = manifest.fetch("evaluations").fetch("financial-data-integrity")

    expect(evaluation.fetch("paths")).to(eq(evaluation_paths))
  end

  it "router routes financial integrity" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("Financial data integrity"))
    expect(routing).to(include("ruby-financial-data-integrity"))
    expect(routing).to(include("balances moved only through balancing journal entries"))
  end

  it "fee routing case routes to financial integrity" do
    entry = routing_case("cents-off-fee-calculation")

    expect(entry.fetch("primary_skills")).to(eq(["ruby-financial-data-integrity"]))
  end

  it "ledger replay routing case routes to financial integrity" do
    entry = routing_case("ledger-idempotent-replay")

    expect(entry.fetch("primary_skills")).to(eq(["ruby-financial-data-integrity"]))
  end

  it "skill states financial invariants" do
    skill = File.read(File.join(ROOT_DIR, "skills/ruby-financial-data-integrity/SKILL.md"),
                      encoding: "UTF-8")

    skill_invariants.each { |invariant| expect(skill).to(include(invariant)) }
    expect(skill).to(include("Financial data integrity changes"))
  end

  it "references cover representation and ledger contracts" do
    representation = read_reference("numeric-representation.md")

    expect(representation).to(include("## Parsing boundaries"))
    expect(representation).to(include("## Rounding decisions"))
  end

  it "ledger reference covers posting contract" do
    ledger = read_reference("ledger-and-balances.md")

    expect(ledger).to(include("## Double-entry invariants"))
    expect(ledger).to(include("## Posting transactions"))
    expect(ledger).to(include("## Atomic balance updates"))
  end

  it "pnl and reconciliation references cover contracts" do
    pnl = read_reference("fees-quantities-and-pnl.md")
    recon = read_reference("reconciliation-and-testing.md")

    expect(pnl).to(include("## Fee arithmetic"))
    expect(pnl).to(include("## PnL and weighted averages"))
    expect(recon).to(include("## External reconciliation"))
  end

  it "evaluations declare financial contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))
      checks = Array(data.fetch("checks"))

      expect(Array(data.fetch("skills")).first).to(eq("ruby-financial-data-integrity"))
      expect(checks).to(include("functional"))
      expect(checks).to(include("tests"))
    end
  end

  def read_reference(name)
    File.read(File.join(ROOT_DIR, "skills", "ruby-financial-data-integrity", "references", name),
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
