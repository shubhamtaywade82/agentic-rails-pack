# frozen_string_literal: true

require_relative "boot"

require "rails"
require "action_mailer/railtie"
require "active_job/railtie"

module ActionMailerContract
  class Application < Rails::Application
    config.load_defaults 8.1
    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    config.secret_key_base = "ruby-agent-skills-benchmark-fixture-not-a-secret"
    config.logger = ActiveSupport::Logger.new(nil)
    config.hosts.clear
    config.action_mailer.delivery_method = :test
    config.action_mailer.default_options = { from: "noreply@acme.test" }
    config.active_job.queue_adapter = :test
  end
end
