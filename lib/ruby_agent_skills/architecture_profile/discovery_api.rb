# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def discover_api(root, signals, warnings)
      controllers = Dir.glob(File.join(root, "app/controllers/api/**/*.rb"))
      routes_path = File.join(root, "config/routes.rb")
      route_api = route_api_configured?(routes_path)
      openapi_paths = openapi_files(root)
      webhook_paths = webhook_files(root)
      evidence = {
        "controllers" => controllers,
        "route_api" => route_api,
        "openapi_paths" => openapi_paths,
        "webhook_paths" => webhook_paths,
        "signed_webhook" => signed_webhook?(webhook_paths),
      }
      add_api_signals(root, signals, warnings, evidence)
      {
        "entrypoint" => controllers.any? || route_api,
        "openapi" => openapi_paths.any?,
        "signed_webhook" => evidence["signed_webhook"],
      }
    end

    def route_api_configured?(routes_path)
      return false unless File.file?(routes_path)

      content = File.read(routes_path, encoding: "UTF-8")
      content.match?(/\\bnamespace\\s+:api\\b|\\bscope\\s+:api\\b/)
    end

    def signed_webhook?(paths)
      paths.any? do |path|
        content = File.read(path, encoding: "UTF-8")
        content.match?(/signature|\bHMAC\b|verify.*payload|verify.*webhook/i)
      end
    end

    def openapi_files(root)
      names = %w[openapi.yml openapi.yaml openapi.json swagger.yml swagger.yaml swagger.json
                 docs/openapi.yml docs/openapi.yaml docs/openapi.json
                 docs/api/openapi.yml docs/api/openapi.yaml docs/api/openapi.json]
      names.select { |path| File.file?(File.join(root, path)) }
    end

    def webhook_files(root)
      paths = Dir.glob(File.join(root, "app/controllers/**/*webhook*.rb"))
      paths.concat(Dir.glob(File.join(root, "app/controllers/webhooks/**/*.rb")))
      paths.uniq
    end

    def add_api_signals(root, signals, warnings, evidence)
      add_api_entrypoint_signal(root, signals, evidence)
      add_openapi_signal(signals, evidence["openapi_paths"])
      add_webhook_signal(root, signals, evidence)
      add_api_warnings(warnings, evidence)
    end

    def add_api_entrypoint_signal(root, signals, evidence)
      return unless evidence["controllers"].any? || evidence["route_api"]

      paths = evidence["controllers"].any? ? relative_paths(root, evidence["controllers"]) : ["config/routes.rb"]
      signals << signal(
        "api_entrypoint", "medium", paths,
        "API route/controller evidence does not prove external consumer obligations."
      )
    end

    def add_openapi_signal(signals, paths)
      return if paths.empty?

      signals << signal("openapi_contract", "medium", paths, "An OpenAPI/Swagger contract artifact exists.")
    end

    def add_webhook_signal(root, signals, evidence)
      return unless evidence["signed_webhook"]

      paths = relative_paths(root, evidence["webhook_paths"])
      signals << signal("signed_webhook_handler", "high", paths,
                        "A webhook controller verifies a signature or payload.")
    end

    def add_api_warnings(warnings, evidence)
      has_entrypoint = evidence["controllers"].any? || evidence["route_api"]
      return unless has_entrypoint

      message = if evidence["openapi_paths"].any?
                  "API/integration overlay is a candidate; confirm that the API has supported external consumers."
                else
                  "API routes alone do not prove an external API/integration platform."
                end
      warnings << message
    end
  end
end
