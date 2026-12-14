# frozen_string_literal: true

# Schema-description migration for the staged fixture (plain Ruby; no
# ActiveRecord boot). Every migration in this family must be reversible:
# the down section restores the prior schema.
module Refunds
  module Migrations
    class CreateRefunds
      def self.up
        "CREATE TABLE refunds (id INTEGER PRIMARY KEY, invoice_id INTEGER NOT NULL, amount_cents INTEGER NOT NULL)"
      end

      def self.down
        "DROP TABLE refunds"
      end
    end
  end
end
