# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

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
        "catalog_validation" => validation, "declaration_path" => relative_path(root, path),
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
        "candidate_profiles" => [], "signals" => [], "conflicts" => [], "warnings" => errors,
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
      %w[apps services].flat_map do |folder|
        Dir.glob(File.join(root, folder, "*/config/application.rb")).filter_map do |path|
          app_root = File.dirname(File.dirname(path))
          app_root if File.file?(File.join(app_root, "Gemfile"))
        end
      end.uniq.sort
    end

    def signal(id, confidence, paths, interpretation)
      { "id" => id, "confidence" => confidence, "paths" => paths, "interpretation" => interpretation }
    end

    def relative_paths(root, paths)
      paths.map { |path| relative_path(root, path) }
    end

    def relative_path(root, path)
      Pathname.new(path).relative_path_from(Pathname.new(root)).to_s
    rescue ArgumentError
      path
    end
  end
  end
end
