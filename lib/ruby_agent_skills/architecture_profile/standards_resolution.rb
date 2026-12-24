# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def resolve_effective_standards(profile_catalog, base_id, overlay_ids)
      merged = baseline_requirements(profile_catalog)
      apply_selected_profile_requirements(merged, profile_catalog, base_id, overlay_ids)
      serialized_requirements(merged)
    end

    def baseline_requirements(profile_catalog)
      merged = {}
      apply_universal_baseline(merged, profile_catalog.fetch("universalBaseline"))
      merged
    end

    def apply_universal_baseline(merged, baseline)
      apply_required_baseline(merged, baseline["requiredStandards"])
      apply_conditional_baseline(merged, baseline["requiredWhenApplicable"])
    end

    def apply_required_baseline(merged, standards)
      Array(standards).each { |id| add_requirement(merged, id, "required", "universalBaseline") }
    end

    def apply_conditional_baseline(merged, entries)
      Array(entries).each do |entry|
        add_requirement(merged, entry["id"], "conditional", "universalBaseline", entry["when"])
      end
    end

    def apply_selected_profile_requirements(merged, profile_catalog, base_id, overlay_ids)
      profile_map = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      if base_id
        profile_chain(base_id, profile_map).each do |profile|
          apply_profile_requirements(merged, profile)
        end
      end
      overlay_ids.each do |id|
        apply_profile_requirements(merged, profile_map.fetch(id))
      end
    end

    def serialized_requirements(merged)
      merged.sort.map do |id, entry|
        {
          "id" => id,
          "requirement" => entry["level"],
          "conditions" => entry["conditions"],
          "sources" => entry["sources"],
          "applicability_requires_review" => entry["level"] == "conditional",
        }
      end
    end

    def profile_chain(id, profile_map, visited = [])
      return [] if id.nil?

      raise(ArgumentError, "profile inheritance cycle at #{id}") if visited.include?(id)

      profile = profile_map.fetch(id)
      visited << id
      parents = Array(profile["extends"]).flat_map do |parent|
        profile_chain(parent, profile_map, visited)
      end
      parents + [profile]
    end

    def apply_profile_requirements(merged, profile)
      source = profile.fetch("id")
      Array(profile["requiredStandards"]).each do |id|
        add_requirement(merged, id, "required", source)
      end
      Array(profile["recommendedStandards"]).each do |id|
        add_requirement(merged, id, "recommended", source)
      end
      Array(profile["conditionalStandards"]).each do |entry|
        add_requirement(merged, entry["id"], "conditional", source, entry["when"])
      end
    end

    def add_requirement(merged, id, level, source, condition = nil)
      entry = merged[id] ||= new_requirement(level)
      promote_requirement(entry, level)
      add_requirement_condition(entry, condition)
      add_requirement_source(entry, source)
    end

    def new_requirement(level)
      { "level" => level, "conditions" => [], "sources" => [] }
    end

    def add_requirement_source(entry, source)
      entry["sources"] << source unless entry["sources"].include?(source)
    end

    def promote_requirement(entry, level)
      return unless REQUIREMENT_RANK.fetch(level) > REQUIREMENT_RANK.fetch(entry["level"])

      entry["level"] = level
      entry["conditions"] = []
    end

    def add_requirement_condition(entry, condition)
      return unless entry["level"] == "conditional" && condition
      return if entry["conditions"].include?(condition)

      entry["conditions"] << condition
    end

    def build_enforcement_plan(effective, enforcement_catalog)
      rules = enforcement_rules(enforcement_catalog)
      effective.map { |requirement| enforcement_entry(requirement, rules) }
    end

    def enforcement_rules(enforcement_catalog)
      enforcement_catalog.fetch("rules").to_h { |rule| [rule["id"], rule] }
    end

    def enforcement_entry(requirement, rules)
      build_enforcement_entry(requirement, rules.fetch(requirement["id"]))
    end

    def build_enforcement_entry(requirement, rule)
      {
        "rule_id" => requirement["id"],
        "requirement" => requirement["requirement"],
        "classification" => rule["classification"],
        "primary_owner" => rule["primary_owner"],
        "supporting_owners" => Array(rule["supporting_owners"]),
        "controls" => Array(rule["controls"]),
        "consumer_setup" => Array(rule["consumer_setup"]),
        "stage" => rule["stage"],
        "failure_policy" => rule["failure_policy"],
        "outcome" => "not_assessed",
      }
    end
  end
end
