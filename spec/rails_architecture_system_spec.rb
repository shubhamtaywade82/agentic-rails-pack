# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsArchitectureSystem" do
  ROOT_35cd9b = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-architecture/SKILL.md
    patterns/rails/request-flow.md
    patterns/rails/dependency-direction-contract.md
    patterns/rails/controller-service-authorization-composition.md
    patterns/rails/policy-object-boundary.md
    patterns/rails/the-rails-way.md
  ].freeze

  THE_RAILS_WAY_DECISION_STEPS = [
    "Follow the convention",
    "Assign responsibilities correctly",
    "Protect correctness and security",
    "Verify behavior",
    "Deviate deliberately"
  ].freeze

  THE_RAILS_WAY_ANTI_PATTERN_ANCHORS = [
    "custom repository layer around every Active Record model",
    "generic service classes for all business logic",
    "Writing SQL strings for ordinary CRUD",
    "Putting every rule in controllers",
    "Using callbacks to orchestrate the entire business process",
    "Relying exclusively on Rails validations for data integrity",
    "Building large abstractions before understanding the requirements",
    "Ignoring query performance because Active Record generates SQL"
  ].freeze

  it "all rails architecture artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_35cd9b, relative))).to be true
    end
  end

  it "the rails way pattern keeps decision hierarchy" do
    pattern = File.read(File.join(ROOT_35cd9b, "patterns/rails/the-rails-way.md"),
                        encoding: "UTF-8")

    THE_RAILS_WAY_DECISION_STEPS.each do |step|
      expect(pattern).to include(step)
    end
  end

  it "the rails way pattern keeps anti pattern table" do
    pattern = File.read(File.join(ROOT_35cd9b, "patterns/rails/the-rails-way.md"),
                        encoding: "UTF-8")

    THE_RAILS_WAY_ANTI_PATTERN_ANCHORS.each do |anchor|
      expect(pattern).to include(anchor)
    end
  end

  it "the rails way pattern is registered in manifest" do
    manifest = YAML.safe_load_file(File.join(ROOT_35cd9b, "skill-manifest.yml"))
    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    expect(rails_patterns).to include("patterns/rails/the-rails-way.md")
  end

  it "rails architecture skill references the rails way pattern" do
    skill = File.read(File.join(ROOT_35cd9b, "skills/rails-architecture/SKILL.md"),
                      encoding: "UTF-8")

    expect(skill).to include("`the-rails-way`")
  end
end
