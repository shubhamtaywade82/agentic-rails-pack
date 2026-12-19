# frozen_string_literal: true

require "yaml"

RSpec.describe "ProductionRuntimeSystem" do
  ROOT_41ce12 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-production-runtime/SKILL.md
    patterns/rails/puma-capacity.md
    patterns/rails/graceful-shutdown.md
    patterns/rails/zero-downtime-release.md
    patterns/rails/runtime-config-contract.md
    patterns/rails/release-migration-gate.md
    data/production-runtime/tools.yml
    evals/runtime/puma-capacity.yml
    evals/runtime/graceful-shutdown.yml
    evals/runtime/zero-downtime-release.yml
    evals/runtime/config-contract.yml
    evals/runtime/migration-gate.yml
    benchmarks/production-runtime/fixtures.yml
    benchmarks/production-runtime/campaign.yml
    scripts/verify_production_runtime_eval.rb
  ].freeze

  def read_skill(name)
    File.read(File.join(ROOT_41ce12, "skills", name, "SKILL.md"), encoding: "UTF-8")
  end

  def assert_tokens(text, tokens)
    missing = tokens.reject { |tok| text.include?(tok) }
    expect(missing).to be_empty, "missing tokens: #{missing.join(', ')}"
  end

  it "all runtime artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_41ce12, relative))).to be true
    end
  end

  it "runtime evaluations reference registered skills and patterns" do
    manifest = YAML.safe_load_file(File.join(ROOT_41ce12, "skill-manifest.yml"))
    registered_skills = manifest.fetch("skills").keys

    Dir[File.join(ROOT_41ce12, "evals/runtime/*.yml")].each do |file|
      evaluation = YAML.safe_load_file(file)

      evaluation.fetch("skills").each { |skill| expect(registered_skills).to include(skill) }
    end
  end

  it "rails8 runtime and local ci defaults" do
    runtime = read_skill("rails-production-runtime")

    assert_tokens(runtime, %w[ContinuousIntegration bin/ci Kamal Thruster SQLite PostgreSQL])
  end

  it "rails8 solid trilogy defaults" do
    jobs = read_skill("rails-active-job")
    caching = read_skill("rails-caching")
    cable = read_skill("rails-action-cable")

    assert_tokens(jobs, ["enqueue_after_transaction_commit = true", "Solid Queue",
                         "ActiveJob::Continuable", "Rails 7.1"])
    assert_tokens(caching, ["Solid Cache", "Redis"])
    assert_tokens(cable, ["Solid Cable", "Redis"])
  end
end
