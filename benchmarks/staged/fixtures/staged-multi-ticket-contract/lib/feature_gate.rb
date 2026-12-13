# frozen_string_literal: true

# Implementation seam for Ticket 2 (rollback safety): the feature gate a
# staged deployment uses to disable partial refunds without a redeploy.
module Refunds
  module FeatureGate
    def self.enabled?(_feature)
      raise NotImplementedError, "ticket-2: implement the feature gate (flag source + default)"
    end
  end
end
