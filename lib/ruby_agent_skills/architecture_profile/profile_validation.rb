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
      profile_map = profiles.select { |profile| profile.is_a?(Hash) }
        .to_h { |profile| [profile["id"], profile] }
      selection = data["selection"]
      unless selection.is_a?(Hash)
        errors << "#{PROFILE_CATALOG}: selection must be a mapping"
        return
      end
      base_definition = selection["baseProfile"]
      overlay_definition = selection["capabilityOverlays"]
      base_ids = base_definition.is_a?(Hash) ? base_definition["allowed"] : nil
      overlay_ids = overlay_definition.is_a?(Hash) ? overlay_definition["allowed"] : nil
      unless base_definition.is_a?(Hash) && base_definition["cardinality"] == "exactly_one"
        errors << "#{PROFILE_CATALOG}: selection.baseProfile cardinality must be exactly_one"
      end
      unless overlay_definition.is_a?(Hash) && overlay_definition["cardinality"] == "zero_or_more"
        errors << "#{PROFILE_CATALOG}: selection.capabilityOverlays cardinality must be zero_or_more"
      end
      unless base_ids.is_a?(Array) && base_ids.all? { |id| id.is_a?(String) }
        errors << "#{PROFILE_CATALOG}: selection.baseProfile.allowed must be an array of IDs"
        base_ids = []
      end
      unless overlay_ids.is_a?(Array) && overlay_ids.all? { |id| id.is_a?(String) }
        errors << "#{PROFILE_CATALOG}: selection.capabilityOverlays.allowed must be an array of IDs"
        overlay_ids = []
      end
      validate_profile_allowlists(base_ids, overlay_ids, profile_map, errors)
      validate_universal_baseline(data, standard_ids, errors)
      validate_profile_entries(profiles, base_ids, overlay_ids, standard_ids, errors)
      validate_profile_inheritance(profile_map, base_ids, errors)
      validate_requirement_precedence(profile_map, base_ids, errors)
    end

    def validate_profile_allowlists(base_ids, overlay_ids, profile_map, errors)
      errors << "#{PROFILE_CATALOG}: no base profiles declared" if base_ids.empty?
      errors << "#{PROFILE_CATALOG}: no overlays declared" if overlay_ids.empty?
      errors << "#{PROFILE_CATALOG}: base/overlay IDs overlap" unless (base_ids & overlay_ids).empty?
      expected = (base_ids + overlay_ids).sort
      unless profile_map.keys.sort == expected
        errors << "#{PROFILE_CATALOG}: profile IDs do not match selection allowlists"
      end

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
        id = profile["id"].to_s
        validate_profile_rule_lists(profile, id, standard_ids, errors)
        validate_profile_role_rules(profile, id, base_ids, overlay_ids, errors)
        owners = profile["ownerSkills"] || []
        unless owners.is_a?(Array) && owners.all? { |owner| owner.is_a?(String) && !owner.empty? }
          errors << "#{PROFILE_CATALOG}: #{id}.ownerSkills must be an array of skill IDs"
        end
      end
    end
  end
end
