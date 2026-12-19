# frozen_string_literal: true

require "minitest/autorun"
require "yaml"

class RailsSecurityEngineeringSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-security/SKILL.md
    skills/rails-security/references/threat-modeling-and-supply-chain.md
    patterns/rails/threat-model.md
    patterns/rails/trust-boundary.md
    patterns/rails/authorization-matrix.md
    patterns/rails/tenant-isolation-review.md
    patterns/rails/secret-management-boundary.md
    patterns/rails/ssrf-outbound-boundary.md
    patterns/rails/dependency-supply-chain.md
    patterns/rails/security-regression.md
  ].freeze

  def test_required_artifacts_exist
    REQUIRED_PATHS.each do |relative|
      assert(File.file?(File.join(ROOT, relative)), "missing #{relative}")
    end
  end

  def test_manifest_registers_skill_and_retirement
    manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-security")
    retired = manifest.fetch("retired_skills").fetch("rails-security-engineering")

    assert_equal("rails-security", retired)
    assert_equal("skills/rails-security/SKILL.md", skill.fetch("path"))
    assert(
      ["threat model", "tenant isolation", "secret management", "SSRF architecture",
       "dependency supply chain", "security regression"].all? { |t| skill.fetch("triggers").include?(t) },
    )
  end

  def test_manifest_registers_security_patterns
    manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(2).each { |relative| assert_includes(rails_patterns, relative) }
  end

  def test_router_and_skill_cover_threat_modeling
    routing = File.read(File.join(ROOT, "router", "ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT, "skills/rails-security/SKILL.md"), encoding: "UTF-8")

    assert_includes(routing, "Security engineering and threat modeling")
    assert_includes(routing, "rails-security")
    assert_includes(skill, "threat-modeling-and-supply-chain.md")
  end

  def test_security_evaluations_activate_rails_security
    %w[parameterized-query-boundary.yml authorization-boundary.yml].each do |filename|
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT, "evals/security", filename), encoding: "UTF-8"),
      )

      assert_includes(evaluation.fetch("skills"), "rails-security")
    end
  end

  def test_threat_modeling_reference_covers_architecture_security
    ref = File.read(
      File.join(ROOT, "skills/rails-security/references/threat-modeling-and-supply-chain.md"),
      encoding: "UTF-8",
    )
    sections = ["Threat-model procedure", "Defense in depth and tenant isolation",
                "Secrets and SSRF governance", "Supply-chain security",
                "Detection, abuse regression, and residual risk"]

    assert(sections.all? { |section| ref.include?(section) })
  end
end
