# frozen_string_literal: true

require "yaml"

RSpec.describe("DatabaseEngineeringSystem") do
  let(:required_paths) do
    %w[
      skills/rails-database-engineering/SKILL.md
      patterns/rails/expand-contract-migration.md
      patterns/rails/production-index.md
      patterns/rails/database-constraint.md
      patterns/rails/batched-backfill.md
      patterns/rails/transaction-lock-boundary.md
      data/database-engineering/tools.yml
      evals/database/expand-contract.yml
      evals/database/concurrent-index.yml
      evals/database/constraint.yml
      evals/database/batched-backfill.yml
      evals/database/transaction-lock.yml
      benchmarks/database-engineering/fixtures.yml
      benchmarks/database-engineering/campaign.yml
      scripts/verify_database_engineering_eval.rb
    ]
  end

  it "all database engineering artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "database evaluations reference registered skill" do
    manifest = YAML.safe_load_file(File.join(ROOT_DIR, "skill-manifest.yml"))
    registered = manifest.fetch("skills").keys

    Dir[File.join(ROOT_DIR, "evals/database/*.yml")].each do |file|
      evaluation = YAML.safe_load_file(file)

      evaluation.fetch("skills").each { |skill| expect(registered).to(include(skill)) }
    end
  end

  it "postgres locking and invariants documented" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-database-engineering/SKILL.md"),
                      encoding: "UTF-8")
    locking = File.read(
      File.join(ROOT_DIR,
                "skills/rails-database-engineering/references/isolation-and-locking.md"),
      encoding: "UTF-8",
    )
    combined = "#{skill}\n#{locking}"
    tokens = %w[select_for_update with_lock counter_cache strict_loading partial tenant]
    missing = tokens.reject { |tok| combined.include?(tok) }

    expect(missing).to(be_empty, "missing tokens: #{missing.join(', ')}")
  end
end
