# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActiveSupportSystem") do
  let(:required_paths) do
    %w[
      skills/rails-active-support/SKILL.md
      patterns/rails/active-support-loading-boundary.md
      patterns/rails/active-support-concern-composition.md
      patterns/rails/active-support-class-configuration.md
      patterns/rails/active-support-current-context.md
      patterns/rails/active-support-notifications-contract.md
      patterns/rails/active-support-callback-boundary.md
      patterns/rails/active-support-time-semantics.md
      patterns/rails/active-support-inflection-boundary.md
      patterns/rails/active-support-testing.md
      evals/rails/active-support-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-active-support")

    expect(skill.fetch("path")).to(eq("skills/rails-active-support/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Active Support"))
    expect(skill.fetch("triggers")).to(include("ActiveSupport::Concern"))
    expect(skill.fetch("triggers")).to(include("ActiveSupport::CurrentAttributes"))
    expect(skill.fetch("triggers")).to(include("ActiveSupport::Notifications"))
    expect(skill.fetch("triggers")).to(include("class_attribute"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      active-support-loading-boundary
      active-support-concern-composition
      active-support-class-configuration
      active-support-current-context
      active-support-notifications-contract
      active-support-callback-boundary
      active-support-time-semantics
      active-support-inflection-boundary
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/active-support-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-active-support").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/active-support-contract.yml"))
  end

  it "router and agent contract include active support" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-active-support/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Active Support"))
    expect(routing).to(include("rails-active-support"))
    expect(routing).to(include("active-support-notifications-contract"))
    expect(change_contract).to(include("Rails Active Support changes"))
    expect(change_contract).to(include("ActiveSupport::Concern"))
    expect(change_contract).to(include("CurrentAttributes"))
    expect(change_contract).to(include("notification payload"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/active-support-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-active-support"))
    expect(evaluation.fetch("skills")).to(include("rails-observability"))
    expect(evaluation.fetch("skills")).to(include("ruby-concurrency"))
    expect(evaluation.fetch("patterns")).to(include("active-support-current-context"))
    expect(evaluation.fetch("patterns")).to(include("active-support-notifications-contract"))
    expect(evaluation.fetch("patterns")).to(include("active-support-inflection-boundary"))
  end

  it "skill covers active support lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-active-support/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Core extensions and loading",
      "ActiveSupport::Concern",
      "class_attribute and reusable configuration",
      "CurrentAttributes and execution context",
      "ActiveSupport::Callbacks",
      "ActiveSupport::Notifications",
      "Time and date semantics",
      "Inflection and dynamic constantization",
      "Security and concurrency",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Do not use instrumentation as the business event bus."))
    expect(skill).to(include("Never assume CurrentAttributes automatically propagates into every background job"))
    expect(skill).to(include("Do not use class_attribute as hidden mutable global application state."))
    expect(skill).to(include("prefer an explicit allowlisted mapping"))
  end
end
