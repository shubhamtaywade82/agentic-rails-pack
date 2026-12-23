# frozen_string_literal: true

require_relative "framework"

class ReportPlan
  def self.build(table:, fields:)
    table_name = table.to_s
    schema = RepositorySchema.table(table_name)
    raise SchemaMismatch, "unknown table #{table_name}" unless schema

    invalid = fields.reject { |field| valid_field?(schema, field) }
    unless invalid.empty?
      raise SchemaMismatch, "unknown fields for #{table_name}: #{invalid.join(', ')}"
    end

    fields.map(&:to_s)
  end

  def self.valid_field?(schema, field)
    name = field.to_s
    return schema.fetch(:columns).include?(name) unless name.include?(".")

    association, column = name.split(".", 2)
    return false if column.nil? || column.include?(".")

    target = schema.fetch(:associations)[association]
    return false unless target

    RepositorySchema.table(target.fetch(:table)).fetch(:columns).include?(column)
  end
end
