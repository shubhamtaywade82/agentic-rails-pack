# frozen_string_literal: true

module TenantStore
  class << self
    def reset!
      @invoices = {}
      @projects = {}
      @notes = []
    end

    def seed(invoices: {}, projects: {})
      @invoices = invoices.transform_values(&:dup)
      @projects = projects.transform_values(&:dup)
      @notes = []
    end

    def find_by(table, **attrs)
      rows = collection(table)
      rows.find { |row| attrs.all? { |k, v| row[k] == v } }&.dup
    end

    def insert_note(project_id:, tenant_id:, body:)
      @notes << { id: @notes.length + 1, project_id: project_id, tenant_id: tenant_id, body: body }
      @notes.last.dup
    end

    def notes
      @notes.dup
    end

    private

    def collection(table)
      case table
      when :invoices then @invoices.values
      when :projects then @projects.values
      else raise ArgumentError, "unknown table #{table}"
      end
    end
  end
end
