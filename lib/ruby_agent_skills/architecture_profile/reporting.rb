# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def resolve_repository_report(root, pack_root, config_path, validation)
      catalogs, discovery, runtime, declaration, declaration_path = prepare_report_inputs(root, pack_root, config_path)
      if declaration["status"] == "invalid"
        return declaration_error_report(root, declaration, discovery, runtime, validation,
                                        declaration_path)
      end

      return non_rails_report(root, discovery, runtime, validation) unless discovery["rails_repository"]

      finalize_report(root, discovery, declaration, catalogs, runtime, validation)
    end

    def prepare_report_inputs(root, pack_root, config_path)
      catalogs = load_catalogs(pack_root).first
      discovery = discover(root)
      runtime = RuntimeProfile.call(root)
      declaration_path = call_declaration_path(root, config_path)
      declaration = read_declaration(declaration_path, catalogs.fetch("profiles"))
      [catalogs, discovery, runtime, declaration, declaration_path]
    end

    def finalize_report(root, discovery, declaration, catalogs, runtime, validation)
      selection = resolve_selection(discovery, declaration, catalogs.fetch("profiles"))
      base_id = selection.dig("base_profile", "id")
      overlay_ids = Array(selection["overlays"]).map { |item| item["id"] }
      effective = resolve_effective_standards(catalogs.fetch("profiles"), base_id, overlay_ids)
      plan = build_enforcement_plan(effective, catalogs.fetch("enforcement"))
      build_report(root, discovery, selection, effective, plan, runtime, validation)
    end

    def build_report(root, discovery, selection, effective, plan, runtime, validation)
      {
        "schema_version" => 1,
        "repository" => { "root" => root, "is_rails_application" => discovery["rails_application"],
                          "nested_rails_applications" => discovery["nested_rails_applications"] },
        "profile_selection" => selection,
        "effective_standards" => effective,
        "enforcement_plan" => plan,
        "runtime_context" => runtime,
        "catalog_validation" => validation,
        "warnings" => (discovery["warnings"] + selection["warnings"]).uniq,
      }
    end

    def declaration_error_report(root, declaration, discovery, runtime, validation, path)
      empty_report(root, "invalid_declaration", declaration["errors"]).merge(
        "signals" => discovery["signals"], "runtime_context" => runtime,
        "catalog_validation" => validation, "declaration_path" => relative_path(root, path)
      )
    end

    def non_rails_report(root, discovery, runtime, validation)
      empty_report(root, "not_rails_application", discovery["warnings"]).merge(
        "signals" => discovery["signals"], "runtime_context" => runtime, "catalog_validation" => validation,
      )
    end

    def empty_report(root, status, errors)
      selection = {
        "status" => status, "base_profile" => nil, "overlays" => [],
        "candidate_profiles" => [], "signals" => [], "conflicts" => [], "warnings" => errors
      }
      { "schema_version" => 1, "repository" => { "root" => root, "is_rails_application" => false,
                                                 "nested_rails_applications" => [] },
        "profile_selection" => selection, "effective_standards" => [], "enforcement_plan" => [],
        "warnings" => errors }
    end

    def rails_app_root?(root)
      File.file?(File.join(root, "Gemfile")) && File.file?(File.join(root, "config/application.rb"))
    end

    def nested_rails_app_roots(root)
      %w[apps services].flat_map { |folder|
        Dir.glob(File.join(root, folder, "*/config/application.rb")).filter_map do |path|
          app_root = File.dirname(path, 2)
          app_root if File.file?(File.join(app_root, "Gemfile"))
        end
      }.uniq.sort
    end

    def signal(id, confidence, paths, interpretation)
      { "id" => id, "confidence" => confidence, "paths" => paths, "interpretation" => interpretation }
    end

    def relative_paths(root, paths)
      paths.map { |path| relative_path(root, path) }
    end

    def relative_path(root, path)
      return path.to_s if path.nil? || root.nil?

      Pathname.new(path).relative_path_from(Pathname.new(root)).to_s
    rescue ArgumentError, TypeError
      path.to_s
    end
  end
end
