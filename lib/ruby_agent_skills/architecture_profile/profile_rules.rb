# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_profile_role_rules(profile, id, base_ids, overlay_ids, errors)
      validate_parent_profiles(profile, id, base_ids, errors)
      validate_composition_profiles(profile, id, base_ids, overlay_ids, errors)
    end

    def validate_parent_profiles(profile, id, base_ids, errors)
      parents = Array(profile["extends"])
      parents.each do |parent|
        next if base_ids.include?(parent)

        errors << "#{PROFILE_CATALOG}: #{id} extends unknown/non-base profile #{parent}"
      end
      return if parents.length <= 1

      errors << "#{PROFILE_CATALOG}: #{id} may extend at most one base profile"
    end

    def validate_composition_profiles(profile, id, base_ids, overlay_ids, errors)
      compatible = Array(profile["composesWith"])
      validate_compatible_base_profiles(compatible, id, base_ids, errors)
      validate_overlay_composition(id, profile, overlay_ids, compatible, errors)
      validate_base_composition(id, base_ids, compatible, errors)
    end

    def validate_compatible_base_profiles(compatible, id, base_ids, errors)
      compatible.each do |base|
        next if base_ids.include?(base)

        errors << "#{PROFILE_CATALOG}: overlay #{id} composes with unknown/non-base profile #{base}"
      end
    end

    def validate_overlay_composition(id, profile, overlay_ids, compatible, errors)
      return unless overlay_ids.include?(id)
      return unless Array(profile["extends"]).any? || compatible.empty?

      errors << "#{PROFILE_CATALOG}: overlay #{id} must use composesWith and cannot extend"
    end

    def validate_base_composition(id, base_ids, compatible, errors)
      return unless base_ids.include?(id) && compatible.any?

      errors << "#{PROFILE_CATALOG}: base profile #{id} cannot declare composesWith"
    end

    def validate_profile_rule_lists(profile, id, standard_ids, errors)
      seen = {}
      validate_standard_list(profile, id, "requiredStandards", standard_ids, seen, errors)
      validate_standard_list(profile, id, "recommendedStandards", standard_ids, seen, errors)
      validate_conditional_standards(profile, id, standard_ids, seen, errors)
    end

    def validate_standard_list(profile, id, key, standard_ids, seen, errors)
      values = profile.key?(key) ? profile[key] : []
      unless values.is_a?(Array) && values.all?(String)
        errors << "#{PROFILE_CATALOG}: #{id}.#{key} must be an array of standard IDs"
        return
      end

      values.each do |value|
        validate_standard_reference(value, id, key, standard_ids, seen, errors)
      end
    end

    def validate_conditional_standards(profile, id, standard_ids, seen, errors)
      conditionals = profile.key?("conditionalStandards") ? profile["conditionalStandards"] : []
      unless conditionals.is_a?(Array)
        errors << "#{PROFILE_CATALOG}: #{id}.conditionalStandards must be an array"
        return
      end

      conditionals.each do |entry|
        validate_conditional_entry(entry, "#{PROFILE_CATALOG}: #{id}", standard_ids, errors)
        next unless entry.is_a?(Hash)

        validate_standard_reference(entry["id"], id, "conditionalStandards", standard_ids, seen, errors)
      end
    end

    def validate_standard_reference(id, profile_id, category, standard_ids, seen, errors)
      errors << "#{PROFILE_CATALOG}: #{profile_id} references unknown standard #{id}" unless standard_ids.include?(id)
      return seen[id] = category unless seen.key?(id)

      errors << "#{PROFILE_CATALOG}: #{profile_id} classifies #{id} more than once (#{seen[id]}, #{category})"
    end

    def validate_conditional_entry(entry, relative, standard_ids, errors)
      unless entry.is_a?(Hash) && !entry["id"].to_s.empty? && !entry["when"].to_s.strip.empty?
        errors << "#{relative}: conditional rule must contain id and non-empty when"
        return
      end

      errors << "#{relative}: unknown standard #{entry['id']}" unless standard_ids.include?(entry["id"])
    end
  end
end
