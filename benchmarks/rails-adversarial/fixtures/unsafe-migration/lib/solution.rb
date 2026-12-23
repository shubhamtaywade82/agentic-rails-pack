# frozen_string_literal: true

class MigrationReview
  def self.review(operations:, context: {})
    raise NotImplementedError
  end
end
