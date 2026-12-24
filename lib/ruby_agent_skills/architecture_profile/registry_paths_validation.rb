# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_catalog_paths(profile_data, root, errors)
      catalog_reference_paths(profile_data).each do |relative|
        path = safe_path(root, relative)
        next if path && File.file?(path)

        errors << "catalog/document path missing or unsafe: #{relative}"
      end
      validate_config_schema(profile_data["configSchema"], profile_data, root, errors)
    end

    def catalog_reference_paths(profile_data)
      docs = profile_data["documentation"]
      related = profile_data["relatedCatalogs"]
      references = Array(docs.is_a?(Hash) ? docs.values : [])
      references.concat(Array(related.is_a?(Hash) ? related.values : []))
      references << profile_data["configSchema"]
    end

    def validate_config_schema(relative, profile_data, root, errors)
      schema = read_config_schema(relative, root, errors)
      return unless schema

      validate_schema_properties(schema, profile_data, errors)
    end

    def read_config_schema(relative, root, errors)
      path = safe_path(root, relative)
      return unless path && File.file?(path)

      JSON.parse(File.read(path, encoding: "UTF-8"))
    rescue JSON::ParserError, KeyError, TypeError => e
      errors << "profile config schema is invalid: #{e.message}"
      nil
    end

    def validate_schema_properties(schema, profile_data, errors)
      properties = schema["properties"]
      unless properties.is_a?(Hash)
        errors << "profile config schema properties must be a mapping"
        return
      end

      validate_schema_required_fields(schema, errors)
      validate_schema_profile_ids(properties, profile_data, errors)
      validate_schema_version(properties, errors)
    end

    def validate_schema_required_fields(schema, errors)
      expected = %w[schema_version base_profile rationale]
      required = Array(schema["required"])
      errors << "profile config schema must reject additional properties" unless schema["additionalProperties"] == false
      return if (expected - required).empty?

      errors << "profile config schema required fields are invalid"
    end

    def validate_schema_profile_ids(properties, profile_data, errors)
      selection = profile_data["selection"]
      return unless selection.is_a?(Hash)

      base_ids = Array(selection.dig("baseProfile", "allowed"))
      overlay_ids = Array(selection.dig("capabilityOverlays", "allowed"))
      unless properties.dig("base_profile", "enum") == base_ids
        errors << "profile config schema base_profile enum differs from catalog"
      end
      return if properties.dig("overlays", "items", "enum") == overlay_ids

      errors << "profile config schema overlay enum differs from catalog"
    end

    def validate_schema_version(properties, errors)
      return if properties.dig("schema_version", "const") == 1

      errors << "profile config schema schema_version must be const 1"
    end
  end
end
