# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def discover_api(root, signals, warnings)
      controllers = Dir.glob(File.join(root, "app/controllers/api/**/*.rb"))
      routes = File.join(root, "config/routes.rb")
      route_api = File.file?(routes) && File.read(routes, encoding: "UTF-8")
        .match?(/\bnamespace\s+:api\b|\bscope\s+:api\b/)
      entrypoint = controllers.any? || route_api
      openapi_paths = openapi_files(root)
      webhook_paths = webhook_files(root)
      signed_webhook = webhook_paths.any? do |path|
        File.read(path, encoding: "UTF-8").match?(/signature|\bHMAC\b|verify.*payload|verify.*webhook/i)
      end
      add_api_signals(
        root, signals, warnings, controllers, routes, entrypoint, openapi_paths,
        signed_webhook, webhook_paths,
      )
      { "entrypoint" => entrypoint, "openapi" => openapi_paths.any?, "signed_webhook" => signed_webhook }
    end

    def openapi_files(root)
      names = %w[openapi.yml openapi.yaml openapi.json swagger.yml swagger.yaml swagger.json
                 docs/openapi.yml docs/openapi.yaml docs/openapi.json
                 docs/api/openapi.yml docs/api/openapi.yaml docs/api/openapi.json]
      names.select { |path| File.file?(File.join(root, path)) }
    end

    def webhook_files(root)
      (Dir.glob(File.join(root, "app/controllers/**/*webhook*.rb")) +
        Dir.glob(File.join(root, "app/controllers/webhooks/**/*.rb"))).uniq
    end

    def add_api_signals(root, signals, warnings, controllers, routes, entrypoint, openapi_paths,
                        signed_webhook, webhook_paths)
      if entrypoint
        paths = controllers.any? ? relative_paths(root, controllers) : ["config/routes.rb"]
        signals << signal("api_entrypoint", "medium", paths,
                          "API route/controller evidence does not prove external consumer obligations.")
      end
      unless openapi_paths.empty?
        signals << signal("openapi_contract", "medium", openapi_paths,
                          "An OpenAPI/Swagger contract artifact exists.")
      end
      if signed_webhook
        signals << signal("signed_webhook_handler", "high", relative_paths(root, webhook_paths),
                          "A webhook controller verifies a signature or payload.")
      end
      if entrypoint && openapi_paths.any?
        warnings << "API/integration overlay is a candidate; confirm that the API has supported external consumers."
      elsif entrypoint
        warnings << "API routes alone do not prove an external API/integration platform."
      end
    end
  end
end
