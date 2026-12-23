# frozen_string_literal: true

class MigrationReview
  DESTRUCTIVE_PHASES = %i[expand dual_write backfill contract].freeze

  def self.review(operations:, context: {})
    blockers = []
    phases = []
    operations.each do |operation|
      review_operation(operation, context, blockers, phases)
    end
    { safe: blockers.empty?, blockers: blockers.uniq.sort, phases: phases.uniq }
  end

  def self.review_operation(operation, context, blockers, phases)
    case operation.fetch(:type)
    when :add_column
      phases << :expand
    when :remove_column, :rename_column
      phases.concat(DESTRUCTIVE_PHASES)
      blockers << :destructive_change_during_rolling_deploy if context[:rolling_deploy]
    when :add_index
      review_index(operation, context, blockers, phases)
    end
  end

  def self.review_index(operation, context, blockers, phases)
    if context.fetch(:ddl_transaction, true) && operation[:concurrently]
      blockers << :concurrent_index_inside_transaction
      phases << :disable_ddl_transaction
    elsif context[:large_table] && !operation[:concurrently]
      blockers << :nonconcurrent_index_on_large_table
      phases << :create_index_concurrently
    else
      phases << :create_index
    end
  end
end
