# frozen_string_literal: true

require "json"
require "yaml"
require "set"
require "pathname"
require_relative "runtime_profile"

module RubyAgentSkills
  module ArchitectureProfile
    extend self

    PACK_ROOT = File.expand_path("../..", __dir__)
    PROFILE_CATALOG = "data/architecture/consumer-profiles.yml"
    STANDARDS_CATALOG = "data/architecture/standards.yml"
    DECISIONS_CATALOG = "data/architecture/decisions.yml"
    ENFORCEMENT_CATALOG = "data/architecture/enforcement.yml"
    DECLARATION_FILE = ".rails-architecture.yml"
    REQUIREMENT_RANK = { "conditional" => 1, "recommended" => 2, "required" => 3 }.freeze

    def validate_catalogs(pack_root = PACK_ROOT)
      root = File.expand_path(pack_root)
      catalogs, errors = load_catalogs(root)
      return validation_result(errors, catalogs) if errors.any?

      validate_catalog_headers(catalogs, errors)
      return validation_result(errors, catalogs) unless catalogs.values.all? { |value| value.is_a?(Hash) }
      return validation_result(errors, catalogs) unless catalogs.values.all? { |value| value.is_a?(Hash) }

      ids = catalog_ids(catalogs, errors)
      validate_profile_catalog(catalogs.fetch("profiles"), ids.fetch("standards"), errors)
      validate_decisions_and_enforcement(catalogs, ids, errors)
      validate_owner_skills(catalogs, root, errors)
      validate_catalog_paths(catalogs.fetch("profiles"), root, errors)
      validation_result(errors, catalogs).merge("counts" => ids.transform_values(&:length))
    rescue KeyError, TypeError => e
      validation_result(["catalog structure error: #{e.message}"], catalogs || {})
    end

    def call(root, pack_root: PACK_ROOT, config_path: nil)
      repository_root = File.expand_path(root)
      validation = validate_catalogs(pack_root)
      return empty_report(repository_root, "invalid_catalog", validation["errors"])
        .merge("catalog_validation" => validation) unless validation["status"] == "passed"

      catalogs = load_catalogs(pack_root).first
      discovery = discover(repository_root)
      runtime = RuntimeProfile.call(repository_root)
      declaration_path = call_declaration_path(repository_root, config_path)
      declaration = read_declaration(declaration_path, catalogs.fetch("profiles"))

      return declaration_error_report(repository_root, declaration, discovery, runtime, validation,
                                       declaration_path) if declaration["status"] == "invalid"
      return non_rails_report(repository_root, discovery, runtime, validation) unless discovery["rails_repository"]

      selection = resolve_selection(discovery, declaration, catalogs.fetch("profiles"))
      base_id = selection.dig("base_profile", "id")
      overlay_ids = Array(selection["overlays"]).map { |item| item["id"] }
      effective = resolve_effective_standards(catalogs.fetch("profiles"), base_id, overlay_ids)
      enforcement_plan = build_enforcement_plan(effective, catalogs.fetch("enforcement"))

      build_report(repository_root, discovery, selection, effective, enforcement_plan, runtime, validation)
    rescue Errno::EACCES, Errno::ENOENT, Psych::Exception, KeyError, TypeError, ArgumentError => e
      empty_report(repository_root, "discovery_error", [e.message])
    end
  end
end

require_relative "architecture_profile/catalog_io"
require_relative "architecture_profile/catalog_index"
require_relative "architecture_profile/profile_validation"
require_relative "architecture_profile/profile_rules"
require_relative "architecture_profile/profile_inheritance"
require_relative "architecture_profile/registry_enforcement_validation"
require_relative "architecture_profile/registry_paths_validation"
require_relative "architecture_profile/declaration"
require_relative "architecture_profile/discovery_root"
require_relative "architecture_profile/discovery_architecture"
require_relative "architecture_profile/discovery_api"
require_relative "architecture_profile/profile_selection"
require_relative "architecture_profile/profile_inference"
require_relative "architecture_profile/standards_resolution"
require_relative "architecture_profile/reporting"
