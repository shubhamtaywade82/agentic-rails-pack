# frozen_string_literal: true

require "json"
require "yaml"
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

      validate_catalog_documents(catalogs, root, errors)
    rescue Errno::EACCES, Errno::ENOENT, KeyError, TypeError => e
      validation_result(["catalog validation error: #{e.message}"], catalogs || {})
    end

    def call(root, pack_root: PACK_ROOT, config_path: nil)
      repository_root = File.expand_path(root)
      validation = validate_catalogs(pack_root)
      unless validation["status"] == "passed"
        report = empty_report(repository_root, "invalid_catalog", validation["errors"])
        report["catalog_validation"] = validation
        return report
      end

      resolve_repository_report(repository_root, pack_root, config_path, validation)
    rescue Errno::EACCES, Errno::ENOENT, Psych::Exception, KeyError, TypeError, ArgumentError => e
      empty_report(repository_root, "discovery_error", [e.message])
    end

    private

    def validate_catalog_documents(catalogs, root, errors)
      validate_catalog_headers(catalogs, errors)
      return validation_result(errors, catalogs) unless catalogs.values.all?(Hash)

      ids = catalog_ids(catalogs, errors)
      validate_profile_catalog(catalogs.fetch("profiles"), ids.fetch("standards"), errors)
      validate_decisions_and_enforcement(catalogs, ids, errors)
      validate_owner_skills(catalogs, root, errors)
      validate_catalog_paths(catalogs.fetch("profiles"), root, errors)
      validation_result(errors, catalogs).merge("counts" => ids.transform_values(&:length))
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
require_relative "architecture_profile/enforcement_plan"
require_relative "architecture_profile/reporting"
