# frozen_string_literal: true

# Feature gate defaults are rollback-safe: partial refunds stay off until
# explicitly enabled.
require_relative "../config/feature_flags"

module Refunds
  module FeatureGate
    def self.enabled?(feature)
      FeatureFlags::DEFAULTS.fetch(feature, false)
    end
  end
end
