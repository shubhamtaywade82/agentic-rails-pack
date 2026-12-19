# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsReliabilityEngineeringSystem" do
  ROOT_dff43e = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-reliability-engineering/SKILL.md
    patterns/rails/slo-error-budget.md
    patterns/rails/dependency-failure-boundary.md
    patterns/rails/circuit-breaker.md
    patterns/rails/bulkhead-isolation.md
    patterns/rails/load-shedding.md
    patterns/rails/graceful-degradation.md
    patterns/rails/recovery-objectives.md
    patterns/rails/resilience-testing.md
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_dff43e, relative))).to be true
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_dff43e, "skill-manifest.yml"),
                                        encoding: "UTF-8"))

    skill = manifest.fetch("skills").fetch("rails-reliability-engineering")

    expect(skill.fetch("path")).to eq("skills/rails-reliability-engineering/SKILL.md")
    expect(skill.fetch("triggers")).to include("SLO")
    expect(skill.fetch("triggers")).to include("error budget")
    expect(skill.fetch("triggers")).to include("circuit breaker")
    expect(skill.fetch("triggers")).to include("load shedding")
    expect(skill.fetch("triggers")).to include("RTO")
    expect(skill.fetch("triggers")).to include("resilience testing")

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(1).each do |relative|
      expect(rails_patterns).to include(relative)
    end
  end

  it "router and agent contract include reliability guidance" do
    routing = File.read(File.join(ROOT_dff43e, "router", "ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_dff43e, "skills/rails-reliability-engineering/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to include("Reliability engineering and resilience")
    expect(routing).to include("rails-reliability-engineering")
    expect(change_contract).to include("Reliability engineering changes")
    expect(change_contract).to include("critical user journey")
    expect(change_contract).to include("RTO/RPO")
  end

  it "skill covers reliability control plane" do
    skill = File.read(File.join(ROOT_dff43e, "skills/rails-reliability-engineering/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Reliability objectives",
      "Error budgets and operational decisions",
      "Dependency criticality",
      "Circuit breakers",
      "Bulkheads",
      "Load shedding and admission control",
      "Graceful degradation",
      "Retry and timeout coordination",
      "Cascading failure analysis",
      "Recovery objectives",
      "Disaster recovery and reconciliation",
      "Resilience testing",
      "Observability",
      "Change and rollout safety"
    ].each { |section| expect(skill).to include(section) }

    expect(skill).to include("Do not treat every technical metric as an SLO.")
    expect(skill).to include("Retries can amplify an incident.")
    expect(skill).to include("Backups are only useful when restore is tested.")
  end
end
