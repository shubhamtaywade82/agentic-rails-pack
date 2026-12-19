# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsApiIntegrationSystem" do
  ROOT_bcf218 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-api-integration/SKILL.md
    patterns/rails/api-contract-versioning.md
    patterns/ruby-design/resilient-http-client.md
    patterns/rails/webhook-ingestion.md
    patterns/rails/idempotent-request.md
    evals/ruby-workshop/external-api-client.yml
    evals/ruby-workshop/rails-rest-contract.yml
    evals/ruby-workshop/rails-authentication-boundary.yml
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_bcf218, relative))).to be true
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_bcf218, "skill-manifest.yml"),
                                        encoding: "UTF-8"))

    skill = manifest.fetch("skills").fetch("rails-api-integration")

    expect(skill.fetch("path")).to eq("skills/rails-api-integration/SKILL.md")
    expect(skill.fetch("triggers")).to include("API contract")
    expect(skill.fetch("triggers")).to include("webhook")
    expect(skill.fetch("triggers")).to include("idempotency key")

    expect(manifest.fetch("patterns").fetch("rails").fetch("paths")).to include("patterns/rails/api-contract-versioning.md")
    expect(manifest.fetch("patterns").fetch("rails").fetch("paths")).to include("patterns/rails/webhook-ingestion.md")
    expect(manifest.fetch("patterns").fetch("rails").fetch("paths")).to include("patterns/rails/idempotent-request.md")
    expect(manifest.fetch("patterns").fetch("ruby-design").fetch("paths")).to include("patterns/ruby-design/resilient-http-client.md")
  end

  it "api evaluations activate skill" do
    %w[external-api-client.yml rails-rest-contract.yml
       rails-authentication-boundary.yml].each do |filename|
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT_bcf218, "evals/ruby-workshop", filename), encoding: "UTF-8")
      )

      expect(evaluation.fetch("skills")).to include("rails-api-integration")
    end
  end

  it "routing contains integration composition" do
    routing = File.read(File.join(ROOT_bcf218, "router", "ROUTING.md"), encoding: "UTF-8")

    expect(routing).to include("Rails API and integration architecture")
    expect(routing).to include("rails-api-integration")
  end
end
