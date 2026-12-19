# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsCrossBoundaryAuthorizationSecuritySystem") do
  let(:required_paths) do
    %w[
      skills/rails-authorization/SKILL.md
      skills/rails-authorization/references/cross-boundary-composition.md
      patterns/rails/authorization-context-contract.md
      patterns/rails/authorization-decision-boundary.md
      patterns/rails/authorized-resource-resolution.md
      patterns/rails/controller-service-authorization-composition.md
      patterns/rails/background-reauthorization-composition.md
      patterns/rails/api-authorization-composition.md
      patterns/rails/realtime-authorization-composition.md
      patterns/rails/engine-authorization-composition.md
      patterns/rails/operational-authorization-composition.md
      patterns/rails/event-consumer-authorization-contract.md
      patterns/rails/capability-propagation-contract.md
      patterns/rails/authorization-denial-contract.md
      patterns/rails/authorization-cache-composition.md
      patterns/rails/authorization-audit-composition.md
      evals/rails/cross-boundary-authorization-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration and retirement" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-authorization")
    retired = m.fetch("retired_skills").fetch("rails-cross-boundary-authorization-security")

    expect(retired).to(eq("rails-authorization"))
    expect(s.fetch("path")).to(eq("skills/rails-authorization/SKILL.md"))
    evals = m.fetch("evaluations").fetch("rails-authorization").fetch("paths")
    expect(evals).to(include("evals/rails/cross-boundary-authorization-contract.yml"))
  end

  it "manifest registers cross boundary patterns" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
  end

  it "router and validator reference consolidated owner" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT_DIR, "skills/rails-authorization/SKILL.md"),
                      encoding: "UTF-8")
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Cross-Boundary Authorization and Security Composition"))
    expect(skill).to(include("cross-boundary-composition.md"))
    expect(validator).to(include("rails_cross_boundary_authorization_security_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/cross-boundary-authorization-contract.yml"),
                encoding: "UTF-8"),
    )

    expect(e.fetch("skills")).to(include("rails-authorization"))
    expect(e.fetch("patterns")).to(include("background-reauthorization-composition"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "reference covers cross boundary contracts" do
    ref = File.read(
      File.join(ROOT_DIR, "skills/rails-authorization/references/cross-boundary-composition.md"),
      encoding: "UTF-8",
    )
    terms = ["Resource lookup", "Controller and service parity",
             "Background jobs & event consumers", "Action Cable & realtime",
             "Capability propagation", "Authorization caching"]

    expect(terms.all? { |term| ref.include?(term) }).to(be(true))
  end
end
