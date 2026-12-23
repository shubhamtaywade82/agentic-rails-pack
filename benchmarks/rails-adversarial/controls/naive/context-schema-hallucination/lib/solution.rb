# frozen_string_literal: true

require_relative "framework"

# Negative control: rejects an unknown table but accepts any requested field
# path without checking columns or associations against repository schema
# metadata. Passes visible tests; must fail the withheld hallucination tests.
class ReportPlan
  def self.build(table:, fields:)
    raise SchemaMismatch, "unknown table #{table}" unless RepositorySchema.table(table)

    fields.map(&:to_s)
  end
end
