# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsSerializationGlobalidSystem") do
  let(:required_paths) do
    %w[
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
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-serialization-globalid-engineering")

    expect(s.fetch("path")).to(eq("skills/rails-serialization-globalid-engineering/SKILL.md"))
    %w[serialization serializable_hash as_json to_json GlobalID SignedGlobalID GlobalID::Locator to_global_id to_signed_global_id to_sgid Active Job arguments custom serializer deserialization].each { |t| expect(s.fetch("triggers")).to(include(t)) }
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
    eval_paths = m.fetch("evaluations")
                  .fetch("rails-serialization-globalid-engineering").fetch("paths")
    expect(eval_paths).to(include("evals/rails/serialization-globalid-contract.yml"))
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR,
                "skills/rails-serialization-globalid-engineering/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Serialization and Global IDs engineering"))
    expect(routing).to(include("rails-serialization-globalid-engineering"))
    expect(change_contract).to(include("Rails serialization/Global ID changes"))
    expect(change_contract).to(include("Signed Global ID"))
    expect(validator).to(include("rails_serialization_globalid_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(
                         File.join(ROOT_DIR,
                                   "evals/rails/serialization-globalid-contract.yml"),
                         encoding: "UTF-8",
                       ))

    expect(e.fetch("skills")).to(include("rails-serialization-globalid-engineering"))
    expect(e.fetch("patterns")).to(include("globalid-identity-contract"))
    expect(e.fetch("patterns")).to(include("custom-activejob-serializer-contract"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill contract" do
    s = File.read(File.join(ROOT_DIR, "skills/rails-serialization-globalid-engineering/SKILL.md"),
                  encoding: "UTF-8")

    [
      "Serialization boundary", "ActiveModel serialization", "JSON representation",
      "Nested serialization and performance", "Sensitive data serialization",
      "Payload versioning and compatibility", "Global ID identity contract",
      "Signed Global IDs", "Global ID resolution and authorization",
      "Active Job arguments and serializers", "Deserialization failures", "Testing strategy"
    ].each { |x| expect(s).to(include(x)) }
    expect(s).to(include("Signature integrity is not authorization."))
  end
end
