# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsRoutingSystem") do
  let(:required_paths) do
    %w[
      skills/rails-routing/SKILL.md
      patterns/rails/route-precedence-contract.md
      patterns/rails/nested-route-boundary.md
      patterns/rails/route-scope-namespace-contract.md
      patterns/rails/route-constraint-contract.md
      patterns/rails/route-helper-contract.md
      patterns/rails/route-concern-contract.md
      patterns/rails/direct-route-resolution.md
      patterns/rails/mounted-endpoint-boundary.md
      patterns/rails/catch-all-route-boundary.md
      patterns/testing/route-testing.md
      evals/rails/routing-contract.yml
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
    skill = manifest.fetch("skills").fetch("rails-routing")

    expect(skill.fetch("path")).to(eq("skills/rails-routing/SKILL.md"))
    %w[routes route resources nested namespace scope constraints subdomain host format polymorphic
       direct resolve concern catch-all mounted localized precedence].each do |trigger|
      expect(skill.fetch("triggers").join(" ")).to(include(trigger))
    end

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      route-precedence-contract
      nested-route-boundary
      route-scope-namespace-contract
      route-constraint-contract
      route-helper-contract
      route-concern-contract
      direct-route-resolution
      mounted-endpoint-boundary
      catch-all-route-boundary
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    expect(manifest.fetch("patterns").fetch("testing").fetch("paths")).to(
      include("patterns/testing/route-testing.md"),
    )
    expect(manifest.fetch("evaluations").fetch("rails-routing").fetch("paths")).to(
      include("evals/rails/routing-contract.yml"),
    )
  end

  it "router and agent contract include routing" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-routing/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Routing deep engineering"))
    expect(routing).to(include("rails-routing"))
    expect(routing).to(include("route-precedence-contract"))
    expect(routing).to(include("nested-route-boundary"))

    expect(change_contract).to(include("Rails Routing changes"))
    expect(change_contract).to(include("route precedence"))
    expect(change_contract).to(include("routing constraints"))
    expect(change_contract).to(include("URL helper contracts"))
    expect(change_contract).to(include("mounted boundaries"))
  end

  it "skill covers deep routing contract" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-routing/SKILL.md"), encoding: "UTF-8")

    [
      "Route precedence and shadowing",
      "Nested and shallow resources",
      "Namespaces and scopes",
      "Constraints",
      "Route helpers and URL generation",
      "Routing concerns",
      "Direct routes and resolve",
      "Rack mounts and engines",
      "API and format routing",
      "Localization and host-aware routing",
      "Route-file organization",
      "Testing and verification",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include(
                       "Routing answers which endpoint receives a request, not whether the actor " \
                       "may perform the operation.",
                     ))
    expect(skill).to(include("first matching route wins"))
    expect(skill).to(include(
                       "Do not perform database writes, network calls, authorization workflows, " \
                       "or business transactions inside constraints.",
                     ))
    expect(skill).to(include("assert_generates"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(File.read(File.join(ROOT_DIR, "evals/rails/routing-contract.yml"),
                                          encoding: "UTF-8"))

    expect(evaluation.fetch("skills")).to(include("rails-routing"))
    expect(evaluation.fetch("skills")).to(include("rails-action-controller"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("patterns")).to(include("route-precedence-contract"))
    expect(evaluation.fetch("patterns")).to(include("route-helper-contract"))
    expect(evaluation.fetch("patterns")).to(include("route-testing"))
  end
end
