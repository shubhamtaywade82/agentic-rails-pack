# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionViewSystem") do
  let(:required_paths) do
    %w[
      skills/rails-action-view/SKILL.md
      patterns/rails/action-view-partial-contract.md
      patterns/rails/action-view-strict-locals.md
      patterns/rails/action-view-output-safety.md
      patterns/rails/action-view-layout-contract.md
      patterns/rails/action-view-helper-boundary.md
      patterns/rails/action-view-render-performance.md
      patterns/rails/action-view-localized-template.md
      patterns/rails/action-view-testing.md
      evals/rails/action-view-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-action-view")

    expect(skill.fetch("path")).to(eq("skills/rails-action-view/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Action View"))
    expect(skill.fetch("triggers")).to(include("strict locals"))
    expect(skill.fetch("triggers")).to(include("output safety"))
    expect(skill.fetch("triggers")).to(include("localized views"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      action-view-partial-contract
      action-view-strict-locals
      action-view-output-safety
      action-view-layout-contract
      action-view-helper-boundary
      action-view-render-performance
      action-view-localized-template
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/action-view-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-view").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/action-view-contract.yml"))
  end

  it "router and agent contract include action view" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-view/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Action View"))
    expect(routing).to(include("rails-action-view"))
    expect(routing).to(include("action-view-output-safety"))
    expect(change_contract).to(include("Rails Action View changes"))
    expect(change_contract).to(include("strict locals"))
    expect(change_contract).to(include("output safety"))
    expect(change_contract).to(include("localized template"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/action-view-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-action-view"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("skills")).to(include("rails-i18n"))
    expect(evaluation.fetch("patterns")).to(include("action-view-output-safety"))
    expect(evaluation.fetch("patterns")).to(include("action-view-render-performance"))
    expect(evaluation.fetch("patterns")).to(include("action-view-testing"))
  end

  it "skill covers action view lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-action-view/SKILL.md"), encoding: "UTF-8")

    [
      "Rendering boundary",
      "Template and lookup contract",
      "Partial contract",
      "Strict locals",
      "Layout boundary",
      "Helper boundary",
      "Output safety and sanitization",
      "Forms and tag helpers",
      "Localization",
      "Rendering performance",
      "Caching interaction",
      "Security and privacy",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Never mark user input HTML-safe"))
    expect(skill).to(include("Do not use locale-specific templates as an authorization mechanism."))
    expect(skill).to(include(
                       "Never cache a private fragment under a key shared across tenants or authorization scopes.",
                     ))
    expect(skill).to(include(
                       "Do not make ordinary rendering tests depend on external network services.",
                     ))
  end
end
