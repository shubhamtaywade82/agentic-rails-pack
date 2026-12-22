# frozen_string_literal: true

class FactGate
  def self.evaluate(manifest:, required_facts: [])
    raise NotImplementedError
  end
end
