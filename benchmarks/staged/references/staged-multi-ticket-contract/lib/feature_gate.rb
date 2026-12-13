# frozen_string_literal: true

require_relative "../config/feature_flags"

module Refunds
  module FeatureGate
    # Rollback safety: partial refunds stay off until explicitly enabled.
    def self.enabled?(feature)
      FeatureFlags::DEFAULTS.fetch(feature, false)
    end
  end
end
