# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_profile_inheritance(profile_map, base_ids, errors)
      base_ids.each do |id|
        visited = []
        current = id
        until current.nil?
          if visited.include?(current)
            errors << "#{PROFILE_CATALOG}: inheritance cycle involving #{current}"
            break
          end
          visited << current
          current = Array(profile_map.dig(current, "extends")).first
        end
      end
    end

    def validate_requirement_precedence(profile_map, base_ids, errors)
      base_ids.each do |id|
        validate_profile_requirement_precedence(id, profile_map, errors)
      end
    end

    def validate_profile_requirement_precedence(id, profile_map, errors)
      parent = Array(profile_map.dig(id, "extends")).first
      inherited = parent ? effective_profile_contributions(parent, profile_map, {}) : {}
      own_profile_contributions(profile_map.fetch(id)).each do |rule_id, requirement|
        validate_requirement_not_downgraded(id, rule_id, requirement, inherited[rule_id], errors)
      end
    end

    def validate_requirement_not_downgraded(profile_id, rule_id, requirement, inherited, errors)
      return unless inherited
      return unless REQUIREMENT_RANK.fetch(requirement["level"]) < REQUIREMENT_RANK.fetch(inherited["level"])

      message = "#{PROFILE_CATALOG}: #{profile_id} downgrades inherited #{rule_id}"
      message << " from #{inherited['level']} to #{requirement['level']}"
      errors << message
    end

    def own_profile_contributions(profile)
      result = {}
      Array(profile["requiredStandards"]).each { |id| result[id] = { "level" => "required" } }
      Array(profile["recommendedStandards"]).each { |id| result[id] = { "level" => "recommended" } }
      Array(profile["conditionalStandards"]).each do |entry|
        result[entry["id"]] = { "level" => "conditional" }
      end
      result
    end

    def effective_profile_contributions(id, profile_map, memo)
      return memo[id] if memo.key?(id)

      result = inherited_profile_contributions(id, profile_map, memo)
      merge_profile_contributions(result, profile_map.fetch(id))
      memo[id] = result
    end

    def inherited_profile_contributions(id, profile_map, memo)
      result = {}
      Array(profile_map.fetch(id)["extends"]).each do |parent|
        effective_profile_contributions(parent, profile_map, memo).each do |rule_id, requirement|
          result[rule_id] = requirement.dup
        end
      end
      result
    end

    def merge_profile_contributions(result, profile)
      own_profile_contributions(profile).each do |rule_id, requirement|
        previous = result[rule_id]
        next if previous && requirement_weaker?(requirement, previous)

        result[rule_id] = requirement.dup
      end
    end

    def requirement_weaker?(requirement, previous)
      REQUIREMENT_RANK.fetch(requirement["level"]) < REQUIREMENT_RANK.fetch(previous["level"])
    end

  end
end
