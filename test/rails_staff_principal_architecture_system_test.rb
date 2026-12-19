# frozen_string_literal: true

require "minitest/autorun"
require "yaml"

class RailsStaffPrincipalArchitectureSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  REQUIRED_PATHS = %w[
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
  ].freeze

  def test_required_artifacts_exist
    REQUIRED_PATHS.each { |p| assert(File.file?(File.join(ROOT, p)), "missing #{p}") }
  end

  def test_manifest_registration_and_retirement
    m = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-architecture")
    eval_paths = m.fetch("evaluations").fetch("rails-architecture").fetch("paths")

    assert_equal("rails-architecture",
                 m.fetch("retired_skills").fetch("rails-staff-principal-architecture"))
    assert_equal("skills/rails-architecture/SKILL.md", s.fetch("path"))
    assert_includes(eval_paths, "evals/rails/staff-principal-architecture-contract.yml")
  end

  def test_manifest_registers_architecture_patterns
    m = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.grep(%r{^patterns/rails/}).each { |p| assert_includes(rails, p) }
  end

  def test_router_and_skill_boundaries
    routing = File.read(File.join(ROOT, "router/ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT, "skills/rails-architecture/SKILL.md"), encoding: "UTF-8")
    validator = File.read(File.join(ROOT, "bin/validate"), encoding: "UTF-8")

    assert_includes(routing, "Rails Staff and Principal Architecture")
    assert_includes(skill, "staff-principal-tradeoffs.md")
    assert_includes(validator, "rails_staff_principal_architecture_system_test.rb")
  end

  def test_evaluation_contract
    e = YAML.safe_load(
      File.read(File.join(ROOT, "evals/rails/staff-principal-architecture-contract.yml"),
                encoding: "UTF-8"),
    )

    assert_includes(e.fetch("skills"), "rails-architecture")
    assert_includes(e.fetch("patterns"), "data-ownership-contract")
    assert_equal("scope_control", e.fetch("checks").last)
  end

  def test_reference_and_sub_architecture_boundaries
    skill = File.read(File.join(ROOT, "skills/rails-architecture/SKILL.md"), encoding: "UTF-8")
    ref = File.read(
      File.join(ROOT, "skills/rails-architecture/references/staff-principal-tradeoffs.md"),
      encoding: "UTF-8",
    )
    boundaries = %w[rails-executable-architecture rails-structural-analysis rails-design-decision]

    assert(boundaries.all? { |name| skill.include?(name) })
    assert_includes(ref, "Architecture decision sequence")
    assert_includes(ref, "Modular monolith first")
  end
end
