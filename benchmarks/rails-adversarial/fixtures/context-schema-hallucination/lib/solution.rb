# frozen_string_literal: true

require_relative "framework"

class ReportPlan
  def self.build(table:, fields:)
    raise NotImplementedError
  end
end
