# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def discover(root)
      root_app = rails_app_root?(root)
      nested_apps = nested_rails_app_roots(root)
      signals = []
      warnings = []
      add_root_signals(root, root_app, nested_apps, signals)
      packaging = discover_packaging(root, signals)
      archspec = discover_archspec(root, signals)
      engines = discover_engines(root, signals)
      api = discover_api(root, signals, warnings)
      {
        "rails_application" => root_app,
        "rails_repository" => root_app || nested_apps.any?,
        "nested_rails_applications" => nested_apps.map { |path| relative_path(root, path) },
        "signals" => signals,
        "warnings" => warnings,
        "package_count" => packaging,
        "architecture_kind" => archspec["kind"],
        "layered_constraints" => archspec["layered"],
        "isolated_engine_count" => engines,
        "api_entrypoint" => api["entrypoint"],
        "openapi_present" => api["openapi"],
        "signed_webhook_handler" => api["signed_webhook"],
      }
    end

    def add_root_signals(root, root_app, nested_apps, signals)
      if root_app
        signals << signal("rails_application_root", "high", %w[Gemfile config/application.rb],
                          "A Rails application root is present.")
      elsif nested_apps.any?
        paths = nested_apps.map { |path| relative_path(root, path) }
        signals << signal("nested_rails_applications", "high", paths,
                          "Rails applications exist below the repository root.")
      end
      return if nested_apps.empty?
      paths = nested_apps.map { |path| relative_path(root, path) }
      signals << signal("multiple_deployable_rails_apps", "medium", paths,
                        "Multiple Rails application roots need explicit relationship confirmation.")
    end

    def discover_packaging(root, signals)
      packwerk = %w[packwerk.yml packwerk.yaml].find { |name| File.file?(File.join(root, name)) }
      package_paths = Dir.glob(File.join(root, "{packages,packs}/**/package.yml"), File::FNM_EXTGLOB)
      if packwerk && package_paths.length >= 2
        paths = [packwerk] + relative_paths(root, package_paths)
        signals << signal("packwerk_packages", "high", paths,
                          "Packwerk and multiple package manifests declare domain boundaries.")
      elsif packwerk || package_paths.any?
        paths = [packwerk, *relative_paths(root, package_paths)].compact
        signals << signal("partial_package_boundary", "medium", paths,
                          "Package evidence exists but is insufficient to confirm a modular monolith.")
      end
      packwerk && package_paths.length >= 2 ? package_paths.length : 0
    end
  end
end
