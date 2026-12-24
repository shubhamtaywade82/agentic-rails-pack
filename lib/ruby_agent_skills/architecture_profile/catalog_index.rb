# frozen_string_literal: true

module RubyAgentSkills
  module ArchitectureProfile
    private

    def validate_catalog_headers(catalogs, errors)
      expected = {
        "profiles" => ["schemaVersion", "rails-consumer-architecture-profiles"],
        "standards" => ["schema_version", "rails-architecture-standards"],
        "decisions" => ["schema_version", "rails-architecture-decisions"],
        "enforcement" => ["schema_version", "rails-architecture-enforcement"],
      }
      expected.each do |name, (version_key, catalog_id)|
        data = catalogs[name]
        unless data.is_a?(Hash)
          errors << "#{name} catalog must be a mapping"
          next
        end
        errors << "#{name} catalog #{version_key} must equal 1" unless data[version_key] == 1
        errors << "#{name} catalog identifier is invalid" unless data["catalog"] == catalog_id
      end
    end

    def catalog_ids(catalogs, errors)
      {
        "standards" => unique_ids(catalog_array(catalogs, "standards", "rules"), "id", STANDARDS_CATALOG, errors),
        "decisions" => unique_ids(catalog_array(catalogs, "decisions", "decisions"), "id", DECISIONS_CATALOG, errors),
        "enforcement" => unique_ids(catalog_array(catalogs, "enforcement", "rules"), "id", ENFORCEMENT_CATALOG, errors),
        "profiles" => unique_ids(catalog_array(catalogs, "profiles", "profiles"), "id", PROFILE_CATALOG, errors),
      }
    end

    def catalog_array(catalogs, catalog_name, key)
      catalog = catalogs[catalog_name]
      catalog.is_a?(Hash) ? catalog[key] : nil
    end

    def unique_ids(entries, key, relative, errors)
      unless entries.is_a?(Array)
        errors << "#{relative}: expected an array of entries"
        return []
      end
      values = entries.map { |entry| entry.is_a?(Hash) ? entry[key].to_s : "" }
      errors << "#{relative}: blank #{key}" if values.any?(&:empty?)
      duplicates = values.reject(&:empty?).tally.select { |_id, count| count > 1 }.keys
      errors << "#{relative}: duplicate IDs: #{duplicates.sort.join(', ')}" unless duplicates.empty?
      values.reject(&:empty?).uniq
    end

    def validation_result(errors, catalogs)
      {
        "status" => errors.empty? ? "passed" : "failed",
        "errors" => errors,
        "counts" => {
          "standards" => catalog_count(catalogs, "standards", "rules"),
          "decisions" => catalog_count(catalogs, "decisions", "decisions"),
          "enforcement_rules" => catalog_count(catalogs, "enforcement", "rules"),
          "profiles" => catalog_count(catalogs, "profiles", "profiles"),
        },
      }
    end

    def catalog_count(catalogs, name, key)
      value = catalog_array(catalogs, name, key)
      value.is_a?(Array) ? value.length : 0
    end
  end
end
