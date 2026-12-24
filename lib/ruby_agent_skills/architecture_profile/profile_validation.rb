# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_profile_catalog(data, standard_ids, errors)
      profiles = profile_entries(data, errors)
      return unless profiles

      base_ids, overlay_ids = profile_selection_allowlists(data, errors)
      validate_profile_allowlists(base_ids, overlay_ids, profiles, errors)
      validate_universal_baseline(data, standard_ids, errors)
      validate_profile_entries(profiles, base_ids, overlay_ids, standard_ids, errors)
      profile_map = profiles.grep(Hash).to_h { |profile| [profile["id"], profile] }
      validate_profile_inheritance(profile_map, base_ids, errors)
      validate_requirement_precedence(profile_map, base_ids, errors)
    end

    def profile_entries(data, errors)
      return data["profiles"] if data.is_a?(Hash) && data["profiles"].is_a?(Array)

      errors << "#{PROFILE_CATALOG}: profiles must be an array"
      nil
    end

    def profile_selection_allowlists(data, errors)
      selection = data["selection"]
      unless selection.is_a?(Hash)
        errors << "#{PROFILE_CATALOG}: selection must be a mapping"
        return [[], []]
      end

      base_ids = selection.dig("baseProfile", "allowed")
      overlay_ids = selection.dig("capabilityOverlays", "allowed")
      [valid_profile_ids(base_ids, "baseProfile", errors),
       valid_profile_ids(overlay_ids, "capabilityOverlays", errors)]
    end

    def valid_profile_ids(value, key, errors)
      return value if value.is_a?(Array) && value.all?(String)

      errors << "#{PROFILE_CATALOG}: selection.#{key}.allowed must be an array of IDs"
      []
    end

    def validate_profile_allowlists(base_ids, overlay_ids, profiles, errors)
      profile_map = profiles.grep(Hash).to_h { |profile| [profile["id"], profile] }
      validate_profile_id_sets(base_ids, overlay_ids, profile_map, errors)
      validate_profile_roles(base_ids, overlay_ids, profile_map, errors)
    end

    def validate_profile_id_sets(base_ids, overlay_ids, profile_map, errors)
      errors << "#{PROFILE_CATALOG}: no base profiles declared" if base_ids.empty?
      errors << "#{PROFILE_CATALOG}: no overlays declared" if overlay_ids.empty?
      errors << "#{PROFILE_CATALOG}: base/overlay IDs overlap" if base_ids.intersect?(overlay_ids)
      expected = (base_ids + overlay_ids).sort
      return if profile_map.keys.sort == expected

      errors << "#{PROFILE_CATALOG}: profile IDs do not match selection allowlists"
    end

    def validate_profile_roles(base_ids, overlay_ids, profile_map, errors)
      base_ids.each do |id|
        validate_profile_role(profile_map, id, "base_architecture", errors)
      end
      overlay_ids.each do |id|
        validate_profile_role(profile_map, id, "capability_overlay", errors)
      end
    end

    def validate_profile_role(profile_map, id, role, errors)
      return if profile_map.dig(id, "role") == role

      errors << "#{PROFILE_CATALOG}: #{id} must have role #{role}"
    end

    def validate_universal_baseline(data, standard_ids, errors)
      baseline = data["universalBaseline"]
      unless baseline.is_a?(Hash)
        errors << "#{PROFILE_CATALOG}: universalBaseline must be a mapping"
        return
      end

      validate_universal_standard_list(baseline, "requiredStandards", standard_ids, errors)
      validate_universal_conditional_list(baseline, standard_ids, errors)
    end

    def validate_universal_standard_list(baseline, key, standard_ids, errors)
      values = baseline.key?(key) ? baseline[key] : []
      unless values.is_a?(Array) && values.all?(String)
        errors << "#{PROFILE_CATALOG}: universalBaseline.#{key} must be an array of standard IDs"
        return
      end

      values.each do |id|
        errors << "#{PROFILE_CATALOG}: unknown universal standard #{id}" unless standard_ids.include?(id)
      end
    end

    def validate_universal_conditional_list(baseline, standard_ids, errors)
      entries = baseline.key?("requiredWhenApplicable") ? baseline["requiredWhenApplicable"] : []
      unless entries.is_a?(Array)
        errors << "#{PROFILE_CATALOG}: universalBaseline.requiredWhenApplicable must be an array"
        return
      end

      entries.each { |entry| validate_conditional_entry(entry, PROFILE_CATALOG, standard_ids, errors) }
    end

    def validate_profile_entries(profiles, base_ids, overlay_ids, standard_ids, errors)
      profiles.grep(Hash).each do |profile|
        id = profile["id"].to_s
        validate_profile_rule_lists(profile, id, standard_ids, errors)
        validate_profile_role_rules(profile, id, base_ids, overlay_ids, errors)
        validate_profile_owners(profile, id, errors)
      end
    end

    def validate_profile_owners(profile, id, errors)
      owners = profile.key?("ownerSkills") ? profile["ownerSkills"] : []
      return if owners.is_a?(Array) && owners.all?(String) && owners.none?(&:empty?)

      errors << "#{PROFILE_CATALOG}: #{id}.ownerSkills must be an array of skill IDs"
    end
  end
end
