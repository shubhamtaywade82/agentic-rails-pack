# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def discover(root)
      root_app, nested_apps = discover_application_roots(root)
      signals = []
      warnings = []
      add_root_signals(root, root_app, nested_apps, signals)
      evidence = discover_repository_boundaries(root, signals, warnings)
      repository_discovery_report(root, root_app, nested_apps, signals, warnings, evidence)
    end

    def discover_application_roots(root)
      [rails_app_root?(root), nested_rails_app_roots(root)]
    end

    def discover_repository_boundaries(root, signals, warnings)
      {
        "package_count" => discover_packaging(root, signals),
        "archspec" => discover_archspec(root, signals),
        "engine_count" => discover_engines(root, signals),
        "api" => discover_api(root, signals, warnings),
      }
    end

    def repository_discovery_report(root, root_app, nested_apps, signals, warnings, evidence)
      archspec = evidence.fetch("archspec")
      api = evidence.fetch("api")
      {
        "rails_application" => root_app,
        "rails_repository" => root_app || nested_apps.any?,
        "nested_rails_applications" => nested_apps.map { |path| relative_path(root, path) },
        "signals" => signals,
        "warnings" => warnings,
        "package_count" => evidence.fetch("package_count"),
        "architecture_kind" => archspec["kind"],
        "layered_constraints" => archspec["layered"],
        "isolated_engine_count" => evidence.fetch("engine_count"),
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
      packwerk = packwerk_config(root)
      package_paths = package_manifest_paths(root)
      add_packaging_signals(root, signals, packwerk, package_paths)
      return 0 unless confirmed_package_boundary?(packwerk, package_paths)

      package_paths.length
    end

    def confirmed_package_boundary?(packwerk, package_paths)
      packwerk && package_paths.length >= 2
    end

    def packwerk_config(root)
      %w[packwerk.yml packwerk.yaml].find do |name|
        File.file?(File.join(root, name))
      end
    end

    def package_manifest_paths(root)
      Dir.glob(File.join(root, "{packages,packs}/**/package.yml"), File::FNM_EXTGLOB)
    end

    def add_packaging_signals(root, signals, packwerk, package_paths)
      if packwerk && package_paths.length >= 2
        paths = [packwerk] + relative_paths(root, package_paths)
        signals << signal("packwerk_packages", "high", paths,
                          "Packwerk and multiple package manifests declare domain boundaries.")
      elsif packwerk || package_paths.any?
        paths = [packwerk, *relative_paths(root, package_paths)].compact
        signals << signal("partial_package_boundary", "medium", paths,
                          "Package evidence exists but is insufficient to confirm a modular monolith.")
      end
    end
  end
end
