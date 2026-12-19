# frozen_string_literal: true

require "open3"
require "rbconfig"
require "yaml"

RSpec.describe "DeprecationGovernanceSystem" do
  ROOT_ded7a0 = File.expand_path("..", __dir__)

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

  def manifest_path
    File.join(ROOT_ded7a0, "skill-manifest.yml")
  end

  def assert_valid_relocation(skill, target, manifest)
    expect(target).to match(%r{\Areact-agent-skills / .+})
    expect(manifest.fetch("skills").key?(skill)).to be false
    expect(File.exist?(File.join(ROOT_ded7a0, "skills", skill))).to be false
  end

  it "manifest relocates the frontend deprecation boundary" do
    manifest = YAML.safe_load(File.read(manifest_path, encoding: "UTF-8"))
    deprecations = manifest.fetch("deprecations")
    relocated = manifest.fetch("relocated_skills")

    expect(deprecations).to be_empty
    expect(relocated.keys.sort).to eq(EXPECTED_SKILLS.sort)
    relocated.each { |skill, target| assert_valid_relocation(skill, target, manifest) }
  end

  it "validator accepts the repository deprecation registry" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_ded7a0, "scripts", "validate_deprecations.rb"),
      chdir: ROOT_ded7a0
    )

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Validated 0 deprecation entries (9 relocated).")
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_ded7a0, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("scripts/validate_deprecations.rb")
    expect(validator).to include("test/deprecation_governance_system_test.rb")
  end
end
