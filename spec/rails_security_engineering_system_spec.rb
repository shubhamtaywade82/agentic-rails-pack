# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsSecurityEngineeringSystem" do
  ROOT_760712 = File.expand_path("..", __dir__)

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

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_760712, relative))).to be true
    end
  end

  it "manifest registers skill and retirement" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_760712, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-security")
    retired = manifest.fetch("retired_skills").fetch("rails-security-engineering")

    expect(retired).to eq("rails-security")
    expect(skill.fetch("path")).to eq("skills/rails-security/SKILL.md")
    expect(["threat model", "tenant isolation", "secret management", "SSRF architecture",
            "dependency supply chain", "security regression"].all? { |t| skill.fetch("triggers").include?(t) }).to be true
  end

  it "manifest registers security patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_760712, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(2).each { |relative| expect(rails_patterns).to include(relative) }
  end

  it "router and skill cover threat modeling" do
    routing = File.read(File.join(ROOT_760712, "router", "ROUTING.md"), encoding: "UTF-8")
    skill = File.read(File.join(ROOT_760712, "skills/rails-security/SKILL.md"), encoding: "UTF-8")

    expect(routing).to include("Security engineering and threat modeling")
    expect(routing).to include("rails-security")
    expect(skill).to include("threat-modeling-and-supply-chain.md")
  end

  it "security evaluations activate rails security" do
    %w[parameterized-query-boundary.yml authorization-boundary.yml].each do |filename|
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT_760712, "evals/security", filename), encoding: "UTF-8")
      )

      expect(evaluation.fetch("skills")).to include("rails-security")
    end
  end

  it "threat modeling reference covers architecture security" do
    ref = File.read(
      File.join(ROOT_760712,
                "skills/rails-security/references/threat-modeling-and-supply-chain.md"),
      encoding: "UTF-8"
    )
    sections = ["Threat-model procedure", "Defense in depth and tenant isolation",
                "Secrets and SSRF governance", "Supply-chain security",
                "Detection, abuse regression, and residual risk"]

    expect(sections.all? { |section| ref.include?(section) }).to be true
  end
end
