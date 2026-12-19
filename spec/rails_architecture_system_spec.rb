# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsArchitectureSystem") do
  let(:required_paths) do
    %w[
      skills/rails-architecture/SKILL.md
      patterns/rails/request-flow.md
      patterns/rails/dependency-direction-contract.md
      patterns/rails/controller-service-authorization-composition.md
      patterns/rails/policy-object-boundary.md
      patterns/rails/the-rails-way.md
    ]
  end

  let(:decision_steps) do
    [
      "Follow the convention",
      "Assign responsibilities correctly",
      "Protect correctness and security",
      "Verify behavior",
      "Deviate deliberately",
    ]
  end

  let(:anti_pattern_anchors) do
    [
      "custom repository layer around every Active Record model",
      "generic service classes for all business logic",
      "Writing SQL strings for ordinary CRUD",
      "Putting every rule in controllers",
      "Using callbacks to orchestrate the entire business process",
      "Relying exclusively on Rails validations for data integrity",
      "Building large abstractions before understanding the requirements",
      "Ignoring query performance because Active Record generates SQL",
    ]
  end

  it "all rails architecture artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "the rails way pattern keeps decision hierarchy" do
    pattern = File.read(File.join(ROOT_DIR, "patterns/rails/the-rails-way.md"),
                        encoding: "UTF-8")

    decision_steps.each do |step|
      expect(pattern).to(include(step))
    end
  end

  it "the rails way pattern keeps anti pattern table" do
    pattern = File.read(File.join(ROOT_DIR, "patterns/rails/the-rails-way.md"),
                        encoding: "UTF-8")

    anti_pattern_anchors.each do |anchor|
      expect(pattern).to(include(anchor))
    end
  end

  it "the rails way pattern is registered in manifest" do
    manifest = YAML.safe_load_file(File.join(ROOT_DIR, "skill-manifest.yml"))
    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    expect(rails_patterns).to(include("patterns/rails/the-rails-way.md"))
  end

  it "rails architecture skill references the rails way pattern" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-architecture/SKILL.md"),
                      encoding: "UTF-8")

    expect(skill).to(include("`the-rails-way`"))
  end
end
