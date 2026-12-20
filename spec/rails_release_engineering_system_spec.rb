# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsReleaseEngineeringSystem") do
  let(:required_paths) do
    %w[
      skills/rails-release-engineering/SKILL.md
      patterns/rails/release-risk-classification.md
      patterns/rails/artifact-provenance.md
      patterns/rails/deployment-gate.md
      patterns/rails/progressive-delivery.md
      patterns/rails/environment-parity.md
      patterns/rails/rollback-rollforward.md
      patterns/rails/release-health-verification.md
      patterns/rails/release-evidence.md
    ].freeze
  end

  let(:runtime_evals) do
    %w[
      zero-downtime-release.yml
      migration-gate.yml
      config-contract.yml
      graceful-shutdown.yml
      puma-capacity.yml
    ].freeze
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-release-engineering")

    expect(skill.fetch("path")).to(eq("skills/rails-release-engineering/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("release readiness"))
    expect(skill.fetch("triggers")).to(include("artifact provenance"))
    expect(skill.fetch("triggers")).to(include("deployment gate"))
    expect(skill.fetch("triggers")).to(include("progressive delivery"))
    expect(skill.fetch("triggers")).to(include("rollback"))
    expect(skill.fetch("triggers")).to(include("release health"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.drop(1).each { |relative| expect(rails_patterns).to(include(relative)) }
  end

  it "routing and agent contract include release engineering" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-release-engineering/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Release engineering and release readiness"))
    expect(routing).to(include("rails-release-engineering"))
    expect(routing).to(include("progressive-delivery"))
    expect(change_contract).to(include("Rails release engineering changes"))
    expect(change_contract).to(include("immutable source/artifact identity"))
    expect(change_contract).to(include("rollback or roll-forward"))
    expect(change_contract).to(include("user-impact"))
  end

  it "runtime evaluations activate release engineering" do
    runtime_evals.each do |filename|
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "evals/runtime", filename), encoding: "UTF-8"),
      )

      expect(evaluation.fetch("skills")).to(include("rails-release-engineering"))
    end
  end

  it "skill covers release lifecycle" do
    skill = File.read(
      File.join(ROOT_DIR, "skills/rails-release-engineering/SKILL.md"),
      encoding: "UTF-8",
    )

    [
      "Change risk classification",
      "Reproducible artifacts",
      "Pre-release verification",
      "Deployment gates",
      "Progressive delivery",
      "Environment parity",
      "Migration and worker compatibility",
      "Rollback versus roll-forward",
      "Release health verification",
      "Release evidence and audit trail",
      "Failed release handling",
    ].each { |section| expect(skill).to(include(section)) }

    artifact_invariant =
      "Do not treat a successful local build as evidence that the production artifact is identical."
    expect(skill).to(include(artifact_invariant))
    expect(skill).to(include("Never assume application rollback can reverse an irreversible database change."))
    expect(skill).to(include("A healthy process with degraded user outcomes is not a successful release."))
  end
end
