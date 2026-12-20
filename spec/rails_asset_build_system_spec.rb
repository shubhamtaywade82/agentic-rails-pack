# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsAssetBuildSystem") do
  let(:required_paths) do
    %w[
      skills/rails-asset-build-engineering/SKILL.md
      patterns/rails/rails-asset-pipeline-contract.md
      patterns/rails/importmap-contract.md
      patterns/rails/jsbundling-contract.md
      patterns/rails/cssbundling-contract.md
      patterns/rails/bin-dev-process-contract.md
      patterns/rails/asset-build-reproducibility.md
      patterns/rails/asset-build-production-parity.md
      patterns/rails/asset-dependency-boundary.md
      patterns/testing/asset-build-testing.md
      evals/rails/asset-build-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers asset build skill" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-asset-build-engineering")

    expect(skill.fetch("path")).to(eq("skills/rails-asset-build-engineering/SKILL.md"))
    %w[
      asset
      assets
      build
      asset pipeline
      Importmap
      importmap-rails
      jsbundling
      jsbundling-rails
      cssbundling
      cssbundling-rails
      Propshaft
      Sprockets
      bin/dev
      Procfile.dev
      precompile
      JavaScript build
      CSS build
    ].each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      rails-asset-pipeline-contract
      importmap-contract
      jsbundling-contract
      cssbundling-contract
      bin-dev-process-contract
      asset-build-reproducibility
      asset-build-production-parity
      asset-dependency-boundary
    ].each { |name| expect(rails_patterns).to(include("patterns/rails/#{name}.md")) }

    expect(manifest.fetch("patterns").fetch("testing").fetch("paths")).to(
      include("patterns/testing/asset-build-testing.md"),
    )
    expect(manifest.fetch("evaluations").fetch("rails-asset-build-engineering").fetch("paths")).to(
      include("evals/rails/asset-build-contract.yml"),
    )
  end

  it "router and agent contract include asset building" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-asset-build-engineering/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Asset and Build Infrastructure engineering"))
    expect(routing).to(include("rails-asset-build-engineering"))

    expect(change_contract).to(include("Rails asset/build changes"))
    expect(change_contract).to(include("production-like"))
    expect(change_contract).to(include("lockfile"))
  end

  it "evaluation contract is registered" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/asset-build-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-asset-build-engineering"))
    expect(evaluation.fetch("patterns")).to(include("asset-build-reproducibility"))
    expect(evaluation.fetch("patterns")).to(include("asset-build-testing"))
    expect(evaluation.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill covers build boundary" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-asset-build-engineering/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Strategy selection",
      "Dependency and runtime contracts",
      "Development process",
      "Build determinism",
      "Development/production parity",
      "CI and deployment",
      "Security",
      "Caching and artifacts",
      "Testing strategy",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Do not claim reproducibility merely because one local build succeeded."))
    expect(skill).to(include("Never expose secrets through frontend environment variables"))
    expect(skill).to(include("Do not claim asset/build correctness without build evidence."))
  end
end
