# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_catalog_paths(profile_data, root, errors)
      paths = catalog_document_paths(profile_data)
      paths.each { |relative| validate_catalog_document_path(relative, root, errors) }
      validate_config_schema(profile_data["configSchema"], profile_data, root, errors)
    end

    def catalog_document_paths(profile_data)
      docs = profile_data["documentation"]
      related = profile_data["relatedCatalogs"]
      doc_paths = docs.is_a?(Hash) ? docs.values : []
      related_paths = related.is_a?(Hash) ? related.values : []
      doc_paths + related_paths + [profile_data["configSchema"]]
    end

    def validate_catalog_document_path(relative, root, errors)
      path = safe_path(root, relative)
      return if path && File.file?(path)

      errors << "catalog/document path missing or unsafe: #{relative}"
    end

    def validate_config_schema(relative, profile_data, root, errors)
      path = safe_path(root, relative)
      return unless path && File.file?(path)

      schema = read_config_schema(path, errors)
      return unless schema

      validate_config_schema_fields(schema, profile_data, errors)
    end

    def read_config_schema(path, errors)
      schema = JSON.parse(File.read(path, encoding: "UTF-8"))
      return schema if schema.is_a?(Hash)

      errors << "profile config schema must be a mapping"
      nil
    rescue JSON::ParserError => e
      errors << "profile config schema is invalid: #{e.message}"
      nil
    end

    def validate_config_schema_fields(schema, profile_data, errors)
      properties = schema["properties"]
      unless properties.is_a?(Hash)
        errors << "profile config schema properties must be a mapping"
        return
      end

      validate_config_schema_shape(schema, properties, errors)
      validate_config_schema_profile_ids(profile_data, properties, errors)
    end

    def validate_config_schema_shape(schema, properties, errors)
      errors << "profile config schema must reject additional properties" unless schema["additionalProperties"] == false
      required = Array(schema["required"])
      expected = %w[schema_version base_profile rationale]
      errors << "profile config schema required fields are invalid" unless (expected - required).empty?
      errors << "profile config schema schema_version must be const 1" unless properties.dig("schema_version",
                                                                                             "const") == 1
    end

    def validate_config_schema_profile_ids(profile_data, properties, errors)
      selection = profile_data["selection"]
      base_ids = selection.dig("baseProfile", "allowed")
      overlay_ids = selection.dig("capabilityOverlays", "allowed")
      unless properties.dig("base_profile", "enum") == base_ids
        errors << "profile config schema base_profile enum differs from catalog"
      end
      return if properties.dig("overlays", "items", "enum") == overlay_ids

      errors << "profile config schema overlay enum differs from catalog"
    end
  end
end
