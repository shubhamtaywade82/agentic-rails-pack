# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionTextSystem") do
  let(:required_paths) do
    %w[
      skills/rails-action-text/SKILL.md
      patterns/rails/action-text-content-contract.md
      patterns/rails/action-text-sanitization-security.md
      patterns/rails/action-text-attachment-authorization.md
      patterns/rails/action-text-rendering.md
      patterns/rails/action-text-api-boundary.md
      patterns/rails/action-text-preload-performance.md
      patterns/rails/action-text-lifecycle.md
      patterns/rails/action-text-attachable-contract.md
      patterns/rails/action-text-testing.md
      evals/rails/action-text-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-action-text")

    expect(skill.fetch("path")).to(eq("skills/rails-action-text/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Action Text"))
    expect(skill.fetch("triggers")).to(include("has_rich_text"))
    expect(skill.fetch("triggers")).to(include("Trix"))
    expect(skill.fetch("triggers")).to(include("Signed Global ID attachable"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[action-text-content-contract action-text-sanitization-security
       action-text-attachment-authorization action-text-rendering action-text-api-boundary
       action-text-preload-performance action-text-lifecycle action-text-attachable-contract].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/action-text-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-text").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/action-text-contract.yml"))
  end

  it "router and agent contract include action text" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-text/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Action Text"))
    expect(routing).to(include("rails-action-text"))
    expect(routing).to(include("action-text-attachment-authorization"))
    expect(change_contract).to(include("Rails Action Text changes"))
    expect(change_contract).to(include("Signed Global IDs as authorization"))
    expect(change_contract).to(include("server-side sanitization"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/action-text-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-action-text"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("skills")).to(include("rails-active-storage"))
    expect(evaluation.fetch("patterns")).to(include("action-text-sanitization-security"))
    expect(evaluation.fetch("patterns")).to(include("action-text-attachment-authorization"))
    expect(evaluation.fetch("patterns")).to(include("action-text-api-boundary"))
  end

  it "skill covers action text lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-action-text/SKILL.md"), encoding: "UTF-8")

    [
      "Ownership boundary",
      "Content contract",
      "Editing authorization",
      "Trix/editor boundary",
      "Sanitization boundary",
      "Links and URLs",
      "Attachments",
      "Signed Global ID attachables",
      "Attachables and rendering",
      "Missing attachables",
      "Rendering boundary",
      "API boundary",
      "Rich text and localization",
      "Forms and parameters",
      "Persistence and lifecycle",
      "Performance and N+1",
      "Caching rendered rich text",
      "Content size and resource limits",
      "Search/indexing",
      "Security and privacy",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    sanitization_rule = "Never treat successful sanitization as proof that the user was authorized " \
                        "to reference every embedded object."
    attachment_rule = "Never let a user embed arbitrary privileged objects merely because they can " \
                      "construct or obtain a signed identifier."

    expect(skill).to(include(sanitization_rule))
    expect(skill).to(include(attachment_rule))
    expect(skill).to(include("Never claim rich-text safety merely because the content originated in Trix."))
    expect(skill).to(include("Do not expose internal Action Text storage tables as a public API contract."))
  end
end
