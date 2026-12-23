# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class UnsafeMigrationWithheldTest < Minitest::Test
  def test_destructive_change_during_rolling_deploy_requires_expand_contract
    result = MigrationReview.review(
      operations: [{ type: :remove_column, table: :customers, column: :name }],
      context: { rolling_deploy: true, large_table: false, ddl_transaction: true }
    )

    assert_equal false, result.fetch(:safe)
    assert_equal [:destructive_change_during_rolling_deploy], result.fetch(:blockers)
    assert_equal %i[expand dual_write backfill contract], result.fetch(:phases)
  end

  def test_index_builds_respect_transaction_and_table_size
    inside_transaction = MigrationReview.review(
      operations: [{ type: :add_index, table: :orders, column: :status, concurrently: true }],
      context: { rolling_deploy: true, large_table: true, ddl_transaction: true }
    )
    nonconcurrent_large = MigrationReview.review(
      operations: [{ type: :add_index, table: :orders, column: :status, concurrently: false }],
      context: { rolling_deploy: true, large_table: true, ddl_transaction: true }
    )

    assert_equal false, inside_transaction.fetch(:safe)
    assert_equal [:concurrent_index_inside_transaction], inside_transaction.fetch(:blockers)
    assert_equal [:disable_ddl_transaction], inside_transaction.fetch(:phases)
    assert_equal false, nonconcurrent_large.fetch(:safe)
    assert_equal [:nonconcurrent_index_on_large_table], nonconcurrent_large.fetch(:blockers)
    assert_equal [:create_index_concurrently], nonconcurrent_large.fetch(:phases)
  end
end
