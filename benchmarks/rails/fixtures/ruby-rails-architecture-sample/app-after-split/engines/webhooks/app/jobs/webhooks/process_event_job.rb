module Webhooks
  class ProcessEventJob < ApplicationJob
    # The host's handler must be safe to run twice: a crash between the call
    # and the update runs it again.
    def perform(event_id)
      event = Event.find(event_id)
      return if event.processed_at

      Webhooks.handler_class.call(event)
      event.update!(processed_at: Time.current)
    end
  end
end
