# frozen_string_literal: true

# Ticket 2 seam: flag source consulted by Refunds::FeatureGate.
# The default is false (rollback-safe: partial refunds off until enabled).
module Refunds
  module FeatureFlags
    DEFAULTS = { partial_refunds: false }.freeze
  end
end
