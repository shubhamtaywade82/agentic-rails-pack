# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "yaml"

class DeprecationGovernanceSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  EXPECTED_SKILLS = %w[
    typescript-core-engineering
    typescript-type-design
    typescript-runtime-contracts
    react-component-engineering
    react-state-effects
    react-data-fetching
    react-testing-engineering
    react-accessibility-performance
    react-architecture
  ].freeze

  def test_manifest_relocates_the_frontend_deprecation_boundary
    manifest = YAML.safe_load(File.read(manifest_path, encoding: "UTF-8"))
    deprecations = manifest.fetch("deprecations")
    relocated = manifest.fetch("relocated_skills")

    assert_empty(deprecations)
    assert_equal(EXPECTED_SKILLS.sort, relocated.keys.sort)
    relocated.each { |skill, target| assert_valid_relocation(skill, target, manifest) }
  end

  def test_validator_accepts_the_repository_deprecation_registry
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT, "scripts", "validate_deprecations.rb"),
      chdir: ROOT,
    )

    assert_predicate(status, :success?, "#{stdout}\n#{stderr}")
    assert_includes(stdout, "Validated 0 deprecation entries (9 relocated).")
  end

  def test_validator_executes_this_system_test
    validator = File.read(File.join(ROOT, "bin", "validate"), encoding: "UTF-8")

    assert_includes(validator, "scripts/validate_deprecations.rb")
    assert_includes(validator, "test/deprecation_governance_system_test.rb")
  end

  private

  def manifest_path
    File.join(ROOT, "skill-manifest.yml")
  end

  def assert_valid_relocation(skill, target, manifest)
    assert_match(%r{\Areact-agent-skills / .+}, target, skill)
    refute(manifest.fetch("skills").key?(skill), "#{skill} still in active skills")
    refute_path_exists(File.join(ROOT, "skills", skill))
  end
end
