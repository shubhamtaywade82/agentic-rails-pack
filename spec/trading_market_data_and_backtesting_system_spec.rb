# frozen_string_literal: true

require "yaml"

RSpec.describe("TradingMarketDataAndBacktestingSystem") do
  let(:required_paths) do
    %w[
      skills/trading-market-data-and-backtesting/SKILL.md
      skills/trading-market-data-and-backtesting/references/market-data-integrity.md
      skills/trading-market-data-and-backtesting/references/indicators-and-lookahead.md
      skills/trading-market-data-and-backtesting/references/simulation-and-evaluation.md
    ]
  end

  let(:market_data_triggers) do
    ["OHLCV", "candle gaps", "timeframe alignment", "session calendar",
     "backtest", "look-ahead bias", "out-of-sample"]
  end

  let(:evaluation_paths) do
    %w[
      evals/market-data-and-backtesting/ohlcv-integrity-and-gaps-contract.yml
      evals/market-data-and-backtesting/backtest-lookahead-contract.yml
    ]
  end

  let(:skill_invariants) do
    [
      "Never let a backtest observe data beyond the simulated decision time.",
      "Never silently forward-fill or interpolate a gap without recording it.",
      "Never fill a simulated order at a price that required knowing the future",
    ]
  end

  let(:manifest) do
    YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                             encoding: "UTF-8"))
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill and triggers" do
    skill = manifest.fetch("skills").fetch("trading-market-data-and-backtesting")

    expect(skill.fetch("path")).to(eq("skills/trading-market-data-and-backtesting/SKILL.md"))
    expect(skill.fetch("family")).to(eq("trading"))
    market_data_triggers.each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }
  end

  it "manifest registers market data evaluations" do
    evaluation = manifest.fetch("evaluations").fetch("market-data-and-backtesting")

    expect(evaluation.fetch("paths")).to(eq(evaluation_paths))
  end

  it "router routes market data and backtesting" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("Market data and backtesting"))
    expect(routing).to(include("trading-market-data-and-backtesting"))
    expect(routing).to(include("measurement infrastructure"))
  end

  it "backtest routing case routes to market data skill" do
    entry = routing_case("backtest-looks-too-good")

    expect(entry.fetch("primary_skills")).to(eq(["trading-market-data-and-backtesting"]))
  end

  it "candle routing case routes to market data skill" do
    entry = routing_case("candle-gaps-timezone-boundary")

    expect(entry.fetch("primary_skills")).to(eq(["trading-market-data-and-backtesting"]))
  end

  it "skill states market data invariants" do
    skill = File.read(File.join(ROOT_DIR, "skills/trading-market-data-and-backtesting/SKILL.md"),
                      encoding: "UTF-8")

    skill_invariants.each { |invariant| expect(skill).to(include(invariant)) }
    expect(skill).to(include("Market data and backtesting changes"))
  end

  it "data reference covers ohlcv and calendars" do
    reference = read_reference("market-data-integrity.md")

    expect(reference).to(include("## The OHLCV contract"))
    expect(reference).to(include("## Candle gaps"))
    expect(reference).to(include("## Session calendars and timezones"))
  end

  it "lookahead reference covers as of discipline" do
    reference = read_reference("indicators-and-lookahead.md")

    expect(reference).to(include("## Look-ahead bias"))
    expect(reference).to(include("## Data leakage beyond prices"))
  end

  it "simulation reference covers fills and evaluation" do
    reference = read_reference("simulation-and-evaluation.md")

    expect(reference).to(include("## Fill models"))
    expect(reference).to(include("## Deterministic replay"))
    expect(reference).to(include("## Out-of-sample evaluation"))
  end

  it "evaluations declare market data contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))
      checks = Array(data.fetch("checks"))

      expect(Array(data.fetch("skills")).first).to(eq("trading-market-data-and-backtesting"))
      expect(checks).to(include("functional"))
      expect(checks).to(include("tests"))
    end
  end

  def read_reference(name)
    File.read(
      File.join(ROOT_DIR, "skills", "trading-market-data-and-backtesting", "references", name),
      encoding: "UTF-8",
    )
  end

  def routing_case(id)
    cases = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    ).fetch("cases")
    cases.find { |entry| entry["id"] == id } || raise(ArgumentError, "missing routing case #{id}")
  end
end
