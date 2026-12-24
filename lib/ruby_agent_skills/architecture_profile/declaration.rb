# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def call_declaration_path(root, config_path)
      relative = config_path || DECLARATION_FILE
      path = safe_path(root, relative)
      raise(ArgumentError, "configuration path must be relative to the repository root") unless path

      path
    end

    def read_declaration(path, profile_catalog)
      return { "status" => "absent", "errors" => [] } unless File.file?(path)

      declaration_result(load_yaml(path), profile_catalog)
    rescue Psych::Exception => e
      invalid_declaration("invalid YAML: #{e.message.lines.first&.strip}")
    end

    def declaration_result(data, profile_catalog)
      errors = declaration_errors(data, profile_catalog)
      {
        "status" => errors.empty? ? "valid" : "invalid",
        "base_profile" => data.is_a?(Hash) ? data["base_profile"] : nil,
        "overlays" => data.is_a?(Hash) && data.key?("overlays") ? data["overlays"] : [],
        "rationale" => data.is_a?(Hash) ? data["rationale"] : nil,
        "errors" => errors,
      }
    end

    def invalid_declaration(reason)
      { "status" => "invalid", "errors" => ["#{DECLARATION_FILE}: #{reason}"] }
    end

    def declaration_errors(data, profile_catalog)
      return ["#{DECLARATION_FILE}: top-level value must be a mapping"] unless data.is_a?(Hash)

      profiles = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      errors = []
      validate_declaration_version(data, errors)
      validate_declaration_base(data, profile_catalog, errors)
      validate_declaration_rationale(data, errors)
      validate_declaration_overlays(data, profile_catalog, profiles, errors)
      validate_declaration_keys(data, errors)
      errors
    end

    def validate_declaration_version(data, errors)
      return if data["schema_version"] == 1

      errors << "schema_version must equal 1"
    end

    def validate_declaration_base(data, profile_catalog, errors)
      allowed = Array(profile_catalog.dig("selection", "baseProfile", "allowed"))
      return if allowed.include?(data["base_profile"])

      errors << "base_profile must be one allowed base profile"
    end

    def validate_declaration_rationale(data, errors)
      rationale = data["rationale"]
      return if rationale.is_a?(String) && !rationale.strip.empty?

      errors << "rationale must be a non-empty string"
    end

    def validate_declaration_overlays(data, profile_catalog, profiles, errors)
      overlays = data.key?("overlays") ? data["overlays"] : []
      unless overlays.is_a?(Array)
        errors << "overlays must be an array"
        return
      end

      allowed = Array(profile_catalog.dig("selection", "capabilityOverlays", "allowed"))
      validate_declared_overlays(overlays, allowed, profiles, data["base_profile"], errors)
    end

    def validate_declaration_keys(data, errors)
      unknown = data.keys - %w[schema_version base_profile overlays rationale]
      return if unknown.empty?

      errors << "unknown declaration key(s): #{unknown.join(', ')}"
    end

    def validate_declared_overlays(overlays, allowed, profiles, base, errors)
      errors << "duplicate overlays are not allowed" unless overlays.uniq == overlays
      overlays.each do |overlay|
        compatible = Array(profiles.dig(overlay, "composesWith")).include?(base)
        errors << "unknown or incompatible overlay #{overlay}" unless allowed.include?(overlay) && compatible
      end
    end

  end
end
