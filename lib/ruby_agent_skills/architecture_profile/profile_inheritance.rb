# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_profile_inheritance(profile_map, base_ids, errors)
      base_ids.each do |id|
        visited = Set.new
        current = id
        until current.nil?
          if visited.include?(current)
            errors << "#{PROFILE_CATALOG}: inheritance cycle involving #{current}"
            break
          end
          visited.add(current)
          current = Array(profile_map.dig(current, "extends")).first
        end
      end
    end

    def validate_requirement_precedence(profile_map, base_ids, errors)
      base_ids.each do |id|
        inherited = {}
        Array(profile_map.dig(id, "extends")).each do |parent|
          inherited = effective_profile_contributions(parent, profile_map, {})
        end
        own_profile_contributions(profile_map.fetch(id)).each do |rule_id, requirement|
          previous = inherited[rule_id]
          next unless previous
          next unless REQUIREMENT_RANK.fetch(requirement["level"]) < REQUIREMENT_RANK.fetch(previous["level"])

          errors << "#{PROFILE_CATALOG}: #{id} downgrades inherited #{rule_id} " \
            "from #{previous['level']} to #{requirement['level']}"
        end
      end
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
      profile = profile_map.fetch(id)
      result = {}
      Array(profile["extends"]).each do |parent|
        effective_profile_contributions(parent, profile_map, memo).each do |rule_id, requirement|
          result[rule_id] = requirement.dup
        end
      end
      own_profile_contributions(profile).each do |rule_id, requirement|
        previous = result[rule_id]
        next if previous && REQUIREMENT_RANK.fetch(requirement["level"]) < REQUIREMENT_RANK.fetch(previous["level"])
        result[rule_id] = requirement.dup
      end
      memo[id] = result
    end
  end
end
