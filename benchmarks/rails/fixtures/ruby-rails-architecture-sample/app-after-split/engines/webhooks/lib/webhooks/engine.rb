module Webhooks
  class Engine < ::Rails::Engine
    isolate_namespace Webhooks
    config.generators.api_only = true
  end
end
