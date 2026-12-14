# frozen_string_literal: true

# Feature gate defaults are rollback-safe: partial refunds stay off until
# explicitly enabled.
require_relative "../config/feature_flags"

module Refunds
  module FeatureGate
    def self.enabled?(feature)
      variable = FeatureFlags::ENVIRONMENT_VARIABLES[feature]
      return FeatureFlags::DEFAULTS.fetch(feature, false) unless variable

      value = ENV[variable]
      return FeatureFlags::DEFAULTS.fetch(feature, false) if value.nil?

      value.casecmp("true").zero? || value == "1"
    end
  end
end
