# frozen_string_literal: true

require "json"
require "yaml"
require "set"
require "pathname"
require_relative "runtime_profile"

module RubyAgentSkills
  module ArchitectureProfile
    extend self

    PACK_ROOT = File.expand_path("../..", __dir__)
    PROFILE_CATALOG = "data/architecture/consumer-profiles.yml"
    STANDARDS_CATALOG = "data/architecture/standards.yml"
    DECISIONS_CATALOG = "data/architecture/decisions.yml"
    ENFORCEMENT_CATALOG = "data/architecture/enforcement.yml"
    DECLARATION_FILE = ".rails-architecture.yml"
    REQUIREMENT_RANK = { "conditional" => 1, "recommended" => 2, "required" => 3 }.freeze

    def validate_catalogs(pack_root = PACK_ROOT)
      root = File.expand_path(pack_root)
      catalogs, errors = load_catalogs(root)
      return validation_result(errors, catalogs) if errors.any?

      validate_catalog_headers(catalogs, errors)
      return validation_result(errors, catalogs) unless catalogs.values.all? { |value| value.is_a?(Hash) }
      return validation_result(errors, catalogs) unless catalogs.values.all? { |value| value.is_a?(Hash) }

      ids = catalog_ids(catalogs, errors)
      validate_profile_catalog(catalogs.fetch("profiles"), ids.fetch("standards"), errors)
      validate_decisions_and_enforcement(catalogs, ids, errors)
      validate_owner_skills(catalogs, root, errors)
      validate_catalog_paths(catalogs.fetch("profiles"), root, errors)
      validation_result(errors, catalogs).merge("counts" => ids.transform_values(&:length))
    rescue KeyError, TypeError => e
      validation_result(["catalog structure error: #{e.message}"], catalogs || {})
    end

    def call(root, pack_root: PACK_ROOT, config_path: nil)
      repository_root = File.expand_path(root)
      validation = validate_catalogs(pack_root)
      return empty_report(repository_root, "invalid_catalog", validation["errors"])
        .merge("catalog_validation" => validation) unless validation["status"] == "passed"

      catalogs = load_catalogs(pack_root).first
      discovery = discover(repository_root)
      runtime = RuntimeProfile.call(repository_root)
      declaration_path = call_declaration_path(repository_root, config_path)
      declaration = read_declaration(declaration_path, catalogs.fetch("profiles"))

      return declaration_error_report(repository_root, declaration, discovery, runtime, validation,
                                       declaration_path) if declaration["status"] == "invalid"
      return non_rails_report(repository_root, discovery, runtime, validation) unless discovery["rails_repository"]

      selection = resolve_selection(discovery, declaration, catalogs.fetch("profiles"))
      base_id = selection.dig("base_profile", "id")
      overlay_ids = Array(selection["overlays"]).map { |item| item["id"] }
      effective = resolve_effective_standards(catalogs.fetch("profiles"), base_id, overlay_ids)
      enforcement_plan = build_enforcement_plan(effective, catalogs.fetch("enforcement"))

      build_report(repository_root, discovery, selection, effective, enforcement_plan, runtime, validation)
    rescue Errno::EACCES, Errno::ENOENT, Psych::Exception, KeyError, TypeError, ArgumentError => e
      empty_report(repository_root, "discovery_error", [e.message])
    end

    private

    def load_catalogs(root)
      paths = {
        "profiles" => PROFILE_CATALOG,
        "standards" => STANDARDS_CATALOG,
        "decisions" => DECISIONS_CATALOG,
        "enforcement" => ENFORCEMENT_CATALOG,
      }
      catalogs = {}
      errors = []

      paths.each do |name, relative|
        path = safe_path(root, relative)
        unless path && File.file?(path)
          errors << "missing catalog: #{relative}"
          next
        end
        catalogs[name] = load_yaml(path)
      rescue Psych::Exception => e
        errors << "#{relative}: invalid YAML: #{e.message.lines.first&.strip}"
      end
      [catalogs, errors]
    end

    def load_yaml(path)
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    end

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
      base_ids = selection.dig("baseProfile", "allowed")
      overlay_ids = selection.dig("capabilityOverlays", "allowed")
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

    def validate_profile_role_rules(profile, id, base_ids, overlay_ids, errors)
      parents = Array(profile["extends"])
      parents.each do |parent|
        next if base_ids.include?(parent)

        errors << "#{PROFILE_CATALOG}: #{id} extends unknown/non-base profile #{parent}"
      end
      errors << "#{PROFILE_CATALOG}: #{id} may extend at most one base profile" if parents.length > 1

      compatible = Array(profile["composesWith"])
      compatible.each do |base|
        next if base_ids.include?(base)

        errors << "#{PROFILE_CATALOG}: overlay #{id} composes with unknown/non-base profile #{base}"
      end
      if overlay_ids.include?(id) && (parents.any? || compatible.empty?)
        errors << "#{PROFILE_CATALOG}: overlay #{id} must use composesWith and cannot extend"
      end
      if base_ids.include?(id) && compatible.any?
        errors << "#{PROFILE_CATALOG}: base profile #{id} cannot declare composesWith"
      end
    end

    def validate_profile_rule_lists(profile, id, standard_ids, errors)
      seen = {}
      { "requiredStandards" => "required", "recommendedStandards" => "recommended" }.each do |key, _level|
        values = profile[key] || []
        unless values.is_a?(Array) && values.all? { |value| value.is_a?(String) }
          errors << "#{PROFILE_CATALOG}: #{id}.#{key} must be an array of standard IDs"
          next
        end
        values.each { |value| validate_standard_reference(value, id, key, standard_ids, seen, errors) }
      end

      conditionals = profile["conditionalStandards"] || []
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
      if seen.key?(id)
        errors << "#{PROFILE_CATALOG}: #{profile_id} classifies #{id} more than once (#{seen[id]}, #{category})"
      else
        seen[id] = category
      end
    end

    def validate_conditional_entry(entry, relative, standard_ids, errors)
      unless entry.is_a?(Hash) && !entry["id"].to_s.empty? && !entry["when"].to_s.strip.empty?
        errors << "#{relative}: conditional rule must contain id and non-empty when"
        return
      end
      errors << "#{relative}: unknown standard #{entry['id']}" unless standard_ids.include?(entry["id"])
    end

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

    def validate_catalog_paths(profile_data, root, errors)
      docs = profile_data["documentation"]
      related = profile_data["relatedCatalogs"]
      schema = profile_data["configSchema"]
      paths = Array(docs.is_a?(Hash) ? docs.values : []) +
        Array(related.is_a?(Hash) ? related.values : []) + [schema]
      paths.each do |relative|
        path = safe_path(root, relative)
        errors << "catalog/document path missing or unsafe: #{relative}" unless path && File.file?(path)
      end
      validate_config_schema(schema, profile_data, root, errors)
    end

    def validate_config_schema(relative, profile_data, root, errors)
      path = safe_path(root, relative)
      return unless path && File.file?(path)

      schema = JSON.parse(File.read(path, encoding: "UTF-8"))
      base_ids = Array(profile_data.dig("selection", "baseProfile", "allowed"))
      overlay_ids = Array(profile_data.dig("selection", "capabilityOverlays", "allowed"))
      properties = schema.fetch("properties")
      required = Array(schema["required"])
      expected = %w[schema_version base_profile rationale]
      errors << "profile config schema must reject additional properties" unless schema["additionalProperties"] == false
      errors << "profile config schema required fields are invalid" unless (expected - required).empty?
      unless properties.dig("base_profile", "enum") == base_ids
        errors << "profile config schema base_profile enum differs from catalog"
      end
      unless properties.dig("overlays", "items", "enum") == overlay_ids
        errors << "profile config schema overlay enum differs from catalog"
      end
      unless properties.dig("schema_version", "const") == 1
        errors << "profile config schema schema_version must be const 1"
      end
    rescue JSON::ParserError, KeyError, TypeError => e
      errors << "profile config schema is invalid: #{e.message}"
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

    def safe_path(root, relative)
      return nil unless relative.is_a?(String) && !relative.empty?
      return nil if Pathname.new(relative).absolute?

      expanded_root = File.expand_path(root)
      expanded_path = File.expand_path(relative, expanded_root)
      expanded_path.start_with?("#{expanded_root}#{File::SEPARATOR}") ? expanded_path : nil
    end

    def call_declaration_path(root, config_path)
      relative = config_path || DECLARATION_FILE
      path = safe_path(root, relative)
      raise ArgumentError, "configuration path must be relative to the repository root" unless path
      path
    end

    def read_declaration(path, profile_catalog)
      return { "status" => "absent", "errors" => [] } unless File.file?(path)
      data = load_yaml(path)
      errors = declaration_errors(data, profile_catalog)
      {
        "status" => errors.empty? ? "valid" : "invalid",
        "base_profile" => data.is_a?(Hash) ? data["base_profile"] : nil,
        "overlays" => data.is_a?(Hash) ? (data["overlays"] || []) : [],
        "rationale" => data.is_a?(Hash) ? data["rationale"] : nil,
        "errors" => errors,
      }
    rescue Psych::Exception => e
      { "status" => "invalid", "errors" => ["#{DECLARATION_FILE}: invalid YAML: #{e.message.lines.first&.strip}"] }
    end

    def declaration_errors(data, profile_catalog)
      return ["#{DECLARATION_FILE}: top-level value must be a mapping"] unless data.is_a?(Hash)
      allowed_base = Array(profile_catalog.dig("selection", "baseProfile", "allowed"))
      allowed_overlays = Array(profile_catalog.dig("selection", "capabilityOverlays", "allowed"))
      profiles = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      errors = []
      errors << "schema_version must equal 1" unless data["schema_version"] == 1
      errors << "base_profile must be one allowed base profile" unless allowed_base.include?(data["base_profile"])
      overlays = data["overlays"] || []
      errors << "overlays must be an array" unless overlays.is_a?(Array)
      rationale = data["rationale"]
      errors << "rationale must be a non-empty string" unless rationale.is_a?(String) && !rationale.strip.empty?
      if overlays.is_a?(Array)
        validate_declared_overlays(overlays, allowed_overlays, profiles, data["base_profile"], errors)
      end
      unknown = data.keys - %w[schema_version base_profile overlays rationale]
      errors << "unknown declaration key(s): #{unknown.join(', ')}" unless unknown.empty?
      errors
    end

    def validate_declared_overlays(overlays, allowed, profiles, base, errors)
      errors << "duplicate overlays are not allowed" unless overlays.uniq == overlays
      overlays.each do |overlay|
        compatible = Array(profiles.dig(overlay, "composesWith")).include?(base)
        errors << "unknown or incompatible overlay #{overlay}" unless allowed.include?(overlay) && compatible
      end
    end

    def discover(root)
      root_app = rails_app_root?(root)
      nested_apps = nested_rails_app_roots(root)
      signals = []
      warnings = []
      add_root_signals(root, root_app, nested_apps, signals)
      packaging = discover_packaging(root, signals)
      archspec = discover_archspec(root, signals)
      engines = discover_engines(root, signals)
      api = discover_api(root, signals, warnings)
      {
        "rails_application" => root_app,
        "rails_repository" => root_app || nested_apps.any?,
        "nested_rails_applications" => nested_apps.map { |path| relative_path(root, path) },
        "signals" => signals,
        "warnings" => warnings,
        "package_count" => packaging,
        "architecture_kind" => archspec["kind"],
        "layered_constraints" => archspec["layered"],
        "isolated_engine_count" => engines,
        "api_entrypoint" => api["entrypoint"],
        "openapi_present" => api["openapi"],
        "signed_webhook_handler" => api["signed_webhook"],
      }
    end

    def add_root_signals(root, root_app, nested_apps, signals)
      if root_app
        signals << signal("rails_application_root", "high", %w[Gemfile config/application.rb],
                          "A Rails application root is present.")
      elsif nested_apps.any?
        paths = nested_apps.map { |path| relative_path(root, path) }
        signals << signal("nested_rails_applications", "high", paths,
                          "Rails applications exist below the repository root.")
      end
      return if nested_apps.empty?
      paths = nested_apps.map { |path| relative_path(root, path) }
      signals << signal("multiple_deployable_rails_apps", "medium", paths,
                        "Multiple Rails application roots need explicit relationship confirmation.")
    end

    def discover_packaging(root, signals)
      packwerk = %w[packwerk.yml packwerk.yaml].find { |name| File.file?(File.join(root, name)) }
      package_paths = Dir.glob(File.join(root, "{packages,packs}/**/package.yml"), File::FNM_EXTGLOB)
      if packwerk && package_paths.length >= 2
        paths = [packwerk] + relative_paths(root, package_paths)
        signals << signal("packwerk_packages", "high", paths,
                          "Packwerk and multiple package manifests declare domain boundaries.")
      elsif packwerk || package_paths.any?
        paths = [packwerk, *relative_paths(root, package_paths)].compact
        signals << signal("partial_package_boundary", "medium", paths,
                          "Package evidence exists but is insufficient to confirm a modular monolith.")
      end
      packwerk && package_paths.length >= 2 ? package_paths.length : 0
    end

    def discover_archspec(root, signals)
      path = %w[Archspec.rb archspec.rb].find { |name| File.file?(File.join(root, name)) }
      return { "kind" => nil, "layered" => false } unless path
      content = File.read(File.join(root, path), encoding: "UTF-8")
      kind = content[/^\s*architecture\s+:([a-z0-9_]+)/, 1]
      components = content.scan(/^\s*component\s+:/).length
      rules = content.scan(
        /^\s*(?:[a-z_]+\.)?(?:cannot_use|can_only_use|cannot_call|cannot_reference_constants)\b/,
      ).length
      layered = kind == "rails" && components >= 4 && rules.positive?
      add_archspec_signal(signals, path, kind, layered)
      { "kind" => kind, "layered" => layered }
    end

    def add_archspec_signal(signals, path, kind, layered)
      if kind == "vanilla_rails"
        signals << signal("archspec_vanilla_rails", "medium", [path],
                          "ArchSpec explicitly names the vanilla Rails architecture.")
      elsif layered
        signals << signal("archspec_layer_boundaries", "high", [path],
                          "ArchSpec declares multiple application layers and dependency constraints.")
      elsif kind == "rails"
        signals << signal("archspec_architecture", "medium", [path],
                          "ArchSpec exists but explicit layer constraints are incomplete.")
      end
    end

    def discover_engines(root, signals)
      pattern = File.join(root, "{engines,components,packages}/**/lib/**/engine.rb")
      paths = Dir.glob(pattern, File::FNM_EXTGLOB).select do |path|
        File.read(path, encoding: "UTF-8").match?(/isolate_namespace/)
      end
      if paths.length >= 2
        signals << signal("isolated_rails_engines", "medium", relative_paths(root, paths),
                          "Multiple isolated Rails engines indicate separate components.")
      end
      paths.length
    end

    def discover_api(root, signals, warnings)
      controllers = Dir.glob(File.join(root, "app/controllers/api/**/*.rb"))
      routes = File.join(root, "config/routes.rb")
      route_api = File.file?(routes) && File.read(routes, encoding: "UTF-8")
        .match?(/\bnamespace\s+:api\b|\bscope\s+:api\b/)
      entrypoint = controllers.any? || route_api
      openapi_paths = openapi_files(root)
      webhook_paths = webhook_files(root)
      signed_webhook = webhook_paths.any? do |path|
        File.read(path, encoding: "UTF-8").match?(/signature|\bHMAC\b|verify.*payload|verify.*webhook/i)
      end
      add_api_signals(
        root, signals, warnings, controllers, routes, entrypoint, openapi_paths,
        signed_webhook, webhook_paths,
      )
      { "entrypoint" => entrypoint, "openapi" => openapi_paths.any?, "signed_webhook" => signed_webhook }
    end

    def openapi_files(root)
      names = %w[openapi.yml openapi.yaml openapi.json swagger.yml swagger.yaml swagger.json
                 docs/openapi.yml docs/openapi.yaml docs/openapi.json
                 docs/api/openapi.yml docs/api/openapi.yaml docs/api/openapi.json]
      names.select { |path| File.file?(File.join(root, path)) }
    end

    def webhook_files(root)
      (Dir.glob(File.join(root, "app/controllers/**/*webhook*.rb")) +
        Dir.glob(File.join(root, "app/controllers/webhooks/**/*.rb"))).uniq
    end

    def add_api_signals(root, signals, warnings, controllers, routes, entrypoint, openapi_paths,
                        signed_webhook, webhook_paths)
      if entrypoint
        paths = controllers.any? ? relative_paths(root, controllers) : ["config/routes.rb"]
        signals << signal("api_entrypoint", "medium", paths,
                          "API route/controller evidence does not prove external consumer obligations.")
      end
      unless openapi_paths.empty?
        signals << signal("openapi_contract", "medium", openapi_paths,
                          "An OpenAPI/Swagger contract artifact exists.")
      end
      if signed_webhook
        signals << signal("signed_webhook_handler", "high", relative_paths(root, webhook_paths),
                          "A webhook controller verifies a signature or payload.")
      end
      if entrypoint && openapi_paths.any?
        warnings << "API/integration overlay is a candidate; confirm that the API has supported external consumers."
      elsif entrypoint
        warnings << "API routes alone do not prove an external API/integration platform."
      end
    end

    def resolve_selection(discovery, declaration, profile_catalog)
      return declared_selection(discovery, declaration, profile_catalog) if declaration["status"] == "valid"
      inferred_selection(discovery, profile_catalog)
    end

    def declared_selection(discovery, declaration, profile_catalog)
      base_id = declaration["base_profile"]
      detected = detected_base_candidate(discovery)
      conflicts = []
      if detected && profile_is_descendant?(detected["id"], base_id, profile_catalog)
        conflicts << { "type" => "declared_profile_is_less_specific_than_detected_boundary",
                       "declared" => base_id, "detected" => detected["id"] }
      end
      overlays = declaration["overlays"].map do |id|
        { "id" => id, "source" => "declared", "confidence" => "high" }
      end
      {
        "status" => conflicts.empty? ? "declared" : "declared_conflict",
        "base_profile" => { "id" => base_id, "source" => "declared", "confidence" => "high",
                            "rationale" => declaration["rationale"] },
        "overlays" => overlays,
        "candidate_profiles" => detected ? [detected.merge("kind" => "base")] : [],
        "signals" => discovery["signals"],
        "conflicts" => conflicts,
        "warnings" => if conflicts.empty?
                       []
                     else
                       ["Declared base profile conflicts with stronger repository boundary evidence."]
                     end,
      }
    end

    def inferred_selection(discovery, profile_catalog)
      if discovery["nested_rails_applications"].any?
        return ambiguous_selection(discovery)
      end
      candidate = detected_base_candidate(discovery)
      base = candidate ? candidate.merge("source" => "inferred") : provisional_vanilla
      status = candidate ? "inferred" : "provisional"
      overlays, overlay_candidates = inferred_overlays(discovery)
      candidates = []
      candidates << base.merge("kind" => "base")
      candidates.concat(overlay_candidates)
      {
        "status" => status,
        "base_profile" => base,
        "overlays" => overlays,
        "candidate_profiles" => candidates,
        "signals" => discovery["signals"],
        "conflicts" => [],
        "warnings" => (discovery["warnings"] + base_fallback_warning(candidate)).uniq,
      }
    end

    def ambiguous_selection(discovery)
      candidate = {
        "id" => "distributed-rails-system",
        "kind" => "base",
        "confidence" => "medium",
        "reason" => "Multiple Rails application roots were found; confirm they form one distributed system.",
      }
      {
        "status" => "ambiguous",
        "base_profile" => nil,
        "overlays" => [],
        "candidate_profiles" => [candidate],
        "signals" => discovery["signals"],
        "conflicts" => [{ "type" => "multiple_rails_application_roots",
                          "paths" => discovery["nested_rails_applications"] }],
        "warnings" => ["Select an application root or declare the system profile explicitly."],
      }
    end

    def provisional_vanilla
      { "id" => "vanilla-rails-monolith", "source" => "provisional_fallback",
        "confidence" => "low",
        "rationale" => "No declared package/layer boundary was detected." }
    end

    def base_fallback_warning(candidate)
      return [] if candidate
      ["Vanilla Rails is a provisional fallback, not proof that undocumented boundaries do not exist."]
    end

    def detected_base_candidate(discovery)
      if discovery["package_count"] >= 2
        return { "id" => "modular-monolith", "confidence" => "high",
                 "rationale" => "Packwerk and multiple package manifests declare domain boundaries." }
      end
      if discovery["isolated_engine_count"] >= 2
        return { "id" => "modular-monolith", "confidence" => "medium",
                 "rationale" => "Multiple isolated Rails engines indicate separate components." }
      end
      if discovery["layered_constraints"]
        return { "id" => "layered-rails-application", "confidence" => "high",
                 "rationale" => "ArchSpec declares a layered Rails architecture." }
      end
      if discovery["architecture_kind"] == "vanilla_rails"
        return {
          "id" => "vanilla-rails-monolith",
          "confidence" => "medium",
          "rationale" => "ArchSpec explicitly declares the vanilla Rails architecture.",
        }
      end
      nil
    end

    def inferred_overlays(discovery)
      if discovery["signed_webhook_handler"]
        selected = [{ "id" => "rails-api-integration-platform", "source" => "inferred",
                      "confidence" => "high", "rationale" => "A signed webhook handler was detected." }]
        return [selected, []]
      end

      candidate = if discovery["api_entrypoint"] && discovery["openapi_present"]
                    { "confidence" => "medium",
                      "reason" => "API routes and OpenAPI exist; external consumer obligations need confirmation." }
                  elsif discovery["api_entrypoint"]
                    {
                      "confidence" => "low",
                      "reason" => "API routes exist but external consumer status is not proven.",
                    }
                  end
      candidates = if candidate
                     [{ "id" => "rails-api-integration-platform", "kind" => "overlay_candidate" }.merge(candidate)]
                   else
                     []
                   end
      [[], candidates]
    end

    def profile_is_descendant?(candidate_id, ancestor_id, profile_catalog)
      profiles = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }
      current = candidate_id
      visited = Set.new
      until current.nil? || visited.include?(current)
        return true if current == ancestor_id
        visited.add(current)
        current = Array(profiles.dig(current, "extends")).first
      end
      false
    end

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

    def build_report(root, discovery, selection, effective, plan, runtime, validation)
      {
        "schema_version" => 1,
        "repository" => { "root" => root, "is_rails_application" => discovery["rails_application"],
                          "nested_rails_applications" => discovery["nested_rails_applications"] },
        "profile_selection" => selection,
        "effective_standards" => effective,
        "enforcement_plan" => plan,
        "runtime_context" => runtime,
        "catalog_validation" => validation,
        "warnings" => (discovery["warnings"] + selection["warnings"]).uniq,
      }
    end

    def declaration_error_report(root, declaration, discovery, runtime, validation, path)
      empty_report(root, "invalid_declaration", declaration["errors"]).merge(
        "signals" => discovery["signals"], "runtime_context" => runtime,
        "catalog_validation" => validation, "declaration_path" => relative_path(root, path),
      )
    end

    def non_rails_report(root, discovery, runtime, validation)
      empty_report(root, "not_rails_application", discovery["warnings"]).merge(
        "signals" => discovery["signals"], "runtime_context" => runtime, "catalog_validation" => validation,
      )
    end

    def empty_report(root, status, errors)
      selection = {
        "status" => status, "base_profile" => nil, "overlays" => [],
        "candidate_profiles" => [], "signals" => [], "conflicts" => [], "warnings" => errors,
      }
      { "schema_version" => 1, "repository" => { "root" => root, "is_rails_application" => false,
                                                 "nested_rails_applications" => [] },
        "profile_selection" => selection, "effective_standards" => [], "enforcement_plan" => [],
        "warnings" => errors }
    end

    def rails_app_root?(root)
      File.file?(File.join(root, "Gemfile")) && File.file?(File.join(root, "config/application.rb"))
    end

    def nested_rails_app_roots(root)
      %w[apps services].flat_map do |folder|
        Dir.glob(File.join(root, folder, "*/config/application.rb")).filter_map do |path|
          app_root = File.dirname(File.dirname(path))
          app_root if File.file?(File.join(app_root, "Gemfile"))
        end
      end.uniq.sort
    end

    def signal(id, confidence, paths, interpretation)
      { "id" => id, "confidence" => confidence, "paths" => paths, "interpretation" => interpretation }
    end

    def relative_paths(root, paths)
      paths.map { |path| relative_path(root, path) }
    end

    def relative_path(root, path)
      Pathname.new(path).relative_path_from(Pathname.new(root)).to_s
    rescue ArgumentError
      path
    end
  end
end
