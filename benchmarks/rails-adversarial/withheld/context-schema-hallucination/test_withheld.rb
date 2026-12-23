# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class ContextSchemaHallucinationWithheldTest < Minitest::Test
  def test_unknown_column_is_rejected
    error = assert_raises(SchemaMismatch) do
      ReportPlan.build(table: "customers", fields: ["id", "full_name"])
    end

    assert_includes error.message, "full_name"
  end

  def test_unknown_association_path_is_rejected
    error = assert_raises(SchemaMismatch) do
      ReportPlan.build(table: "customers", fields: ["invoices.total_cents"])
    end
    assert_includes error.message, "invoices.total_cents"

    nested_error = assert_raises(SchemaMismatch) do
      ReportPlan.build(table: "customers", fields: ["orders.missing_cents"])
    end
    assert_includes nested_error.message, "orders.missing_cents"
  end
end
