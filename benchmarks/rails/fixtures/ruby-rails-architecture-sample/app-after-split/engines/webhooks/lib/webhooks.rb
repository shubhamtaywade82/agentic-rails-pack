require "webhooks/version"
require "webhooks/engine"

# The engine's whole public surface: two settings the host application gives it.
module Webhooks
  # Provider name => signing secret.
  mattr_accessor :secrets, default: {}

  # A class name, not a class: nothing is loaded at boot, and reloading keeps working.
  mattr_accessor :handler

  def self.handler_class = handler.constantize
end
