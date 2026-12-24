# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    ENFORCEMENT_REQUIRED_FIELDS = %w[
      classification primary_owner controls consumer_setup stage failure_policy blind_spot
    ].freeze
    ENFORCEMENT_CLASSIFICATIONS = %w[
      opt_in_deterministic runtime_invariant project_contract hybrid_evidence
      human_decision pack_governance_only
    ].freeze
    ENFORCEMENT_LIST_FIELDS = %w[controls consumer_setup].freeze

    def validate_decisions_and_enforcement(catalogs, ids, errors)
      validate_standard_enforcement_ids(ids, errors)
      validate_catalog_presence(ids, errors)
      validate_enforcement_entries(catalogs, errors)
      validate_decision_entries(catalogs, errors)
      validate_decision_owner(catalogs, errors)
    end

    def validate_standard_enforcement_ids(ids, errors)
      standards = ids["standards"].to_set
      enforcement = ids["enforcement"].to_set
      return if standards == enforcement

      missing = standards - enforcement
      extra = enforcement - standards
      errors << "enforcement rules differ from standards " \
                "(missing: #{missing.to_a.sort.join(', ')}; extra: #{extra.to_a.sort.join(', ')})"
    end

    def validate_catalog_presence(ids, errors)
      errors << "#{DECISIONS_CATALOG}: decisions must not be empty" if ids["decisions"].empty?
      errors << "#{STANDARDS_CATALOG}: rules must not be empty" if ids["standards"].empty?
    end

    def validate_enforcement_entries(catalogs, errors)
      entries = Array(catalog_array(catalogs, "enforcement", "rules"))
      entries.each do |rule|
        validate_enforcement_entry(rule, errors) if rule.is_a?(Hash)
      end
    end

    def validate_enforcement_entry(rule, errors)
      missing = ENFORCEMENT_REQUIRED_FIELDS.reject do |key|
        rule.key?(key) && !rule[key].nil?
      end
      errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']} missing #{missing.join(', ')}" unless missing.empty?
      validate_enforcement_classification(rule, errors)
      validate_enforcement_list_fields(rule, errors)
    end

    def validate_enforcement_classification(rule, errors)
      return if ENFORCEMENT_CLASSIFICATIONS.include?(rule["classification"])

      errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']} has an unknown classification"
    end

    def validate_enforcement_list_fields(rule, errors)
      ENFORCEMENT_LIST_FIELDS.each do |key|
        next if rule[key].is_a?(Array)

        errors << "#{ENFORCEMENT_CATALOG}: #{rule['id']}.#{key} must be a list"
      end
    end

    def validate_decision_entries(catalogs, errors)
      entries = Array(catalog_array(catalogs, "decisions", "decisions"))
      entries.each do |decision|
        validate_decision_id(decision, errors) if decision.is_a?(Hash)
      end
    end

    def validate_decision_id(decision, errors)
      return if decision["id"].to_s.match?(/\ADEC-RA-\d{3}\z/)

      errors << "#{DECISIONS_CATALOG}: invalid decision ID #{decision['id'].inspect}"
    end

    def validate_decision_owner(catalogs, errors)
      decision_catalog = catalogs["decisions"]
      decision_owner = decision_catalog.is_a?(Hash) ? decision_catalog["owner"] : nil
      return if decision_owner == "rails-design-decision"

      errors << "#{DECISIONS_CATALOG}: owner must be rails-design-decision"
    end

    def validate_owner_skills(catalogs, root, errors)
      owners = owner_skill_ids(catalogs)
      owners.compact.uniq.each do |owner|
        validate_owner_skill(owner, root, errors)
      end
    end

    def owner_skill_ids(catalogs)
      standard_owners(catalogs) + enforcement_owners(catalogs) + profile_owners(catalogs)
    end

    def standard_owners(catalogs)
      Array(catalog_array(catalogs, "standards", "rules"))
        .grep(Hash).flat_map { |rule| Array(rule["owner_skills"]) }
    end

    def enforcement_owners(catalogs)
      Array(catalog_array(catalogs, "enforcement", "rules"))
        .grep(Hash).flat_map do |rule|
        [rule["primary_owner"], *Array(rule["supporting_owners"])]
      end
    end

    def profile_owners(catalogs)
      Array(catalog_array(catalogs, "profiles", "profiles"))
        .grep(Hash).flat_map { |profile| Array(profile["ownerSkills"]) }
    end

    def validate_owner_skill(owner, root, errors)
      path = safe_path(root, "skills/#{owner}/SKILL.md")
      return if path && File.file?(path)

      errors << "unknown owner skill: #{owner}"
    end
  end
end
