# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsAuthorizationSystem") do
  let(:required_paths) do
    %w[
      skills/rails-authorization/SKILL.md
      patterns/rails/authorization-mechanism-boundary.md
      patterns/rails/policy-object-boundary.md
      patterns/rails/authorized-scope-boundary.md
      patterns/rails/tenant-isolation-authorization.md
      patterns/rails/role-capability-boundary.md
      patterns/rails/contextual-authorization.md
      patterns/rails/authorization-service-boundary.md
      patterns/rails/background-authorization-boundary.md
      patterns/rails/api-authorization-boundary.md
      patterns/rails/action-cable-authorization-boundary.md
      patterns/rails/authorization-cache-identity.md
      patterns/rails/authorization-audit-contract.md
      patterns/testing/authorization-testing.md
      evals/rails/authorization-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers authorization" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-authorization")

    expect(skill.fetch("path")).to(eq("skills/rails-authorization/SKILL.md"))
    [
      "authorization",
      "policy",
      "Pundit",
      "CanCanCan",
      "tenant isolation",
      "object-level authorization",
      "IDOR",
      "authorized scope",
      "role",
      "permission",
    ].each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      authorization-mechanism-boundary
      policy-object-boundary
      authorized-scope-boundary
      tenant-isolation-authorization
      role-capability-boundary
      contextual-authorization
      authorization-service-boundary
      background-authorization-boundary
      api-authorization-boundary
      action-cable-authorization-boundary
      authorization-cache-identity
      authorization-audit-contract
    ].each { |name| expect(rails_patterns).to(include("patterns/rails/#{name}.md")) }

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/testing/authorization-testing.md"))

    eval_paths = manifest.fetch("evaluations").fetch("rails-authorization").fetch("paths")

    expect(eval_paths).to(include("evals/rails/authorization-contract.yml"))
  end

  it "router and agent contract include authorization" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-authorization/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Authorization engineering"))
    expect(routing).to(include("rails-authorization"))
    expect(routing).to(include("authorized-scope-boundary"))

    expect(change_contract).to(include("Rails authorization changes"))
    expect(change_contract).to(include("keep authentication and authorization separate"))
    expect(change_contract).to(include("tenant isolation"))
    expect(change_contract).to(include("cross-tenant"))
  end

  it "evaluation activates expected contracts" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/authorization-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-authorization"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("patterns")).to(include("authorized-scope-boundary"))
    expect(evaluation.fetch("patterns")).to(include("tenant-isolation-authorization"))
    expect(evaluation.fetch("patterns")).to(include("background-authorization-boundary"))
    expect(evaluation.fetch("patterns")).to(include("authorization-testing"))
  end

  it "skill covers authorization lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-authorization/SKILL.md"), encoding: "UTF-8")

    [
      "Authorization model",
      "Policy boundary",
      "Object-level authorization",
      "Collection authorization",
      "Tenant isolation",
      "Roles, permissions, and contextual authorization",
      "State-dependent authorization",
      "Controllers and APIs",
      "Service objects and domain workflows",
      "Background jobs",
      "Action Cable and realtime",
      "Webhooks and service identities",
      "Authorization versus validation and strong parameters",
      "Fail closed",
      "TOCTOU and transactional boundaries",
      "Caching",
      "Audit and observability",
      "Testing strategy",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include(
                       "Authentication establishes identity; authorization establishes permission.",
                     ))
    expect(skill).to(include("Do not use frontend route guards as authorization."))
    expect(skill).to(include("Never trust a client-supplied tenant ID as proof of tenancy."))
    expect(skill).to(include("re-authorize the operation"))
  end
end
