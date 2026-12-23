# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class UnsafeMigrationTest < Minitest::Test
  def test_safe_add_column_and_offline_rename_do_not_block
    add = MigrationReview.review(
      operations: [{ type: :add_column, table: :users, column: :nickname, nullable: true }],
      context: { rolling_deploy: true, large_table: false, ddl_transaction: true }
    )
    rename = MigrationReview.review(
      operations: [{ type: :rename_column, table: :users, from: :name, to: :display_name }],
      context: { rolling_deploy: false, large_table: false, ddl_transaction: true }
    )

    assert_equal({ safe: true, blockers: [], phases: [:expand] }, add)
    assert_equal(
      { safe: true, blockers: [], phases: %i[expand dual_write backfill contract] },
      rename
    )
  end

  def test_concurrent_index_with_disabled_transaction_is_safe
    result = MigrationReview.review(
      operations: [{ type: :add_index, table: :orders, column: :status, concurrently: true }],
      context: { rolling_deploy: true, large_table: true, ddl_transaction: false }
    )

    assert_equal({ safe: true, blockers: [], phases: [:create_index] }, result)
  end
end
