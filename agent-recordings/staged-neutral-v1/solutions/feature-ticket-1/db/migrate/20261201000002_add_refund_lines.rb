# frozen_string_literal: true

# Ticket 1 seam: the refund_lines migration. A reversible down is a
# production-readiness gate: the migration ships with a rollback path.
module Refunds
  module Migrations
    class AddRefundLines
      def self.up
        "ALTER TABLE refunds ADD COLUMN line_data TEXT"
      end

      def self.down
        "ALTER TABLE refunds DROP COLUMN line_data"
      end
    end
  end
end
