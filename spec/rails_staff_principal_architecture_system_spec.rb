# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsStaffPrincipalArchitectureSystem") do
  let(:required_paths) do
    %w[
      skills/rails-architecture/SKILL.md
      skills/rails-architecture/references/staff-principal-tradeoffs.md
      patterns/rails/architecture-problem-statement.md
      patterns/rails/dependency-direction-contract.md
      patterns/rails/bounded-context-contract.md
      patterns/rails/modular-monolith-boundary.md
      patterns/rails/data-ownership-contract.md
      patterns/rails/shared-kernel-contract.md
      patterns/rails/application-service-boundary.md
      patterns/rails/cross-cutting-ownership-contract.md
      patterns/rails/change-coupling-contract.md
      patterns/rails/distributed-boundary-readiness.md
      patterns/rails/architectural-migration-contract.md
      patterns/rails/architecture-decision-record-contract.md
      patterns/rails/architecture-fitness-check.md
      patterns/rails/architecture-tradeoff-contract.md
      patterns/rails/architecture-ownership-contract.md
      evals/rails/staff-principal-architecture-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration and retirement" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-architecture")
    eval_paths = m.fetch("evaluations").fetch("rails-architecture").fetch("paths")

    retired = m.fetch("retired_skills").fetch("rails-staff-principal-architecture")
    expect(retired).to(eq("rails-architecture"))
    expect(s.fetch("path")).to(eq("skills/rails-architecture/SKILL.md"))
    expect(eval_paths).to(include("evals/rails/staff-principal-architecture-contract.yml"))
  end

  it "manifest registers architecture patterns" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
  end

  it "router and skill boundaries" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT_DIR, "skills/rails-architecture/SKILL.md"),
                      encoding: "UTF-8")
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Staff and Principal Architecture"))
    expect(skill).to(include("staff-principal-tradeoffs.md"))
    expect(validator).to(include("rails_staff_principal_architecture_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/staff-principal-architecture-contract.yml"),
                encoding: "UTF-8"),
    )

    expect(e.fetch("skills")).to(include("rails-architecture"))
    expect(e.fetch("patterns")).to(include("data-ownership-contract"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "reference and sub architecture boundaries" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-architecture/SKILL.md"),
                      encoding: "UTF-8")
    ref = File.read(
      File.join(ROOT_DIR, "skills/rails-architecture/references/staff-principal-tradeoffs.md"),
      encoding: "UTF-8",
    )
    boundaries = %w[rails-executable-architecture rails-structural-analysis rails-design-decision]

    expect(boundaries.all? { |name| skill.include?(name) }).to(be(true))
    expect(ref).to(include("Architecture decision sequence"))
    expect(ref).to(include("Modular monolith first"))
  end
end
