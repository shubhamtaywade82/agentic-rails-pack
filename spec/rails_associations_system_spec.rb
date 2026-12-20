# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsAssociationsSystem") do
  let(:required_paths) do
    %w[
      skills/rails-associations/SKILL.md
      patterns/rails/association-cardinality-contract.md
      patterns/rails/association-inverse-contract.md
      patterns/rails/through-association-contract.md
      patterns/rails/polymorphic-association-boundary.md
      patterns/rails/association-dependent-lifecycle.md
      patterns/rails/association-autosave-contract.md
      patterns/rails/association-counter-touch-contract.md
      patterns/rails/association-callback-contract.md
      patterns/rails/association-loading-contract.md
      patterns/rails/association-testing.md
      evals/rails/associations-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-associations")

    expect(skill.fetch("path")).to(eq("skills/rails-associations/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("belongs_to"))
    expect(skill.fetch("triggers")).to(include("has_many"))
    expect(skill.fetch("triggers")).to(include("has_many :through"))
    expect(skill.fetch("triggers")).to(include("polymorphic"))
    expect(skill.fetch("triggers")).to(include("inverse_of"))
    expect(skill.fetch("triggers")).to(include("dependent"))
    expect(skill.fetch("triggers")).to(include("autosave"))
    expect(skill.fetch("triggers")).to(include("counter_cache"))
    expect(skill.fetch("triggers")).to(include("association callbacks"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      association-cardinality-contract
      association-inverse-contract
      through-association-contract
      polymorphic-association-boundary
      association-dependent-lifecycle
      association-autosave-contract
      association-counter-touch-contract
      association-callback-contract
      association-loading-contract
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/association-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-associations").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/associations-contract.yml"))
  end

  it "router and agent contract include associations" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-associations/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Associations"))
    expect(routing).to(include("rails-associations"))
    expect(routing).to(include("association-cardinality-contract"))
    expect(change_contract).to(include("Rails Associations changes"))
    expect(change_contract).to(include("inverse_of"))
    expect(change_contract).to(include("through associations"))
    expect(change_contract).to(include("polymorphic"))
    expect(change_contract).to(include("dependent lifecycle"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/associations-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-associations"))
    expect(evaluation.fetch("skills")).to(include("rails-database-engineering"))
    expect(evaluation.fetch("patterns")).to(include("association-inverse-contract"))
    expect(evaluation.fetch("patterns")).to(include("through-association-contract"))
    expect(evaluation.fetch("patterns")).to(include("polymorphic-association-boundary"))
    expect(evaluation.fetch("patterns")).to(include("association-dependent-lifecycle"))
    expect(evaluation.fetch("patterns")).to(include("association-testing"))
  end

  it "skill covers association lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-associations/SKILL.md"), encoding: "UTF-8")

    [
      "Cardinality and ownership",
      "belongs_to contract",
      "has_one and uniqueness",
      "has_many collection semantics",
      "Through associations",
      "Polymorphic associations",
      "Inverse associations",
      "Autosave and nested persistence",
      "Dependent lifecycle",
      "Counter caches and touch",
      "Association callbacks",
      "Association extensions",
      "Loading and inverse-aware performance",
      "Security and tenant isolation",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("An association does not itself establish authorization"))
    expect(skill).to(include("Do not model one-to-one semantics with has_one alone"))
    expect(skill).to(include("Do not accept arbitrary client-provided polymorphic type names"))
    expect(skill).to(include("Do not use association callbacks for"))
    expect(skill).to(include("Do not combine database cascading"))
  end
end
