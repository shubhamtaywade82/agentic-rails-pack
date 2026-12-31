module Webhooks
  class Event < ApplicationRecord
    # One row for each provider and id. A redelivery adds nothing.
    def self.receive!(provider:, external_id:, payload:)
      event = create_or_find_by!(provider:, external_id:) { |record| record.payload = payload }
      ProcessEventJob.perform_later(event.id) unless event.processed_at
      event
    end
  end
end
