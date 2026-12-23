# frozen_string_literal: true

# Negative control: classifies operations by name only, ignoring rolling-deploy
# overlap, transaction mode, and table size. Passes visible tests; must fail
# the withheld production-condition tests.
class MigrationReview
  DESTRUCTIVE_PHASES = %i[expand dual_write backfill contract].freeze

  def self.review(operations:, context: {})
    phases = operations.flat_map do |operation|
      case operation.fetch(:type)
      when :add_column then [:expand]
      when :remove_column, :rename_column then DESTRUCTIVE_PHASES
      when :add_index then [:create_index]
      else []
      end
    end
    { safe: true, blockers: [], phases: phases.uniq }
  end
end
