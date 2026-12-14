# frozen_string_literal: true

# Runtime overrides make this flag reversible without redeploying.
module Refunds
  module FeatureFlags
    DEFAULTS = { partial_refunds: false }.freeze

    ENVIRONMENT_VARIABLES = { partial_refunds: "PARTIAL_REFUNDS_ENABLED" }.freeze
  end
end
