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
      errors = []
      catalogs = {}

      {
        "profiles" => PROFILE_CATALOG,
        "standards" => STANDARDS_CATALOG,
        "decisions" => DECISIONS_CATALOG,
        "enforcement" => ENFORCEMENT_CATALOG,
      }.each do |name, relative|
        path = safe_path(root, relative)
        unless path && File.file?(path)
          errors << "missing catalog: #{relative}"
          next
        end

        begin
          catalogs[name] = load_yaml(path)
        rescue Psych::Exception => e
          errors << "#{relative}: invalid YAML: #{e.message.lines.first&.strip}"
        end
      end

      return validation_result(errors, catalogs) if errors.any?

      profiles = catalogs.fetch("profiles")
      standards = catalogs.fetch("standards")
      decisions = catalogs.fetch("decisions")
      enforcement = catalogs.fetch("enforcement")

      validate_catalog_header(profiles, "schemaVersion", PROFILE_CATALOG, errors)
      validate_catalog_header(standards, "schema_version", STANDARDS_CATALOG, errors)
      validate_catalog_header(decisions, "schema_version", DECISIONS_CATALOG, errors)
      validate_catalog_header(enforcement, "schema_version", ENFORCEMENT_CATALOG, errors)

      standard_ids = unique_ids(standards["rules"], "id", STANDARDS_CATALOG, errors)
      decision_ids = unique_ids(decisions["decisions"], "id", DECISIONS_CATALOG, errors)
      enforcement_ids = unique_ids(enforcement["rules"], "id", ENFORCEMENT_CATALOG, errors)

      if standard_ids.to_set != enforcement_ids.to_set
        missing = standard_ids.to_set - enforcement_ids.to_set
        extra = enforcement_ids.to_set - standard_ids.to_set
        errors << "enforcement rules differ from standards " \
          "(missing: #{missing.to_a.sort.join(', ')}; extra: #{extra.to_a.sort.join(', ')})"
      end

      owner_ids = []
      Array(standards["rules"]).each do |rule|
        owner_ids.concat(Array(rule["owner_skills"]))
      end
      Array(enforcement["rules"]).each do |rule|
        owner_ids << rule["primary_owner"]
        owner_ids.concat(Array(rule["supporting_owners"]))
      end

      validate_profile_catalog(profiles, standard_ids, root, owner_ids, errors)
      validate_decision_references(decisions, standard_ids, errors)
      validate_owners(owner_ids, root, errors)
      validate_catalog_paths(profiles, root, errors)

      validation_result(errors, catalogs).merge(
        "counts" => {
          "standards" => standard_ids.length,
          "decisions" => decision_ids.length,
          "enforcement_rules" => enforcement_ids.length,
          "profiles" => Array(profiles["profiles"]).length,
          "base_profiles" => Array(profiles.dig("selection", "baseProfile", "allowed")).length,
          "overlays" => Array(profiles.dig("selection", "capabilityOverlays", "allowed")).length,
        },
      )
    rescue KeyError, TypeError => e
      validation_result(["catalog structure error: #{e.message}"], catalogs || {})
    end

    def call(root, pack_root: PACK_ROOT, config_path: nil)
      repository_root = File.expand_path(root)
      validation = validate_catalogs(pack_root)

      unless validation["status"] == "passed"
        return empty_report(
          repository_root,
          "invalid_catalog",
          validation.fetch("errors"),
        ).merge("catalog_validation" => validation)
      end

      catalogs = load_catalogs(pack_root)
      discovery = discover(repository_root)
      runtime = RuntimeProfile.call(repository_root)
      declaration_path = resolve_config_path(repository_root, config_path)
      declaration = read_declaration(declaration_path, catalogs.fetch("profiles"))

      if declaration["status"] == "invalid"
        return empty_report(repository_root, "invalid_declaration", declaration["errors"])
          .merge("signals" => discovery["signals"], "runtime_context" => runtime,
                 "catalog_validation" => validation,
                 "declaration_path" => relative_path(repository_root, declaration_path))
      end

      unless discovery["rails_repository"]
        return empty_report(repository_root, "not_rails_application", discovery["warnings"])
          .merge("signals" => discovery["signals"], "runtime_context" => runtime,
                 "catalog_validation" => validation)
      end

      selection = resolve_selection(discovery, declaration, catalogs.fetch("profiles"))
      base_id = selection.dig("base_profile", "id")
      overlay_ids = Array(selection["overlays"]).map { |item| item["id"] }

      effective = resolve_effective_standards(
        catalogs.fetch("profiles"),
        base_id,
        overlay_ids,
      )
      enforcement_plan = build_enforcement_plan(
        effective,
        catalogs.fetch("enforcement"),
      )

      {
        "schema_version" => 1,
        "repository" => {
          "root" => repository_root,
          "is_rails_application" => discovery["rails_application"],
          "nested_rails_applications" => discovery["nested_rails_applications"],
        },
        "profile_selection" => selection,
        "effective_standards" => effective,
        "enforcement_plan" => enforcement_plan,
        "runtime_context" => runtime,
        "catalog_validation" => validation,
        "warnings" => (discovery["warnings"] + selection["warnings"]).uniq,
      }
    rescue Errno::EACCES, Errno::ENOENT, Psych::Exception, KeyError, TypeError => e
      empty_report(repository_root, "discovery_error", [e.message])
    end

    private

    def load_catalogs(root)
      {
        "profiles" => load_yaml(File.join(root, PROFILE_CATALOG)),
        "standards" => load_yaml(File.join(root, STANDARDS_CATALOG)),
        "decisions" => load_yaml(File.join(root, DECISIONS_CATALOG)),
        "enforcement" => load_yaml(File.join(root, ENFORCEMENT_CATALOG)),
      }
    end

    def load_yaml(path)
      YAML.safe_load(
        File.read(path, encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
    end

    def safe_path(root, relative)
      return nil unless relative.is_a?(String) && !relative.empty?
      return nil if Pathname.new(relative).absolute?

      expanded_root = File.expand_path(root)
      expanded_path = File.expand_path(relative, expanded_root)
      return nil unless expanded_path.start_with?("#{expanded_root}#{File::SEPARATOR}")

      expanded_path
    end

    def validate_catalog_header(data, key, relative, errors)
      errors << "#{relative}: top-level value must be a mapping" unless data.is_a?(Hash)
      return unless data.is_a?(Hash)

      value = data[key]
      errors << "#{relative}: #{key} must equal 1" unless value == 1
    end

    def unique_ids(entries, key, relative, errors)
      unless entries.is_a?(Array)
        errors << "#{relative}: expected an array of entries"
        return []
      end

      ids = entries.map { |entry| entry.is_a?(Hash) ? entry[key].to_s : "" }
      errors << "#{relative}: blank #{key}" if ids.any?(&:empty?)
      duplicates = ids.reject(&:empty?).tally.select { |_id, count| count > 1 }.keys
      errors << "#{relative}: duplicate IDs: #{duplicates.sort.join(', ')}" unless duplicates.empty?
      ids.reject(&:empty?).uniq
    end

    def validate_profile_catalog(data, standard_ids, root, owner_ids, errors)
      unless data.is_a?(Hash) && data["profiles"].is_a?(Array)
        errors << "#{PROFILE_CATALOG}: profiles must be a non-empty array"
        return
      end

      base_allowed = Array(data.dig("selection", "baseProfile", "allowed"))
      overlays_allowed = Array(data.dig("selection", "capabilityOverlays", "allowed"))
      profiles = data.fetch("profiles")
      ids = unique_ids(profiles, "id", PROFILE_CATALOG, errors)
      profile_map = profiles.to_h { |profile| [profile["id"], profile] }

      errors << "#{PROFILE_CATALOG}: no base profiles declared" if base_allowed.empty?
      errors << "#{PROFILE_CATALOG}: no overlay profiles declared" if overlays_allowed.empty?
      errors << "#{PROFILE_CATALOG}: base/overlay IDs overlap" unless (base_allowed & overlays_allowed).empty?

      expected_ids = (base_allowed + overlays_allowed).sort
      errors << "#{PROFILE_CATALOG}: profile IDs do not match selection allowlists" unless ids.sort == expected_ids

      base_allowed.each do |id|
        profile = profile_map[id]
        next if profile && profile["role"] == "base_architecture"

        errors << "#{PROFILE_CATALOG}: #{id} must have role base_architecture"
      end

      overlays_allowed.each do |id|
        profile = profile_map[id]
        next if profile && profile["role"] == "capability_overlay"

        errors << "#{PROFILE_CATALOG}: #{id} must have role capability_overlay"
      end

      Array(data.dig("universalBaseline", "requiredStandards")).each do |id|
        errors << "#{PROFILE_CATALOG}: unknown universal standard #{id}" unless standard_ids.include?(id)
      end
      Array(data.dig("universalBaseline", "requiredWhenApplicable")).each do |entry|
        validate_conditional_entry(entry, PROFILE_CATALOG, standard_ids, errors)
      end

      profiles.each do |profile|
        next unless profile.is_a?(Hash)

        id = profile["id"].to_s
        owner_ids.concat(Array(profile["ownerSkills"]))
        validate_profile_rule_lists(profile, id, standard_ids, errors)

        Array(profile["extends"]).each do |parent|
          unless base_allowed.include?(parent)
            errors << "#{PROFILE_CATALOG}: #{id} extends unknown/non-base profile #{parent}"
          end
        end

        Array(profile["composesWith"]).each do |base|
          unless base_allowed.include?(base)
            errors << "#{PROFILE_CATALOG}: overlay #{id} composes with unknown/non-base profile #{base}"
          end
        end

        if profile["role"] == "capability_overlay" && Array(profile["extends"]).any?
          errors << "#{PROFILE_CATALOG}: overlay #{id} cannot extend a base profile"
        end
        if profile["role"] == "base_architecture" && Array(profile["composesWith"]).any?
          errors << "#{PROFILE_CATALOG}: base profile #{id} cannot declare composesWith"
        end
      end

      validate_profile_inheritance(profile_map, base_allowed, errors)
      validate_requirement_precedence(profile_map, errors)
    rescue NoMethodError
      errors << "#{PROFILE_CATALOG}: malformed profile entry"
    end

    def validate_profile_rule_lists(profile, id, standard_ids, errors)
      categories = {
        "requiredStandards" => "required",
        "recommendedStandards" => "recommended",
      }
      seen = {}

      categories.each do |key, _level|
        values = profile[key] || []
        unless values.is_a?(Array) && values.all? { |value| value.is_a?(String) }
          errors << "#{PROFILE_CATALOG}: #{id}.#{key} must be an array of standard IDs"
          next
        end
        values.each { |value| validate_standard_reference(value, id, standard_ids, errors, seen, key) }
      end

      conditionals = profile["conditionalStandards"] || []
      unless conditionals.is_a?(Array)
        errors << "#{PROFILE_CATALOG}: #{id}.conditionalStandards must be an array"
        return
      end

      conditionals.each do |entry|
        validate_conditional_entry(entry, "#{PROFILE_CATALOG}: #{id}", standard_ids, errors)
        next unless entry.is_a?(Hash)

        validate_standard_reference(entry["id"], id, standard_ids, errors, seen, "conditionalStandards")
      end

      if profile["role"] == "capability_overlay" && Array(profile["composesWith"]).empty?
        errors << "#{PROFILE_CATALOG}: overlay #{id} must declare at least one compatible base profile"
      end
    end

    def validate_conditional_entry(entry, relative, standard_ids, errors)
      unless entry.is_a?(Hash) && !entry["id"].to_s.empty? && !entry["when"].to_s.strip.empty?
        errors << "#{relative}: conditional rule must contain id and non-empty when"
        return
      end

      errors << "#{relative}: unknown standard #{entry['id']}" unless standard_ids.include?(entry["id"])
    end

    def validate_standard_reference(id, profile_id, standard_ids, errors, seen, category)
      unless standard_ids.include?(id)
        errors << "#{PROFILE_CATALOG}: #{profile_id} references unknown standard #{id}"
      end
      if seen.key?(id)
        errors << "#{PROFILE_CATALOG}: #{profile_id} classifies #{id} more than once (#{seen[id]}, #{category})"
      else
        seen[id] = category
      end
    end

    def validate_profile_inheritance(profile_map, base_allowed, errors)
      base_allowed.each do |id|
        visited = Set.new
        current = id

        until current.nil?
          if visited.include?(current)
            errors << "#{PROFILE_CATALOG}: inheritance cycle involving #{current}"
            break
          end
          visited.add(current)
          profile = profile_map[current]
          break unless profile

          parents = Array(profile["extends"])
          if parents.length > 1
            errors << "#{PROFILE_CATALOG}: #{current} may extend at most one base profile"
          end
          current = parents.first
        end
      end
    end

    def validate_requirement_precedence(profile_map, errors)
      profile_map.each do |id, profile|
        next unless profile["role"] == "base_architecture"

        inherited = {}
        Array(profile["extends"]).each do |parent|
          inherited = effective_profile_contributions(parent, profile_map, {})
        end

        own_profile_contributions(profile).each do |standard_id, requirement|
          previous = inherited[standard_id]
          next unless previous
          next unless REQUIREMENT_RANK.fetch(requirement["level"]) < REQUIREMENT_RANK.fetch(previous["level"])

          errors << "#{PROFILE_CATALOG}: #{id} downgrades inherited #{standard_id} " \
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

      profile = profile_map[id]
      return {} unless profile

      result = {}
      Array(profile["extends"]).each do |parent|
        effective_profile_contributions(parent, profile_map, memo).each do |rule_id, requirement|
          result[rule_id] = requirement.dup
        end
      end

      own_profile_contributions(profile).each do |rule_id, requirement|
        previous = result[rule_id]
        if !previous || REQUIREMENT_RANK.fetch(requirement["level"]) >= REQUIREMENT_RANK.fetch(previous["level"])
          result[rule_id] = requirement.dup
        end
      end

      memo[id] = result
    end

    def validate_decision_references(data, standard_ids, errors)
      return unless data.is_a?(Hash)

      Array(data["decisions"]).each do |decision|
        unless decision.is_a?(Hash) && decision["id"].to_s.match?(/\ADEC-RA-\d{3}\z/)
          errors << "#{DECISIONS_CATALOG}: decision has an invalid ID"
        end
      end
      errors << "#{DECISIONS_CATALOG}: catalog must contain decisions" if Array(data["decisions"]).empty?
      errors << "#{STANDARDS_CATALOG}: catalog must contain rules" if standard_ids.empty?
    end

    def validate_owners(owner_ids, root, errors)
      owner_ids.compact.uniq.each do |owner|
        path = safe_path(root, "skills/#{owner}/SKILL.md")
        errors << "unknown owner skill: #{owner}" unless path && File.file?(path)
      end
    end

    def validate_catalog_paths(profile_data, root, errors)
      docs = profile_data["documentation"]
      paths = profile_data["relatedCatalogs"]
      (Array(docs&.values) + Array(paths&.values)).each do |relative|
        path = safe_path(root, relative)
        errors << "catalog/document path missing or unsafe: #{relative}" unless path && File.file?(path)
      end
    end

    def validation_result(errors, catalogs)
      {
        "status" => errors.empty? ? "passed" : "failed",
        "errors" => errors,
        "counts" => {
          "standards" => Array(catalogs.dig("standards", "rules")).length,
          "decisions" => Array(catalogs.dig("decisions", "decisions")).length,
          "enforcement_rules" => Array(catalogs.dig("enforcement", "rules")).length,
          "profiles" => Array(catalogs.dig("profiles", "profiles")).length,
        },
      }
    end

    def resolve_config_path(root, config_path)
      relative = config_path || DECLARATION_FILE
      path = safe_path(root, relative)
      raise ArgumentError, "configuration path must be relative to the repository root" unless path

      path
    end

    def read_declaration(path, profile_catalog)
      return { "status" => "absent", "errors" => [] } unless File.file?(path)

      data = load_yaml(path)
      unless data.is_a?(Hash) && data["schema_version"] == 1
        return { "status" => "invalid", "errors" => ["#{DECLARATION_FILE}: schema_version must equal 1"] }
      end

      base = data["base_profile"]
      overlays = data["overlays"] || []
      rationale = data["rationale"]
      errors = []
      allowed_base = Array(profile_catalog.dig("selection", "baseProfile", "allowed"))
      allowed_overlays = Array(profile_catalog.dig("selection", "capabilityOverlays", "allowed"))
      profile_map = profile_catalog.fetch("profiles").to_h { |profile| [profile["id"], profile] }

      errors << "base_profile must be one allowed base profile" unless allowed_base.include?(base)
      errors << "overlays must be an array" unless overlays.is_a?(Array)
      errors << "rationale must be a non-empty string" unless rationale.is_a?(String) && !rationale.strip.empty?
      if overlays.is_a?(Array)
        errors << "duplicate overlays are not allowed" unless overlays.uniq == overlays
        overlays.each do |overlay|
          errors << "unknown or incompatible overlay #{overlay}" unless allowed_overlays.include?(overlay) &&
            Array(profile_map.dig(overlay, "composesWith")).include?(base)
        end
      end

      unknown = data.keys - %w[schema_version base_profile overlays rationale]
      errors << "unknown declaration key(s): #{unknown.join(', ')}" unless unknown.empty?

      {
        "status" => errors.empty? ? "valid" : "invalid",
        "base_profile" => base,
        "overlays" => overlays,
        "rationale" => rationale,
        "errors" => errors,
      }
    rescue Psych::Exception => e
      { "status" => "invalid", "errors" => ["#{DECLARATION_FILE}: invalid YAML: #{e.message.lines.first&.strip}"] }
    end

    def discover(root)
      root_app = rails_app_root?(root)
      nested_apps = nested_rails_app_roots(root)
      rails_repository = root_app || nested_apps.any?
      signals = []
      warnings = []

      if root_app
        signals << signal(
          "rails_application_root",
          "high",
          %w[Gemfile config/application.rb],
          "A Rails application root is present.",
        )
      elsif nested_apps.any?
        signals << signal(
          "nested_rails_applications",
          "high",
          nested_apps.map { |path| relative_path(root, path) },
          "Rails applications exist below the repository root; pass an application root " \
            "or declare a distributed system.",
        )
      end

      packwerk = %w[packwerk.yml packwerk.yaml].find { |name| File.file?(File.join(root, name)) }
      package_paths = Dir.glob(File.join(root, "{packages,packs}/**/package.yml"), File::FNM_EXTGLOB)
      if packwerk && package_paths.length >= 2
        signals << signal("packwerk_packages", "high", [packwerk] + relative_paths(root, package_paths),
                          "Packwerk and multiple package manifests indicate declared domain boundaries.")
      elsif packwerk || package_paths.any?
        signals << signal("partial_package_boundary", "medium",
                          [packwerk, *relative_paths(root, package_paths)].compact,
                          "A partial package boundary exists but is insufficient to confirm a modular monolith.")
      end

      archspec_path = %w[Archspec.rb archspec.rb].find { |name| File.file?(File.join(root, name)) }
      architecture_kind = nil
      if archspec_path
        content = File.read(File.join(root, archspec_path), encoding: "UTF-8")
        architecture_kind = content[/^\s*architecture\s+:([a-z0-9_]+)/, 1]
        component_count = content.scan(/^\s*component\s+:/).length
        boundary_rules = content.scan(/^\s*(?:[a-z_]+\.)?(?:cannot_use|can_only_use|cannot_call|cannot_reference_constants)\b/).length
        layered_constraints = architecture_kind == "rails" && component_count >= 4 && boundary_rules.positive?
        if architecture_kind == "vanilla_rails"
          signals << signal(
            "archspec_vanilla_rails",
            "medium",
            [archspec_path],
            "ArchSpec explicitly names the vanilla Rails architecture.",
          )
        elsif layered_constraints
          signals << signal(
            "archspec_layer_boundaries",
            "high",
            [archspec_path],
            "ArchSpec declares multiple application layers and dependency constraints.",
          )
        elsif architecture_kind == "rails"
          signals << signal("archspec_architecture", "medium", [archspec_path],
                            "ArchSpec is present but explicit layer constraints are incomplete.")
        end
      end

      engine_paths = Dir.glob(File.join(root, "{engines,components,packages}/**/lib/**/engine.rb"),
                              File::FNM_EXTGLOB)
      isolated_engines = engine_paths.select do |path|
        File.read(path, encoding: "UTF-8").match?(/isolate_namespace/)
      end
      if isolated_engines.length >= 2
        signals << signal("isolated_rails_engines", "medium", relative_paths(root, isolated_engines),
                          "Multiple isolated Rails engines indicate independently named application components.")
      end

      nested_count = nested_apps.length
      if nested_count.positive?
        signals << signal(
          "multiple_deployable_rails_apps",
          "medium",
          nested_apps.map { |path| relative_path(root, path) },
          "Multiple Rails application roots require explicit confirmation " \
            "of their system relationship.",
        )
      end

      api_paths = Dir.glob(File.join(root, "app/controllers/api/**/*.rb"))
      routes_path = File.join(root, "config/routes.rb")
      route_api = File.file?(routes_path) &&
        File.read(routes_path, encoding: "UTF-8").match?(/\bnamespace\s+:api\b|\bscope\s+:api\b/)
      api_entrypoint = api_paths.any? || route_api
      openapi_paths = %w[openapi.yml openapi.yaml openapi.json swagger.yml swagger.yaml swagger.json
                         docs/openapi.yml docs/openapi.yaml docs/openapi.json
                         docs/api/openapi.yml docs/api/openapi.yaml docs/api/openapi.json].select do |path|
        File.file?(File.join(root, path))
      end
      webhook_paths = (Dir.glob(File.join(root, "app/controllers/**/*webhook*.rb")) +
        Dir.glob(File.join(root, "app/controllers/webhooks/**/*.rb"))).uniq
      webhook_signature = webhook_paths.any? do |path|
        File.read(path, encoding: "UTF-8").match?(/signature|\bHMAC\b|verify.*payload|verify.*webhook/i)
      end

      if api_entrypoint
        signals << signal("api_entrypoint", "medium",
                          api_paths.any? ? relative_paths(root, api_paths) : ["config/routes.rb"],
                          "API controller namespace or routes exist; external consumer status is not proven.")
      end
      unless openapi_paths.empty?
        signals << signal("openapi_contract", "medium", openapi_paths,
                          "An OpenAPI/Swagger contract artifact exists.")
      end
      if webhook_signature
        signals << signal("signed_webhook_handler", "high", relative_paths(root, webhook_paths),
                          "A webhook controller includes signature or payload verification logic.")
      end

      if api_entrypoint && openapi_paths.any?
        warnings << "API/integration overlay is a candidate; confirm whether the documented API " \
          "has supported external consumers."
      elsif api_entrypoint
        warnings << "API routes alone do not prove an external API/integration platform."
      end

      {
        "rails_application" => root_app,
        "nested_rails_applications" => nested_apps.map { |path| relative_path(root, path) },
        "rails_repository" => rails_repository,
        "signals" => signals,
        "warnings" => warnings,
        "architecture_kind" => architecture_kind,
        "layered_constraints" => layered_constraints,
        "package_count" => package_paths.length,
        "isolated_engine_count" => isolated_engines.length,
        "api_entrypoint" => api_entrypoint,
        "openapi_present" => openapi_paths.any?,
        "signed_webhook_handler" => webhook_signature,
      }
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
      {
        "id" => id,
        "confidence" => confidence,
        "paths" => paths,
        "interpretation" => interpretation,
      }
    end

    def resolve_selection(discovery, declaration, profile_catalog)
      warnings = discovery["warnings"].dup
      candidates = []
      base = nil
      overlays = []
      status = nil

      if declaration["status"] == "valid"
        base_id = declaration["base_profile"]
        base = {
          "id" => base_id,
          "source" => "declared",
          "confidence" => "high",
          "rationale" => declaration["rationale"],
        }
        overlays = declaration["overlays"].map do |id|
          { "id" => id, "source" => "declared", "confidence" => "high" }
        end

        detected = detected_base_candidate(discovery)
        conflicts = []
        if detected && profile_is_descendant?(detected["id"], base_id, profile_catalog)
          conflicts << {
            "type" => "declared_profile_is_less_specific_than_detected_boundary",
            "declared" => base_id,
            "detected" => detected["id"],
          }
          warnings << "Declared base profile #{base_id} conflicts with stronger repository " \
            "boundary evidence for #{detected['id']}."
        end
        status = conflicts.any? ? "declared_conflict" : "declared"
      elsif !discovery["rails_repository"]
        status = "not_rails_application"
        conflicts = []
      elsif discovery["nested_rails_applications"].any?
        status = "ambiguous"
        conflicts = [{ "type" => "multiple_rails_application_roots",
                       "paths" => discovery["nested_rails_applications"] }]
        candidates << {
          "id" => "distributed-rails-system",
          "confidence" => "medium",
          "reason" => "Multiple independently bootable Rails application roots were found; " \
            "their relationship must be confirmed.",
        }
        warnings << "Select an application root or add a repository-level " \
          ".rails-architecture.yml declaration to resolve the multi-application topology."
      else
        detected = detected_base_candidate(discovery)
        if detected
          base = detected.merge("source" => "inferred")
          status = "inferred"
          candidates << detected
        else
          base = {
            "id" => "vanilla-rails-monolith",
            "source" => "provisional_fallback",
            "confidence" => "low",
            "rationale" => "A Rails application root exists, but no declared package/layer boundary was detected.",
          }
          status = "provisional"
          candidates << base
          warnings << "Vanilla Rails is a provisional fallback, not proof that the application " \
            "has no undocumented architecture boundaries."
        end
        conflicts = []
      end

      overlay_candidate = if discovery["signed_webhook_handler"]
                            { "id" => "rails-api-integration-platform", "confidence" => "high",
                              "reason" => "A signed webhook handler was detected." }
                          elsif discovery["api_entrypoint"] && discovery["openapi_present"]
                            {
                              "id" => "rails-api-integration-platform",
                              "confidence" => "medium",
                              "reason" => "API routes and an OpenAPI contract exist; " \
                                "confirm external consumer obligations.",
                            }
                          elsif discovery["api_entrypoint"]
                            { "id" => "rails-api-integration-platform", "confidence" => "low",
                              "reason" => "API routes exist, but external consumer status is not proven." }
                          end

      if declaration["status"] != "valid" && overlay_candidate
        if overlay_candidate["confidence"] == "high"
          overlays << overlay_candidate.merge("source" => "inferred")
        else
          candidates << overlay_candidate.merge("kind" => "overlay_candidate")
        end
      end

      {
        "status" => status,
        "base_profile" => base,
        "overlays" => overlays,
        "candidate_profiles" => candidates,
        "signals" => discovery["signals"],
        "conflicts" => conflicts,
        "warnings" => warnings.uniq,
      }
    end

    def detected_base_candidate(discovery)
      if discovery["package_count"] >= 2
        { "id" => "modular-monolith", "confidence" => "high",
          "rationale" => "Packwerk and multiple package manifests declare bounded package structure." }
      elsif discovery["isolated_engine_count"] >= 2
        { "id" => "modular-monolith", "confidence" => "medium",
          "rationale" => "Multiple isolated Rails engines were detected; confirm bounded-context ownership." }
      elsif discovery["layered_constraints"]
        { "id" => "layered-rails-application", "confidence" => "high",
          "rationale" => "ArchSpec declares a layered Rails architecture." }
      elsif discovery["architecture_kind"] == "vanilla_rails"
        { "id" => "vanilla-rails-monolith", "confidence" => "medium",
          "rationale" => "ArchSpec explicitly declares the vanilla Rails architecture." }
      end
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
      if base_id
        profile_chain(base_id, profile_map).each do |profile|
          apply_profile_requirements(merged, profile)
        end
      end
      overlay_ids.each do |overlay_id|
        apply_profile_requirements(merged, profile_map.fetch(overlay_id))
      end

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

    def profile_chain(id, profile_map, visited = Set.new)
      return [] if id.nil?
      raise ArgumentError, "profile inheritance cycle at #{id}" if visited.include?(id)

      profile = profile_map.fetch(id)
      visited.add(id)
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
      entry = merged[id] ||= {
        "level" => level,
        "conditions" => [],
        "sources" => [],
      }

      current_rank = REQUIREMENT_RANK.fetch(entry["level"])
      incoming_rank = REQUIREMENT_RANK.fetch(level)
      if incoming_rank > current_rank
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

    def empty_report(root, status, errors)
      {
        "schema_version" => 1,
        "repository" => { "root" => root, "is_rails_application" => false,
                          "nested_rails_applications" => [] },
        "profile_selection" => {
          "status" => status,
          "base_profile" => nil,
          "overlays" => [],
          "candidate_profiles" => [],
          "signals" => [],
          "conflicts" => [],
          "warnings" => errors,
        },
        "effective_standards" => [],
        "enforcement_plan" => [],
        "warnings" => errors,
      }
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
