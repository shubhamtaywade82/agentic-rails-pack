# frozen_string_literal: true

require "yaml"

RSpec.describe("ObservabilitySystem") do
  let(:required_paths) do
    %w[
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
    ]
  end

  it "all observability artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "evaluation files reference registered skill" do
    manifest = YAML.safe_load_file(File.join(ROOT_DIR, "skill-manifest.yml"))
    registered = manifest.fetch("skills").keys

    Dir[File.join(ROOT_DIR, "evals/observability/*.yml")].each do |file|
      evaluation = YAML.safe_load_file(file)

      expect(registered).to(include("rails-observability"))
      evaluation.fetch("skills").each { |skill| expect(registered).to(include(skill)) }
    end
  end
end
