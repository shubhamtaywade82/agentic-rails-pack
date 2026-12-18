# frozen_string_literal: true

module Reports
  class Engine < ::Rails::Engine
    isolate_namespace Reports
  end

  class Railtie < ::Rails::Railtie
    railtie_name :reports_railtie
  end
end

class ReportsEngine
  def self.isolate_namespace
    Reports::Engine.isolated? ? "Reports" : nil
  end

  def self.mount_path
    "/reports"
  end

  def self.configuration
    { default_role: "viewer" }
  end
end

class ReportsRailtie
  def initialize(host_config = {})
    @host_config = host_config
  end

  def initialize_hook
    Reports::Railtie.railtie_name == "reports_railtie" ? :configured : :unconfigured
  end

  def generator_output
    ["reports:migrate"]
  end

  def gemspec_contract
    { required_ruby: ">= 3.3", required_rails: ">= 8.0" }
  end
end

class DummyHostApp
  attr_reader :mounted

  def initialize
    @mounted = false
  end

  def mount(engine:)
    @mounted = engine.mount_path
  end
end
