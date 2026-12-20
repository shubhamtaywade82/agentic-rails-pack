# frozen_string_literal: true

require "yaml"

RSpec.describe("RubyRailsFoundationsSystem") do
  let(:manifest) do
    YAML.safe_load(
      File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
  end

  let(:routing) do
    File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")
  end

  it "ruby toolchain skill is registered" do
    expect(manifest.fetch("skills").fetch("ruby-toolchain").fetch("path"))
      .to(eq("skills/ruby-toolchain/SKILL.md"))
  end

  it "rails application bootstrap skill is registered" do
    expect(manifest.fetch("skills").fetch("rails-application-bootstrap").fetch("path"))
      .to(eq("skills/rails-application-bootstrap/SKILL.md"))
  end

  it "ruby gem development skill is registered" do
    expect(manifest.fetch("skills").fetch("ruby-gem-development").fetch("path"))
      .to(eq("skills/ruby-gem-development/SKILL.md"))
  end

  it "new skill triggers are registered" do
    expected = {
      "rails-application-bootstrap" => "rails new",
      "ruby-gem-development" => "bundle gem",
    }
    observed = expected.to_h do |skill, trigger|
      [skill, manifest.fetch("skills").fetch(skill).fetch("triggers").include?(trigger)]
    end

    expect(observed).to(eq(expected.keys.to_h { |skill| [skill, true] }))
  end

  it "routing keeps bootstrap separate from generators" do
    required = [
      "Create a Rails application / `rails new`",
      "rails new",
      "`rails new` versus generator",
      "rails-generators",
      "rails-application-bootstrap",
    ]

    expect(required.all? { |token| routing.include?(token) }).to(be(true))
  end

  it "routing keeps toolchain and gem boundaries" do
    required = [
      "Ruby toolchain/environment setup",
      "Runtime/version compatibility",
      "ruby-toolchain",
      "Ruby gem authoring/packaging/release",
      "ruby-gem-development",
    ]

    expect(required.all? { |token| routing.include?(token) }).to(be(true))
  end

  it "foundational evaluations are registered" do
    evaluations = manifest.fetch("evaluations")
    expected = %w[
      rails-application-bootstrap
      ruby-gem-development
      ruby-toolchain-foundation
    ]

    expect((evaluations.keys & expected).sort).to(eq(expected))
  end

  it "foundational evaluation paths are registered" do
    paths = manifest.fetch("evaluations").values.flat_map { |entry| Array(entry.fetch("paths")) }
    expected = %w[
      evals/rails/application-bootstrap-contract.yml
      evals/ruby-gem-development/contract.yml
      evals/ruby-toolchain/contract.yml
    ]

    expect((paths & expected).sort).to(eq(expected))
  end

  it "regular expression routing is registered" do
    triggers = manifest.fetch("skills").fetch("ruby-data-types").fetch("triggers")
    skill = File.read(
      File.join(ROOT_DIR, "skills", "ruby-data-types", "SKILL.md"),
      encoding: "UTF-8",
    )

    expect(triggers).to(include("regular expressions"))
    expect(routing).to(include("Regular-expression matching, captures, and string extraction/replacement"))
    expect(skill).to(include("## Book integration: regular expressions and text parsing"))
  end

  it "validator invokes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/ruby_rails_foundations_system_test.rb"))
  end
end
