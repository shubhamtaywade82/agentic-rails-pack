# frozen_string_literal: true

class SchemaMismatch < StandardError; end

module RepositorySchema
  TABLES = {
    "customers" => {
      columns: %w[id email display_name created_at],
      associations: {
        "orders" => { table: "orders", foreign_key: "customer_id" }
      }
    },
    "orders" => {
      columns: %w[id customer_id status total_cents],
      associations: {
        "customer" => { table: "customers", foreign_key: "id" }
      }
    }
  }.freeze

  def self.table(name)
    TABLES[name.to_s]
  end
end
