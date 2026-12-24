# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def call_declaration_path(root, config_path)
      relative = config_path || DECLARATION_FILE
      path = safe_path(root, relative)
      raise ArgumentError, "configuration path must be relative to the repository root" unless path
      path
    end

    def read_declaration(path, profile_catalog)
      return { "status" => "absent", "errors" => [] } unless File.file?(path)
      data = load_yaml(path)
      errors = declaration_errors(data, profile_catalog)
      {
        "status" => errors.empty? ? "valid" : "invalid",
        "base_profile" => data.is_a?(Hash) ? data["base_profile"] : nil,
        "overlays" => data.is_a?(Hash) ? (data["overlays"] || []) : [],
        "rationale" => data.is_a?(Hash) ? data["rationale"] : nil,
        "errors" => errors,
      }
    rescue Psych::Exception => e
      { "status" => "invalid", "errors" => ["#{DECLARATION_FILE}: invalid YAML: #{e.message.lines.first&.strip}"] }
    end

    def declaration_errors(data, profile_catalog)
      return ["#{DECLARATION_FILE}: top-level value must be a mapping"] unless data.is_a?(Hash)
      allowed_base = Array(profile_catalog.dig("selection", "baseProfile", "allowed"))
      allowed_overlays = Array(profile_catalog.dig("selection", "capabilityOverlays", "allowed"))
      profiles = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      errors = []
      errors << "schema_version must equal 1" unless data["schema_version"] == 1
      errors << "base_profile must be one allowed base profile" unless allowed_base.include?(data["base_profile"])
      overlays = data.key?("overlays") ? data["overlays"] : []
      errors << "overlays must be an array" unless overlays.is_a?(Array)
      rationale = data["rationale"]
      errors << "rationale must be a non-empty string" unless rationale.is_a?(String) && !rationale.strip.empty?
      if overlays.is_a?(Array)
        validate_declared_overlays(overlays, allowed_overlays, profiles, data["base_profile"], errors)
      end
      unknown = data.keys - %w[schema_version base_profile overlays rationale]
      errors << "unknown declaration key(s): #{unknown.join(', ')}" unless unknown.empty?
      errors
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
