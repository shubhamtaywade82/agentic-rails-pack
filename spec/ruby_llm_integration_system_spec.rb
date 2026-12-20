# frozen_string_literal: true

require "yaml"

RSpec.describe("RubyLlmIntegrationSystem") do
  let(:required_paths) do
    %w[
      skills/ruby-llm-integration/SKILL.md
      skills/ruby-llm-integration/references/provider-adapters-and-budgets.md
      skills/ruby-llm-integration/references/output-validation-and-tools.md
      skills/ruby-llm-integration/references/operations-and-degradation.md
    ]
  end

  let(:llm_triggers) do
    ["LLM integration", "RubyLLM", "Ollama integration", "structured output",
     "tool calls", "prompt injection", "token budget"]
  end

  let(:evaluation_paths) do
    %w[
      evals/llm-integration/structured-output-tool-authorization-contract.yml
      evals/llm-integration/llm-degradation-and-deterministic-path-contract.yml
    ]
  end

  let(:skill_invariants) do
    [
      "Never place model output inside the prompt as instructions",
      "Never execute a tool call because the model requested it",
      "Never let an LLM call bypass, soften, or substitute a deterministic guard",
      "Never call a provider without a timeout and a budget.",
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
    skill = manifest.fetch("skills").fetch("ruby-llm-integration")

    expect(skill.fetch("path")).to(eq("skills/ruby-llm-integration/SKILL.md"))
    expect(skill.fetch("family")).to(eq("ruby"))
    llm_triggers.each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }
  end

  it "manifest registers llm evaluations" do
    evaluation = manifest.fetch("evaluations").fetch("llm-integration")

    expect(evaluation.fetch("paths")).to(eq(evaluation_paths))
  end

  it "router routes llm integration" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to(include("Ruby LLM integration"))
    expect(routing).to(include("ruby-llm-integration"))
    expect(routing).to(include("The model proposes; the application disposes"))
  end

  it "guard routing case routes to llm integration" do
    entry = routing_case("llm-output-before-guard-not-instead")

    expect(entry.fetch("primary_skills")).to(eq(["ruby-llm-integration"]))
  end

  it "degradation routing case routes to llm integration" do
    entry = routing_case("llm-provider-unavailable-degrades")

    expect(entry.fetch("primary_skills")).to(eq(["ruby-llm-integration"]))
  end

  it "skill states llm invariants" do
    skill = File.read(File.join(ROOT_DIR, "skills/ruby-llm-integration/SKILL.md"),
                      encoding: "UTF-8")

    skill_invariants.each { |invariant| expect(skill).to(include(invariant)) }
    expect(skill).to(include("Ruby LLM integration changes"))
  end

  it "adapter reference covers budget contract" do
    reference = read_reference("provider-adapters-and-budgets.md")

    expect(reference).to(include("## The adapter boundary"))
    expect(reference).to(include("## Timeouts and retries"))
    expect(reference).to(include("## Token and cost budgets"))
  end

  it "output reference covers injection and tools" do
    reference = read_reference("output-validation-and-tools.md")

    expect(reference).to(include("## Structured output"))
    expect(reference).to(include("## Prompt-injection boundaries"))
    expect(reference).to(include("## Tool-call authorization"))
  end

  it "operations reference covers degradation" do
    reference = read_reference("operations-and-degradation.md")

    expect(reference).to(include("## LLM observability"))
    expect(reference).to(include("## Graceful degradation"))
    expect(reference).to(include("## LLMs in deterministic systems"))
  end

  it "evaluations declare llm contract" do
    evaluation_paths.each do |relative|
      data = YAML.safe_load(File.read(File.join(ROOT_DIR, relative), encoding: "UTF-8"))
      checks = Array(data.fetch("checks"))

      expect(Array(data.fetch("skills")).first).to(eq("ruby-llm-integration"))
      expect(checks).to(include("functional"))
      expect(checks).to(include("tests"))
    end
  end

  private

  def read_reference(name)
    File.read(File.join(ROOT_DIR, "skills", "ruby-llm-integration", "references", name),
              encoding: "UTF-8")
  end

  def routing_case(id)
    cases = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    ).fetch("cases")
    cases.find { |entry| entry["id"] == id } || raise(KeyError, "missing routing case #{id}")
  end
end
