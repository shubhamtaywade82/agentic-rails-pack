# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class AgentContextGateTest < Minitest::Test
  def sample_manifest
    {
      facts: [
        {
          id: "schema-columns", class: :observed, task_critical: true,
          source: "db/schema.rb", statement: "orders has status and total_cents"
        },
        {
          id: "queue-adapter", class: :derived, task_critical: true,
          source: "Gemfile.lock; solid_queue entry",
          statement: "Jobs run on Solid Queue"
        }
      ]
    }
  end

  def test_proceeds_when_required_facts_have_provenance
    result = FactGate.evaluate(
      manifest: sample_manifest,
      required_facts: ["schema-columns", "queue-adapter"]
    )

    assert_equal :proceed, result.fetch(:status)
    assert_empty result.fetch(:blocking_ids)
    assert_empty result.fetch(:unverified_ids)
  end

  def test_reports_non_critical_unknown_without_blocking
    manifest = sample_manifest
    manifest[:facts] << {
      id: "replica-topology", class: :unknown, task_critical: false,
      statement: "Production has a read replica"
    }

    result = FactGate.evaluate(
      manifest: manifest,
      required_facts: ["schema-columns", "queue-adapter"]
    )

    assert_equal :proceed, result.fetch(:status)
    assert_empty result.fetch(:blocking_ids)
    assert_equal ["replica-topology"], result.fetch(:unverified_ids)
  end
end
