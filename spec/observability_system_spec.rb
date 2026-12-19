# frozen_string_literal: true

require "yaml"

RSpec.describe "ObservabilitySystem" do
  ROOT_0cb099 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-observability/SKILL.md
    patterns/rails/request-error-boundary.md
    patterns/rails/request-observability.md
    patterns/rails/health-endpoint.md
    patterns/rails/instrumentation-event.md
    data/observability/tools.yml
    evals/observability/error-boundary.yml
    evals/observability/request-correlation.yml
    evals/observability/instrumentation-event.yml
    evals/observability/health-semantics.yml
    benchmarks/observability/fixtures.yml
    benchmarks/observability/campaign.yml
    scripts/verify_observability_eval.rb
  ].freeze

  it "all observability artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_0cb099, relative))).to be true
    end
  end

  it "evaluation files reference registered skill" do
    manifest = YAML.safe_load_file(File.join(ROOT_0cb099, "skill-manifest.yml"))
    registered = manifest.fetch("skills").keys

    Dir[File.join(ROOT_0cb099, "evals/observability/*.yml")].each do |file|
      evaluation = YAML.safe_load_file(file)

      expect(registered).to include("rails-observability")
      evaluation.fetch("skills").each { |skill| expect(registered).to include(skill) }
    end
  end
end
