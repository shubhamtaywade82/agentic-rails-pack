# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsOperationalTasksMaintenanceSystem") do
  let(:required_paths) do
    %w[
      skills/rails-operational-tasks-maintenance/SKILL.md
      patterns/rails/operational-task-boundary.md
      patterns/rails/task-namespace-contract.md
      patterns/rails/environment-gate-contract.md
      patterns/rails/operational-dry-run-contract.md
      patterns/rails/idempotent-maintenance-contract.md
      patterns/rails/batch-checkpoint-contract.md
      patterns/rails/maintenance-lock-contract.md
      patterns/rails/mutation-invariant-contract.md
      patterns/rails/partial-failure-contract.md
      patterns/rails/operational-observability-contract.md
      patterns/rails/scheduled-maintenance-overlap-contract.md
      patterns/rails/data-repair-verification-contract.md
      patterns/rails/production-runbook-command-contract.md
      evals/rails/operational-tasks-maintenance-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each { |p| expect(File.file?(File.join(ROOT_DIR, p))).to(be(true)) }
  end

  it "manifest registration" do
    m = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    s = m.fetch("skills").fetch("rails-operational-tasks-maintenance")

    expect(s.fetch("path")).to(eq("skills/rails-operational-tasks-maintenance/SKILL.md"))
    %w[Rake task lib/tasks bin/rails runner maintenance cleanup backfill repair reconciliation
       dry-run idempotent checkpoint lock runbook].each do |t|
      expect(s.fetch("triggers")).to(include(t))
    end
    rails = m.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
    eval_paths = m.fetch("evaluations")
                  .fetch("rails-operational-tasks-maintenance").fetch("paths")
    expect(eval_paths).to(include("evals/rails/operational-tasks-maintenance-contract.yml"))
  end

  it "router agents validator" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR,
                "skills/rails-operational-tasks-maintenance/SKILL.md"), encoding: "UTF-8"
    )
    validator = File.read(File.join(ROOT_DIR, "bin/validate"), encoding: "UTF-8")

    expect(routing).to(include("Rails Operational Tasks and Maintenance engineering"))
    expect(routing).to(include("rails-operational-tasks-maintenance"))
    expect(change_contract).to(include("Rails operational task/maintenance changes"))
    expect(change_contract).to(include("environment gates"))
    expect(validator).to(include("rails_operational_tasks_maintenance_system_test.rb"))
  end

  it "evaluation contract" do
    e = YAML.safe_load(File.read(
                         File.join(ROOT_DIR,
                                   "evals/rails/operational-tasks-maintenance-contract.yml"),
                         encoding: "UTF-8",
                       ))

    expect(e.fetch("skills")).to(include("rails-operational-tasks-maintenance"))
    expect(e.fetch("patterns")).to(include("idempotent-maintenance-contract"))
    expect(e.fetch("patterns")).to(include("production-runbook-command-contract"))
    expect(e.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill contract" do
    s = File.read(File.join(ROOT_DIR, "skills/rails-operational-tasks-maintenance/SKILL.md"),
                  encoding: "UTF-8")

    [
      "Task ownership and naming", "Preconditions and environment gates",
      "Idempotency and resumability",
      "Transactions and batch boundaries", "Concurrency and locking", "Mutation safety",
      "Dry run and operator feedback", "Failure handling and recovery",
      "Scheduling and recurring operations",
      "Data repair and backfills", "Testing strategy"
    ].each { |x| expect(s).to(include(x)) }
    expect(s).to(include(
                   "Prefer a task or runner workflow that can be inspected, tested, and rerun safely",
                 ))
  end
end
