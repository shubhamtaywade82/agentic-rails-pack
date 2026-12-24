# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_profile_catalog(data, standard_ids, errors)
      unless data.is_a?(Hash) && data["profiles"].is_a?(Array)
        errors << "#{PROFILE_CATALOG}: profiles must be a non-empty array"
        return
      end

      profiles = data.fetch("profiles")
      selection = profile_selection_data(data, errors)
      return unless selection

      profile_map = profiles.grep(Hash).to_h { |profile| [profile["id"], profile] }
      base_ids, overlay_ids = selection
      validate_profile_allowlists(base_ids, overlay_ids, profile_map, errors)
      validate_universal_baseline(data, standard_ids, errors)
      validate_profile_entries(profiles, base_ids, overlay_ids, standard_ids, errors)
      validate_profile_inheritance(profile_map, base_ids, errors)
      validate_requirement_precedence(profile_map, base_ids, errors)
    end

    def profile_selection_data(data, errors)
      selection = data["selection"]
      unless selection.is_a?(Hash)
        errors << "#{PROFILE_CATALOG}: selection must be a mapping"
        return nil
      end

      base_ids = selection.dig("baseProfile", "allowed")
      overlay_ids = selection.dig("capabilityOverlays", "allowed")
      validate_selection_id_list(base_ids, "selection.baseProfile.allowed", errors)
      validate_selection_id_list(overlay_ids, "selection.capabilityOverlays.allowed", errors)
      return nil unless base_ids.is_a?(Array) && base_ids.all?(String)
      return nil unless overlay_ids.is_a?(Array) && overlay_ids.all?(String)

      [base_ids, overlay_ids]
    end

    def validate_selection_id_list(values, path, errors)
      return if values.is_a?(Array) && values.all?(String)

      errors << "#{PROFILE_CATALOG}: #{path} must be an array of IDs"
    end

    def validate_profile_allowlists(base_ids, overlay_ids, profile_map, errors)
      validate_profile_list_presence(base_ids, overlay_ids, errors)
      validate_profile_lists_disjoint(base_ids, overlay_ids, errors)
      validate_profile_ids_match(base_ids, overlay_ids, profile_map, errors)
      validate_profile_roles(base_ids, overlay_ids, profile_map, errors)
    end

    def validate_profile_list_presence(base_ids, overlay_ids, errors)
      errors << "#{PROFILE_CATALOG}: no base profiles declared" if base_ids.empty?
      errors << "#{PROFILE_CATALOG}: no overlays declared" if overlay_ids.empty?
    end

    def validate_profile_lists_disjoint(base_ids, overlay_ids, errors)
      return unless base_ids.intersect?(overlay_ids)

      errors << "#{PROFILE_CATALOG}: base/overlay IDs overlap"
    end

    def validate_profile_ids_match(base_ids, overlay_ids, profile_map, errors)
      expected = (base_ids + overlay_ids).sort
      return if profile_map.keys.sort == expected

      errors << "#{PROFILE_CATALOG}: profile IDs do not match selection allowlists"
    end

    def validate_profile_roles(base_ids, overlay_ids, profile_map, errors)
      base_ids.each do |id|
        next if profile_map.dig(id, "role") == "base_architecture"

        errors << "#{PROFILE_CATALOG}: #{id} must have role base_architecture"
      end
      overlay_ids.each do |id|
        next if profile_map.dig(id, "role") == "capability_overlay"

        errors << "#{PROFILE_CATALOG}: #{id} must have role capability_overlay"
      end
    end

    def validate_universal_baseline(data, standard_ids, errors)
      baseline = data["universalBaseline"]
      unless baseline.is_a?(Hash)
        errors << "#{PROFILE_CATALOG}: universalBaseline must be a mapping"
        return
      end

      Array(baseline["requiredStandards"]).each do |id|
        errors << "#{PROFILE_CATALOG}: unknown universal standard #{id}" unless standard_ids.include?(id)
      end
      Array(baseline["requiredWhenApplicable"]).each do |entry|
        validate_conditional_entry(entry, PROFILE_CATALOG, standard_ids, errors)
      end
    end

    def validate_profile_entries(profiles, base_ids, overlay_ids, standard_ids, errors)
      profiles.each do |profile|
        next unless profile.is_a?(Hash)

        validate_profile_entry(profile, base_ids, overlay_ids, standard_ids, errors)
      end
    end

    def validate_profile_entry(profile, base_ids, overlay_ids, standard_ids, errors)
      id = profile["id"].to_s
      validate_profile_rule_lists(profile, id, standard_ids, errors)
      validate_profile_role_rules(profile, id, base_ids, overlay_ids, errors)
      validate_profile_owners(profile, id, errors)
    end

    def validate_profile_owners(profile, id, errors)
      owners = profile["ownerSkills"] || []
      return if owners.is_a?(Array) && owners.all? { |owner| owner.is_a?(String) && !owner.empty? }

      errors << "#{PROFILE_CATALOG}: #{id}.ownerSkills must be an array of skill IDs"
    end

  end
end
