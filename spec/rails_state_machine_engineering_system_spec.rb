# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsStateMachineEngineeringSystem") do
  def required_paths
    %w[
      skills/rails-state-machine-engineering/SKILL.md
      skills/rails-state-machine-engineering/references/transition-contracts.md
      skills/rails-state-machine-engineering/references/concurrency-and-events.md
      skills/rails-state-machine-engineering/references/side-effects-and-recovery.md
      skills/rails-state-machine-engineering/references/testing-and-migration.md
      patterns/rails/state-transition-guard.md
      patterns/testing/state-machine-testing.md
    ]
  end

  let(:state_machine_triggers) do
    ["state machine", "transition table", "terminal state", "AASM",
     "concurrent transitions", "out-of-order events"]
  end

  let(:evaluation_paths) do
    %w[evals/state-machine-engineering/order-state-machine-transition-contract.yml
       evals/state-machine-engineering/transition-side-effect-recovery.yml]
  end

  let(:skill_contract_sections) do
    ["Transition table", "Guards and exit actions",
     "Transition authorization", "Audit history",
     "Locking strategies", "Concurrent attempts",
     "Out-of-order events"]
  end

  let(:recovery_reference_sections) do
    ["## Transactional effects", "## Remote effects and durable intent",
     "## Failure recovery", "## Reconciliation"]
  end

  let(:manifest) do
    YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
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

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill with state triggers" do
    skill = manifest.fetch("skills").fetch("rails-state-machine-engineering")

    expect(skill.fetch("path")).to(eq("skills/rails-state-machine-engineering/SKILL.md"))
    state_machine_triggers.each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }
  end

  it "manifest registers state patterns" do
    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")
    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(rails_patterns).to(include("patterns/rails/state-transition-guard.md"))
    expect(testing_patterns).to(include("patterns/testing/state-machine-testing.md"))
  end

  it "manifest registers state evaluations" do
    evaluation = manifest.fetch("evaluations").fetch("state-machine-engineering")

    expect(evaluation.fetch("paths")).to(eq(evaluation_paths))
  end

  it "router routes state machines" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("Domain state machines"))
    expect(routing).to(include("rails-state-machine-engineering"))
    expect(routing)
      .to(include("AASM declaration is one implementation choice, not the contract"))
  end

  it "order routing case routes to state machine skill" do
    entry = routing_case("order-state-machine-not-aasm-trivia")

    expect(entry.fetch("primary_skills")).to(eq(["rails-state-machine-engineering"]))
  end

  it "webhook routing case routes to state machine skill" do
    entry = routing_case("webhook-transition-out-of-order")

    expect(entry.fetch("primary_skills")).to(eq(["rails-state-machine-engineering"]))
  end

  it "skill covers state contract sections" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-state-machine-engineering/SKILL.md"),
                      encoding: "UTF-8")

    skill_contract_sections.each { |section| expect(skill).to(include(section)) }
    expect(skill).to(include("Never write the state column outside the transition entry point."))
    expect(skill).to(include("Domain state machine changes"))
  end

  it "recovery reference covers side effect contract" do
    reference = File.read(
      File.join(ROOT_DIR,
                "skills/rails-state-machine-engineering/references/side-effects-and-recovery.md"),
      encoding: "UTF-8",
    )

    recovery_reference_sections.each { |section| expect(reference).to(include(section)) }
    expect(reference).to(include("intent before effect"))
  end

  it "patterns declare state contract" do
    guard = File.read(File.join(ROOT_DIR, "patterns/rails/state-transition-guard.md"),
                      encoding: "UTF-8")
    testing = File.read(File.join(ROOT_DIR, "patterns/testing/state-machine-testing.md"),
                        encoding: "UTF-8")

    expect(guard).to(include("## Failure modes"))
    expect(testing).to(include("## Failure modes"))
  end

  it "evaluations declare state machine contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))
      checks = Array(data.fetch("checks"))

      expect(Array(data.fetch("skills")).first).to(eq("rails-state-machine-engineering"))
      expect(checks).to(include("functional"))
      expect(checks).to(include("tests"))
    end
  end
end
