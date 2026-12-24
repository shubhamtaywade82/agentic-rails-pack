# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def resolve_effective_standards(profile_catalog, base_id, overlay_ids)
      merged = {}
      baseline = profile_catalog.fetch("universalBaseline")
      Array(baseline["requiredStandards"]).each do |id|
        add_requirement(merged, id, "required", "universalBaseline")
      end
      Array(baseline["requiredWhenApplicable"]).each do |entry|
        add_requirement(merged, entry["id"], "conditional", "universalBaseline", entry["when"])
      end
      profile_map = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      profile_chain(base_id, profile_map).each { |profile| apply_profile_requirements(merged, profile) } if base_id
      overlay_ids.each { |id| apply_profile_requirements(merged, profile_map.fetch(id)) }
      merged.sort.map do |id, entry|
        {
          "id" => id, "requirement" => entry["level"], "conditions" => entry["conditions"],
          "sources" => entry["sources"], "applicability_requires_review" => entry["level"] == "conditional",
        }
      end
    end

    def profile_chain(id, profile_map, visited = Set.new)
      return [] if id.nil?
      raise ArgumentError, "profile inheritance cycle at #{id}" if visited.include?(id)
      profile = profile_map.fetch(id)
      visited.add(id)
      parents = Array(profile["extends"]).flat_map { |parent| profile_chain(parent, profile_map, visited) }
      parents + [profile]
    end

    def apply_profile_requirements(merged, profile)
      source = profile.fetch("id")
      Array(profile["requiredStandards"]).each { |id| add_requirement(merged, id, "required", source) }
      Array(profile["recommendedStandards"]).each { |id| add_requirement(merged, id, "recommended", source) }
      Array(profile["conditionalStandards"]).each do |entry|
        add_requirement(merged, entry["id"], "conditional", source, entry["when"])
      end
    end

    def add_requirement(merged, id, level, source, condition = nil)
      entry = merged[id] ||= { "level" => level, "conditions" => [], "sources" => [] }
      if REQUIREMENT_RANK.fetch(level) > REQUIREMENT_RANK.fetch(entry["level"])
        entry["level"] = level
        entry["conditions"] = []
      end
      if entry["level"] == "conditional" && condition && !entry["conditions"].include?(condition)
        entry["conditions"] << condition
      end
      entry["sources"] << source unless entry["sources"].include?(source)
    end

    def build_enforcement_plan(effective, enforcement_catalog)
      rules = enforcement_catalog.fetch("rules").to_h { |rule| [rule["id"], rule] }
      effective.map do |requirement|
        rule = rules.fetch(requirement["id"])
        {
          "rule_id" => requirement["id"], "requirement" => requirement["requirement"],
          "classification" => rule["classification"], "primary_owner" => rule["primary_owner"],
          "supporting_owners" => Array(rule["supporting_owners"]),
          "controls" => Array(rule["controls"]), "consumer_setup" => Array(rule["consumer_setup"]),
          "stage" => rule["stage"], "failure_policy" => rule["failure_policy"],
          "outcome" => "not_assessed",
        }
      end
    end
  end
end
