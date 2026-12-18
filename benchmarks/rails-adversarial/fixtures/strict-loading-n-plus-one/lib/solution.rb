# frozen_string_literal: true

require_relative "framework"

class OrderSummarySerializer
  def self.render(_relation)
    raise NotImplementedError
  end
end
