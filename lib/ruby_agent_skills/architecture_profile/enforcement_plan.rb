# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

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
