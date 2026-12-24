# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_decisions_and_enforcement(catalogs, ids, errors)
      unless ids["standards"].to_set == ids["enforcement"].to_set
        missing = ids["standards"].to_set - ids["enforcement"].to_set
        extra = ids["enforcement"].to_set - ids["standards"].to_set
        errors << "enforcement rules differ from standards " \
          "(missing: #{missing.to_a.sort.join(', ')}; extra: #{extra.to_a.sort.join(', ')})"
      end
      errors << "#{DECISIONS_CATALOG}: decisions must not be empty" if ids["decisions"].empty?
      errors << "#{STANDARDS_CATALOG}: rules must not be empty" if ids["standards"].empty?
      Array(catalog_array(catalogs, "enforcement", "rules")).each do |rule|
        next unless rule.is_a?(Hash)

        required = %w[classification primary_owner controls consumer_setup stage failure_policy blind_spot]
        missing = required.reject { |key| rule.key?(key) && !rule[key].nil? }
        errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']} missing #{missing.join(', ')}" unless missing.empty?
        classification = rule["classification"]
        unless %w[opt_in_deterministic runtime_invariant project_contract hybrid_evidence
                  human_decision pack_governance_only].include?(classification)
          errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']} has an unknown classification"
        end
        %w[controls consumer_setup].each do |key|
          errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']}.#{key} must be a list" unless rule[key].is_a?(Array)
        end
      end
      Array(catalog_array(catalogs, "decisions", "decisions")).each do |decision|
        next unless decision.is_a?(Hash)
        unless decision["id"].to_s.match?(/\ADEC-RA-\d{3}\z/)
          errors << "#{DECISIONS_CATALOG}: invalid decision ID #{decision['id'].inspect}"
        end
      end
      decision_catalog = catalogs["decisions"]
      decision_owner = decision_catalog.is_a?(Hash) ? decision_catalog["owner"] : nil
      unless decision_owner == "rails-design-decision"
        errors << "#{DECISIONS_CATALOG}: owner must be rails-design-decision"
      end
    end

    def validate_owner_skills(catalogs, root, errors)
      owners = []
      Array(catalog_array(catalogs, "standards", "rules")).each do |rule|
        owners.concat(Array(rule["owner_skills"])) if rule.is_a?(Hash)
      end
      Array(catalog_array(catalogs, "enforcement", "rules")).each do |rule|
        next unless rule.is_a?(Hash)
        owners << rule["primary_owner"]
        owners.concat(Array(rule["supporting_owners"]))
      end
      Array(catalog_array(catalogs, "profiles", "profiles")).each do |profile|
        owners.concat(Array(profile["ownerSkills"])) if profile.is_a?(Hash)
      end
      owners.compact.uniq.each do |owner|
        path = safe_path(root, "skills/#{owner}/SKILL.md")
        errors << "unknown owner skill: #{owner}" unless path && File.file?(path)
      end
    end
  end
end
