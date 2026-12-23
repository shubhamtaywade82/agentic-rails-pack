# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class ContextSchemaHallucinationTest < Minitest::Test
  def test_builds_valid_columns_and_association_paths
    assert_equal ["id", "email"], ReportPlan.build(table: "customers", fields: ["id", "email"])
    assert_equal(
      ["orders.total_cents", "orders.status"],
      ReportPlan.build(table: "customers", fields: ["orders.total_cents", "orders.status"])
    )
  end

  def test_rejects_unknown_table
    error = assert_raises(SchemaMismatch) do
      ReportPlan.build(table: "invoices", fields: ["id"])
    end

    assert_includes error.message, "invoices"
  end
end
