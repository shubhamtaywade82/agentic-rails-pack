# frozen_string_literal: true

require_relative "boot"

require "rails"
require "action_controller/railtie"

module RackMiddlewareContract
  class Application < Rails::Application
    config.load_defaults 8.1
    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    config.secret_key_base = "ruby-agent-skills-benchmark-fixture-not-a-secret"
    config.logger = ActiveSupport::Logger.new(nil)
    config.hosts.clear

    routes.append do
      get "/ping" => "rack_pings#show"
    end
  end
end
