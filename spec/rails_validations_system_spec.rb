# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsValidationsSystem") do
  let(:required_paths) do
    %w[
      skills/rails-validations/SKILL.md
      patterns/rails/validation-boundary.md
      patterns/rails/validation-context-contract.md
      patterns/rails/validation-condition-contract.md
      patterns/rails/validation-uniqueness-database-contract.md
      patterns/rails/validation-associated-graph.md
      patterns/rails/validation-custom-validator.md
      patterns/rails/validation-strict-failure.md
      patterns/rails/validation-error-contract.md
      patterns/rails/validation-callback-boundary.md
      patterns/rails/validation-bypass-audit.md
      patterns/rails/validation-testing.md
      evals/rails/validations-contract.yml
    ].freeze
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-validations")

    expect(skill.fetch("path")).to(eq("skills/rails-validations/SKILL.md"))

    %w[validation errors validation context uniqueness validates_associated validates_with strict
       validation custom validator validation bypass].each do |trigger|
      expect(skill.fetch("triggers").join(" ")).to(include(trigger))
    end

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      validation-boundary
      validation-context-contract
      validation-condition-contract
      validation-uniqueness-database-contract
      validation-associated-graph
      validation-custom-validator
      validation-strict-failure
      validation-error-contract
      validation-callback-boundary
      validation-bypass-audit
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    expect(manifest.fetch("patterns").fetch("testing").fetch("paths"))
      .to(include("patterns/rails/validation-testing.md"))
    expect(manifest.fetch("evaluations").fetch("rails-validations").fetch("paths"))
      .to(include("evals/rails/validations-contract.yml"))
  end

  it "router and agent contract include validations" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-validations/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Validation deep engineering"))
    expect(routing).to(include("validation-uniqueness-database-contract"))
    expect(change_contract).to(include("Rails Validations changes"))
    expect(change_contract).to(include("validation contexts"))
    expect(change_contract).to(include("validation bypass"))
  end

  it "skill covers validation contract" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-validations/SKILL.md"), encoding: "UTF-8")

    %w[
      Validation lifecycle
      Built-in validator selection
      Validation contexts
      Validation errors
      Custom validation methods
      Associated validation
      Uniqueness and concurrent invariants
      Strict validations
      Validation callbacks
      Validation bypass paths
      API form and controller integration
      Security and tenant isolation
      Verification
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Validation is not authorization"))
    uniqueness_invariant =
      "A uniqueness validator improves feedback but does not create database uniqueness enforcement"
    expect(skill).to(include(uniqueness_invariant))
    expect(skill).to(include("Do not use custom contexts to make ordinary save silently accept invalid domain states."))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(File.read(File.join(ROOT_DIR, "evals/rails/validations-contract.yml"),
                                          encoding: "UTF-8"))

    expect(evaluation.fetch("skills")).to(include("rails-validations"))
    expect(evaluation.fetch("skills")).to(include("rails-active-record"))
    expect(evaluation.fetch("skills")).to(include("rails-database-engineering"))
    expect(evaluation.fetch("patterns")).to(include("validation-context-contract"))
    expect(evaluation.fetch("patterns")).to(include("validation-uniqueness-database-contract"))
    expect(evaluation.fetch("patterns")).to(include("validation-error-contract"))
    expect(evaluation.fetch("patterns")).to(include("validation-bypass-audit"))
    expect(evaluation.fetch("patterns")).to(include("validation-testing"))
  end
end
