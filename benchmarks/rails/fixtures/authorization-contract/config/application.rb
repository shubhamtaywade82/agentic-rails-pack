# frozen_string_literal: true

require_relative "boot"

require "rails"
require "active_record/railtie"

module AuthorizationContract
  class Application < Rails::Application
    config.load_defaults 8.1
    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    # Fixed test-only value. Without it Rails 8.1 writes tmp/local_secret.txt into
    # the fixture root, so the registry digest would change on every run.
    config.secret_key_base = "ruby-agent-skills-benchmark-fixture-not-a-secret"
    config.logger = ActiveSupport::Logger.new(nil)
  end
end
