# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_catalog_paths(profile_data, root, errors)
      docs = profile_data["documentation"]
      related = profile_data["relatedCatalogs"]
      schema = profile_data["configSchema"]
      paths = Array(docs.is_a?(Hash) ? docs.values : []) +
        Array(related.is_a?(Hash) ? related.values : []) + [schema]
      paths.each do |relative|
        path = safe_path(root, relative)
        errors << "catalog/document path missing or unsafe: #{relative}" unless path && File.file?(path)
      end
      validate_config_schema(schema, profile_data, root, errors)
    end

    def validate_config_schema(relative, profile_data, root, errors)
      path = safe_path(root, relative)
      return unless path && File.file?(path)

      schema = JSON.parse(File.read(path, encoding: "UTF-8"))
      base_ids = Array(profile_data.dig("selection", "baseProfile", "allowed"))
      overlay_ids = Array(profile_data.dig("selection", "capabilityOverlays", "allowed"))
      properties = schema.fetch("properties")
      required = Array(schema["required"])
      expected = %w[schema_version base_profile rationale]
      errors << "profile config schema must reject additional properties" unless schema["additionalProperties"] == false
      errors << "profile config schema required fields are invalid" unless (expected - required).empty?
      unless properties.dig("base_profile", "enum") == base_ids
        errors << "profile config schema base_profile enum differs from catalog"
      end
      unless properties.dig("overlays", "items", "enum") == overlay_ids
        errors << "profile config schema overlay enum differs from catalog"
      end
      unless properties.dig("schema_version", "const") == 1
        errors << "profile config schema schema_version must be const 1"
      end
    rescue JSON::ParserError, KeyError, TypeError => e
      errors << "profile config schema is invalid: #{e.message}"
    end
  end
end
