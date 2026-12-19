# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsPerformanceSystem" do
  ROOT_6fcfb3 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-performance/SKILL.md
    patterns/rails/n-plus-one-review.md
    patterns/rails/query-plan-evidence.md
    patterns/rails/connection-pool-capacity.md
    patterns/rails/cache-stampede-control.md
    evals/performance/performance-allocation-boundary.yml
    evals/performance/cache-key-boundary.yml
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_6fcfb3, relative))).to be true
    end
  end

  it "manifest registers the rails performance skill" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_6fcfb3, "skill-manifest.yml"),
                                        encoding: "UTF-8"))

    entry = manifest.fetch("skills").fetch("rails-performance")

    expect(entry.fetch("path")).to eq("skills/rails-performance/SKILL.md")
    expect(entry.fetch("triggers")).to include("Rails performance")
    expect(entry.fetch("triggers")).to include("N+1")
    expect(entry.fetch("triggers")).to include("connection pool")
  end

  it "existing performance evals cover the rails skill" do
    Dir[File.join(ROOT_6fcfb3, "evals/performance/*.yml")].each do |file|
      evaluation = YAML.safe_load(File.read(file, encoding: "UTF-8"))

      expect(evaluation.fetch("skills")).to include("rails-performance")
    end
  end

  it "manifest exposes all new patterns" do
    patterns = YAML.safe_load(File.read(File.join(ROOT_6fcfb3, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
                   .fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.grep(%r{\Apatterns/}).each do |relative|
      expect(patterns).to include(relative)
    end
  end
end
