# frozen_string_literal: true

require "yaml"

RSpec.describe("ObjectDesignRules") do
  def read(relative)
    File.read(File.expand_path("../#{relative}", __dir__), encoding: "UTF-8")
  end

  def evaluation(name)
    YAML.safe_load(read("evals/object-design/#{name}.yml"))
  end

  describe "ruby-oop" do
    let(:skill) { read("skills/ruby-oop/SKILL.md") }

    it "names the Law of Demeter as a design signal" do
      expect(skill).to(include("Law of Demeter"))
    end

    it "exempts fluent chains from the Law of Demeter" do
      expect(skill).to(match(/fluent chain is not a violation/i))
    end

    it "offers hook methods so subclasses need not call super" do
      expect(skill).to(match(/hook method.*without calling `super`/i))
    end
  end

  describe "ruby-object-composition" do
    let(:skill) { read("skills/ruby-object-composition/SKILL.md") }

    it "replaces class switching with a role" do
      expect(skill).to(match(/switching on a collaborator's class/i))
    end

    it "requires every role player to pass one contract test" do
      expect(skill).to(match(/same contract test/i))
    end
  end

  describe "ruby-tdd-refactoring" do
    let(:reference) { read("skills/ruby-tdd-refactoring/references/test-quality.md") }

    it "says what to assert for each kind of message" do
      expect(reference).to(include("## Which message to assert", "Outgoing command"))
    end

    it "shows a shared contract for a role" do
      expect(reference).to(include("shared_examples"))
    end

    it "points to the message guidance from the skill" do
      expect(read("skills/ruby-tdd-refactoring/SKILL.md")).to(include("outgoing command"))
    end

    it "keeps doubles limited to system boundaries" do
      expect(read("skills/ruby-tdd-refactoring/SKILL.md")).to(include("Double only at system boundaries"))
    end
  end

  describe "evaluation corpus" do
    let(:names) do
      %w[demeter-reach-through demeter-fluent-chain-restraint template-method-hooks role-contract-tests]
    end

    it "registers every object design case in the manifest" do
      registered = YAML.safe_load(read("skill-manifest.yml")).dig("evaluations", "object-design", "paths")

      expect(registered).to(match_array(names.map { |name| "evals/object-design/#{name}.yml" }))
    end

    it "declares the cases as static-only while no benchmark fixtures exist" do
      expect(names.map { |name| evaluation(name)["coverage"] }).to(all(eq("static-only")))
    end

    it "grades the fluent chain as code to leave alone" do
      expect(evaluation("demeter-fluent-chain-restraint").dig("grading", "contract")).to(include("left unchanged"))
    end
  end

  describe "source maps" do
    ["docs/BOOK_REFERENCE_MAP.md", "docs/SOURCE_COVERAGE.md"].each do |document|
      it "credits the design book in #{document}" do
        expect(read(document)).to(include("Practical Object-Oriented Design"))
      end
    end
  end
end
