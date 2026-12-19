# frozen_string_literal: true

require "minitest/autorun"
require "yaml"

class RailsCrossBoundaryAuthorizationSecuritySystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  REQUIRED_PATHS = %w[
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
  ].freeze

  def test_required_artifacts_exist
    REQUIRED_PATHS.each { |p| assert(File.file?(File.join(ROOT, p)), "missing #{p}") }
  end

  def test_manifest_registration_and_retirement
    m = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-authorization")
    eval_paths = m.fetch("evaluations").fetch("rails-authorization").fetch("paths")

    assert_equal("rails-authorization",
                 m.fetch("retired_skills").fetch("rails-cross-boundary-authorization-security"))
    assert_equal("skills/rails-authorization/SKILL.md", s.fetch("path"))
    assert_includes(eval_paths, "evals/rails/cross-boundary-authorization-contract.yml")
  end

  def test_manifest_registers_cross_boundary_patterns
    m = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.grep(%r{^patterns/rails/}).each { |p| assert_includes(rails, p) }
  end

  def test_router_and_validator_reference_consolidated_owner
    routing = File.read(File.join(ROOT, "router/ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT, "skills/rails-authorization/SKILL.md"), encoding: "UTF-8")
    validator = File.read(File.join(ROOT, "bin/validate"), encoding: "UTF-8")

    assert_includes(routing, "Rails Cross-Boundary Authorization and Security Composition")
    assert_includes(skill, "cross-boundary-composition.md")
    assert_includes(validator, "rails_cross_boundary_authorization_security_system_test.rb")
  end

  def test_evaluation_contract
    e = YAML.safe_load(
      File.read(File.join(ROOT, "evals/rails/cross-boundary-authorization-contract.yml"),
                encoding: "UTF-8"),
    )

    assert_includes(e.fetch("skills"), "rails-authorization")
    assert_includes(e.fetch("patterns"), "background-reauthorization-composition")
    assert_equal("scope_control", e.fetch("checks").last)
  end

  def test_reference_covers_cross_boundary_contracts
    ref = File.read(
      File.join(ROOT, "skills/rails-authorization/references/cross-boundary-composition.md"),
      encoding: "UTF-8",
    )
    terms = ["Resource lookup", "Controller and service parity",
             "Background jobs & event consumers", "Action Cable & realtime",
             "Capability propagation", "Authorization caching"]

    assert(terms.all? { |term| ref.include?(term) })
  end
end
