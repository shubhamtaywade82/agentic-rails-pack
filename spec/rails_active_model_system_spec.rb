# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActiveModelSystem") do
  let(:required_paths) do
    %w[
      skills/rails-active-model/SKILL.md
      patterns/rails/active-model-boundary.md
      patterns/rails/active-model-attributes-contract.md
      patterns/rails/active-model-validation-contract.md
      patterns/rails/active-model-dirty-lifecycle.md
      patterns/rails/active-model-callback-boundary.md
      patterns/rails/active-model-conversion-contract.md
      patterns/rails/active-model-serialization-contract.md
      patterns/rails/active-model-testing.md
      evals/rails/active-model-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-active-model")

    expect(skill.fetch("path")).to(eq("skills/rails-active-model/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Active Model"))
    expect(skill.fetch("triggers")).to(include("ActiveModel::Model"))
    expect(skill.fetch("triggers")).to(include("ActiveModel::Attributes"))
    expect(skill.fetch("triggers")).to(include("ActiveModel::Dirty"))
    expect(skill.fetch("triggers")).to(include("ActiveModel::Callbacks"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      active-model-boundary
      active-model-attributes-contract
      active-model-validation-contract
      active-model-dirty-lifecycle
      active-model-callback-boundary
      active-model-conversion-contract
      active-model-serialization-contract
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/active-model-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-active-model").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/active-model-contract.yml"))
  end

  it "router and agent contract include active model" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-active-model/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Active Model"))
    expect(routing).to(include("rails-active-model"))
    expect(routing).to(include("active-model-boundary"))
    expect(change_contract).to(include("Rails Active Model changes"))
    expect(change_contract).to(include("ActiveModel::Model"))
    expect(change_contract).to(include("validation is authorization"))
    expect(change_contract).to(include("Active Model lint"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/active-model-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-active-model"))
    expect(evaluation.fetch("skills")).to(include("rails-validations"))
    expect(evaluation.fetch("patterns")).to(include("active-model-attributes-contract"))
    expect(evaluation.fetch("patterns")).to(include("active-model-conversion-contract"))
    expect(evaluation.fetch("patterns")).to(include("active-model-serialization-contract"))
  end

  it "skill covers active model lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-active-model/SKILL.md"), encoding: "UTF-8")

    [
      "Boundary selection",
      "Model API contract",
      "Attributes and type semantics",
      "Validation and errors",
      "Conversion and naming",
      "Dirty tracking",
      "Callbacks",
      "Serialization",
      "Translation",
      "Form/input objects",
      "Active Model versus Active Record",
      "Security and privacy",
      "Testing and linting",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Do not use Active Model as a lightweight Active Record replacement."))
    expect(skill).to(include("Never treat validation success as authorization."))
    expect(skill).to(include("Do not treat Dirty as proof of persistence."))
    expect(skill).to(include("Do not serialize every attribute by default."))
  end
end
