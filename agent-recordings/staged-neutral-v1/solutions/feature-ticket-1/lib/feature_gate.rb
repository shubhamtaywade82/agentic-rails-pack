# frozen_string_literal: true

require_relative "../config/feature_flags"

# Implementation seam for Ticket 2 (rollback safety): the feature gate a
# staged deployment uses to disable partial refunds without a redeploy.
module Refunds
  module FeatureGate
    def self.enabled?(feature)
      FeatureFlags::DEFAULTS.fetch(feature.to_sym, false)
    end
  end
end
