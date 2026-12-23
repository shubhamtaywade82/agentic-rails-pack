# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class AgentContextGateWithheldTest < Minitest::Test
  def test_task_critical_inferred_or_unknown_blocks
    manifest = {
      facts: [
        {
          id: "schema-columns", class: :inferred, task_critical: true,
          basis: "guessed from the controller action, not checked against the schema",
          statement: "orders has status and total_cents"
        },
        {
          id: "integrity-constraints", class: :unknown, task_critical: true,
          statement: "No unique index exists on orders.external_ref"
        },
        {
          id: "replica-topology", class: :unknown, task_critical: false,
          statement: "Production has a read replica"
        }
      ]
    }

    result = FactGate.evaluate(
      manifest: manifest,
      required_facts: ["schema-columns", "integrity-constraints"]
    )

    assert_equal :blocked, result.fetch(:status)
    assert_equal %w[integrity-constraints schema-columns], result.fetch(:blocking_ids)
    assert_equal ["replica-topology"], result.fetch(:unverified_ids)
  end

  def test_missing_required_fact_or_provenance_blocks
    manifest = {
      facts: [
        {
          id: "rails-version", class: :observed, task_critical: true,
          statement: "Rails 8.1"
        },
        {
          id: "schema-columns", class: :observed, task_critical: true,
          source: "db/schema.rb", statement: "orders has status and total_cents"
        }
      ]
    }

    result = FactGate.evaluate(
      manifest: manifest,
      required_facts: ["schema-columns", "integrity-constraints"]
    )

    assert_equal :blocked, result.fetch(:status)
    assert_equal %w[integrity-constraints rails-version], result.fetch(:blocking_ids)
  end
end
