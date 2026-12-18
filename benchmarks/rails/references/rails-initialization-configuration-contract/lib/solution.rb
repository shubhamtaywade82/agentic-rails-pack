# frozen_string_literal: true

class AppConfig
  attr_reader :region

  def initialize(env:, env_value: nil)
    default_region = env == :production ? Rails.configuration.x.region : :test
    @region = env_value || default_region
  end
end

class Initializer
  def initialize(config:)
    @config = config
  end

  def boot(required:)
    raise "missing required configuration" if required.nil?

    { phase: :boot, region: @config.region }
  end

  def reload(state:)
    duplicated = nil
    ActiveSupport::Reloader.wrap do
      duplicated = state.dup
    end
    duplicated
  end

  def external_dependency(timeout:)
    { timeout: timeout || Rails.configuration.x.service_timeout, ready: true }
  end
end

class BootContract
  def initialize(config:)
    @initializer = Initializer.new(config: config)
  end

  def start(required:)
    @initializer.boot(required: required)
  end
end
