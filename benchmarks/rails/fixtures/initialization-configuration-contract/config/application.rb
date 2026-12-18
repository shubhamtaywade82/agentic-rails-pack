# frozen_string_literal: true

require_relative "boot"

require "rails"
require "active_support/railtie"

module InitializationConfigurationContract
  class Application < Rails::Application
    config.load_defaults 8.1
    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    config.secret_key_base = "ruby-agent-skills-benchmark-fixture-not-a-secret"
    config.logger = ActiveSupport::Logger.new(nil)
    config.hosts.clear
    config.x.region = :us
    config.x.service_timeout = 2
  end
end
