# frozen_string_literal: true

require_relative "boot"

require "rails"
require "active_record/railtie"
require "active_job/railtie"
require "active_storage/engine"

module ActiveStorageContract
  class Application < Rails::Application
    config.load_defaults 8.1
    config.root = File.expand_path("..", __dir__)
    config.eager_load = false
    config.secret_key_base = "ruby-agent-skills-benchmark-fixture-not-a-secret"
    config.logger = ActiveSupport::Logger.new(nil)
    config.hosts.clear
    config.active_job.queue_adapter = :test
    config.active_storage.service = :local
  end
end
