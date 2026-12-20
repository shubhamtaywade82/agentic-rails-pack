# frozen_string_literal: true

require "yaml"
require_relative "../lib/ruby_agent_skills/fact_manifest"

RSpec.describe("AgentWorkflowContracts") do
  describe "AgentWorkflowContractsSystemTest" do
    def references = File.join(ROOT_DIR, "skills", "agent-workflow", "references")
    def skill_path = File.join(ROOT_DIR, "skills", "agent-workflow", "SKILL.md")
    def fact_gate = File.join(references, "fact-gate.md")
    def execution_control = File.join(references, "execution-control.md")
    def validate_path = File.join(ROOT_DIR, "bin", "validate")
    def fact_manifest = RubyAgentSkills::FactManifest

    def control_sections
      [
        "## 1. Destructive commands and approval boundaries",
        "## 2. Credential and network access",
        "## 3. Checkpointing and recovery",
        "## 4. Verified undo of failed multi-file changes",
        "## 5. Budgets: tokens, tool calls, runtime, and context",
        "## 6. Reproducibility and decision provenance",
      ]
    end

    def documented_example
      block = File.read(fact_gate, encoding: "UTF-8")[/```yaml\n(.*?)```/m, 1]
      YAML.safe_load(block.to_s, permitted_classes: [], aliases: false).fetch("facts")
    end

    def fact(id, klass, critical, **extra)
      fact = { "id" => id, "class" => klass, "task_critical" => critical }
      fact.merge(extra.transform_keys(&:to_s))
    end

    def malformed_manifests
      {
        "unknown class" => [fact("a", "observd", true, source: "x")],
        "observed without a source" => [fact("a", "observed", true)],
        "inferred without a basis" => [fact("a", "inferred", true)],
        "string task_critical" => [fact("a", "observed", "yes", source: "x")],
        "duplicate ids" => [fact("a", "observed", true, source: "x"),
                            fact("a", "observed", false, source: "y")],
        "empty list" => [],
        "non-mapping fact" => ["ruby-version"],
      }
    end

    def assert_rejected(facts, label)
      result = fact_manifest.evaluate(facts)

      expect(result["status"]).to(eq("blocked"), label)
      assert_empty_rejection_lists(result, label)
    end

    def assert_empty_rejection_lists(result, label)
      expect(result["errors"]).not_to(be_empty, label)
      expect(result["blocking"]).to(be_empty, label)
      expect(result["unverified"]).to(be_empty, label)
    end

    it "documented example blocks on the task critical inference" do
      result = fact_manifest.evaluate(documented_example)

      expect(result["status"]).to(eq("blocked"))
      expect(result["blocking"]).to(eq(["queue-adapter"]))
      expect(result["unverified"]).to(eq(["replica-topology"]))
    end

    it "fully evidenced manifest proceeds" do
      facts = [fact("ruby", "observed", true, source: ".ruby-version"),
               fact("rails", "derived", true, source: "Gemfile.lock; major version rule")]

      result = fact_manifest.evaluate(facts)

      expect(result["status"]).to(eq("proceed"))
      expect(result["blocking"]).to(be_empty)
    end

    it "non critical unknowns do not block but are reported" do
      facts = [fact("ruby", "observed", true, source: ".ruby-version"),
               fact("replica", "unknown", false)]

      result = fact_manifest.evaluate(facts)

      expect(result["status"]).to(eq("proceed"))
      expect(result["unverified"]).to(eq(["replica"]))
    end

    it "task critical unknown blocks" do
      result = fact_manifest.evaluate([fact("auth", "unknown", true)])

      expect(result["status"]).to(eq("blocked"))
      expect(result["blocking"]).to(eq(["auth"]))
    end

    it "malformed manifests are rejected without partial evaluation" do
      malformed_manifests.each { |label, facts| assert_rejected(facts, label) }
    end

    it "skill links both references" do
      skill = File.read(skill_path, encoding: "UTF-8")

      expect(skill).to(include("references/fact-gate.md"))
      expect(skill).to(include("references/execution-control.md"))
    end

    it "execution control declares all six sections" do
      text = File.read(execution_control, encoding: "UTF-8")

      missing = control_sections.reject { |heading| text.include?(heading) }

      expect(missing).to(be_empty)
    end

    it "execution control gives each section a contract mechanism and evidence" do
      text = File.read(execution_control, encoding: "UTF-8")
      counts = %w[Contract Mechanism Evidence].map { |label| text.scan(/^#{label}: /).length }

      expect(counts).to(eq([6, 6, 6]))
    end

    it "references stay within the reference size limit" do
      [fact_gate, execution_control].each do |path|
        expect(File.readlines(path, encoding: "UTF-8").length).to(be <= 500, path)
      end
    end

    it "validator executes this system test" do
      validator = File.read(validate_path, encoding: "UTF-8")

      expect(validator).to(include("test/agent_workflow_contracts_system_test.rb"))
    end
  end

  describe "RuntimeDetectionAndQualityContractTest" do
    def read_doc(relative_path)
      File.read(File.join(ROOT_DIR, relative_path), encoding: "UTF-8")
    end

    def assert_tokens(text, tokens)
      missing = tokens.reject { |tok| text.include?(tok) }

      expect(missing).to(be_empty, "missing tokens: #{missing.join(', ')}")
    end

    it "agents md detects runtime and stays under budget" do
      agents = read_doc("AGENTS.md")
      tokens = %w[.ruby-version Gemfile.lock load_defaults Minitest RSpec .ai-kit/ RuboCop Brakeman
                  bundler-audit]

      expect(agents.lines.length).to(be <= 150)
      assert_tokens(agents, tokens)
    end

    it "agent workflow detects runtime and test runner" do
      workflow = read_doc("skills/agent-workflow/SKILL.md")
      tokens = %w[.ruby-version Gemfile.lock config/application.rb Minitest RSpec .ai-kit/
                  brakeman bundler-audit]

      assert_tokens(workflow, tokens)
    end

    it "bootstrap checks ai kit and dual runners" do
      bootstrap = read_doc("skills/rails-application-bootstrap/SKILL.md")

      assert_tokens(bootstrap, %w[.ai-kit/ Minitest RSpec])
    end

    it "poro and clean code encode small surface bounds" do
      poro = read_doc("skills/ruby-poro/SKILL.md")
      clean = read_doc("skills/ruby-clean-code/SKILL.md")

      expect(poro).to(include("Data.define"))
      assert_tokens(clean, ["30 lines", "3 nesting"])
    end

    it "method design encodes parameter and length bounds" do
      method_design = read_doc("skills/ruby-method-design/SKILL.md")

      assert_tokens(method_design, ["4 parameters", "30 lines"])
    end
  end
end
