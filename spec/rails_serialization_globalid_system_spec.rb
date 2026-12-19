# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsSerializationGlobalidSystem" do
  ROOT_4fe600 = File.expand_path("..", __dir__)
  REQUIRED_PATHS = %w[
    skills/rails-serialization-globalid-engineering/SKILL.md
    patterns/rails/serialization-boundary-contract.md
    patterns/rails/serializable-hash-allowlist.md
    patterns/rails/json-representation-contract.md
    patterns/rails/nested-serialization-boundary.md
    patterns/rails/sensitive-serialization-contract.md
    patterns/rails/serialization-versioning-contract.md
    patterns/rails/globalid-identity-contract.md
    patterns/rails/signed-globalid-integrity-contract.md
    patterns/rails/globalid-locator-allowlist.md
    patterns/rails/globalid-resolution-failure-contract.md
    patterns/rails/activejob-argument-serialization-contract.md
    patterns/rails/custom-activejob-serializer-contract.md
    evals/rails/serialization-globalid-contract.yml
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each { |p| expect(File.file?(File.join(ROOT_4fe600, p))).to be true }
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_4fe600, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-serialization-globalid-engineering")

    expect(s.fetch("path")).to eq("skills/rails-serialization-globalid-engineering/SKILL.md")
    %w[serialization serializable_hash as_json to_json GlobalID SignedGlobalID GlobalID::Locator to_global_id to_signed_global_id to_sgid Active Job arguments custom serializer deserialization].each { |t| expect(s.fetch("triggers")).to include(t) }
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.grep(%r{^patterns/rails/}).each { |p| expect(rails).to include(p) }
    expect(m.fetch("evaluations").fetch("rails-serialization-globalid-engineering").fetch("paths")).to include("evals/rails/serialization-globalid-contract.yml")
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_4fe600, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_4fe600,
                "skills/rails-serialization-globalid-engineering/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_4fe600, "bin/validate"), encoding: "UTF-8")

    expect(routing).to include("Rails Serialization and Global IDs engineering")
    expect(routing).to include("rails-serialization-globalid-engineering")
    expect(change_contract).to include("Rails serialization/Global ID changes")
    expect(change_contract).to include("Signed Global ID")
    expect(validator).to include("rails_serialization_globalid_system_test.rb")
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(
                         File.join(ROOT_4fe600,
                                   "evals/rails/serialization-globalid-contract.yml"), encoding: "UTF-8"
                       ))

    expect(e.fetch("skills")).to include("rails-serialization-globalid-engineering")
    expect(e.fetch("patterns")).to include("globalid-identity-contract")
    expect(e.fetch("patterns")).to include("custom-activejob-serializer-contract")
    expect(e.fetch("checks").last).to eq("scope_control")
  end

  it "skill contract" do
    s = File.read(File.join(ROOT_4fe600, "skills/rails-serialization-globalid-engineering/SKILL.md"),
                  encoding: "UTF-8")

    [
      "Serialization boundary", "ActiveModel serialization", "JSON representation",
      "Nested serialization and performance", "Sensitive data serialization",
      "Payload versioning and compatibility", "Global ID identity contract",
      "Signed Global IDs", "Global ID resolution and authorization",
      "Active Job arguments and serializers", "Deserialization failures", "Testing strategy"
    ].each { |x| expect(s).to include(x) }
    expect(s).to include("Signature integrity is not authorization.")
  end
end
