require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"

Bundler.require(*Rails.groups)

module Slots
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])
    config.api_only = true

    # Each folder in packs/*/app (models, jobs, public, ...) is an autoload root, like app/models.
    Dir[root.join("packs/*/app/*")].each do |folder|
      config.autoload_paths << folder
      config.eager_load_paths << folder
    end

    # schema.rb cannot hold row-level security policies. structure.sql can.
    config.active_record.schema_format = :sql
  end
end
