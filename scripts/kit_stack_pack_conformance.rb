# frozen_string_literal: true

# scripts/kit_stack_pack_conformance.rb
#
# Structural conformance for the stack pack this repository ships to the kit
# (agentic-sdlc-kit). The kit's zod schema (packages/contracts/src/stack-pack/manifest.ts)
# is the authority. This script mirrors its strict shape so that bin/validate fails fast
# in this repository without a Node toolchain. The kit's own loader is the final check:
# `kit packs install` must admit the pack (see the kit-pack-conformance CI job).
#
# Refuses, fail-closed:
#   - unknown top-level or codeIntelligence keys (the kit schema is strict);
#   - an id that does not equal the directory name (the kit's loader refuses id-mismatch);
#   - a detection stack or a `when` tool that the pack does not declare;
#   - a supersedes entry that names one of the pack's own stacks;
#   - argv that is not a non-empty array of non-empty strings;
#   - the retired stack-pack/manifest.yml, which must not come back.

require "yaml"

module KitStackPackConformance
  PACK_DIR_NAME = "agentic-rails-pack"
  TOP_LEVEL_KEYS = %w[
    schemaVersion id name description version stacks aliases kitCompatibility
    dependsOn supersedes order detection tools commands codeIntelligence
    skills references templates ruleSets
  ].freeze
  CODE_INTELLIGENCE_KEYS = %w[
    provider serverId failOpen requireFreshRevision health optional
  ].freeze
  HEALTH_KEYS = %w[tool schemaVersion okStatus label].freeze
  KEBAB = /\A[a-z][a-z0-9-]*\z/
  SEMVER = /\A\d+\.\d+\.\d+\z/
  STEPS = %w[test lint typecheck build].freeze

  # Each check returns an array of error strings for one section of pack.yml.
  module Checks
    module_function

    def identity(pack, dir_name)
      errors = []
      errors << "schemaVersion must be 1" unless pack["schemaVersion"] == 1
      errors.concat(id_errors(pack["id"], dir_name))
      errors << "version #{pack['version'].inspect} must be semver" unless semver?(pack["version"])
      errors.concat(non_empty_strings(pack, %w[name description kitCompatibility]))
    end

    def stacks(pack)
      list = Array(pack["stacks"])
      return [] if !list.empty? && list.all? { |stack| kebab?(stack) }

      ["stacks must be a non-empty list of kebab-case ids"]
    end

    def stack_links(pack)
      declared = Array(pack["stacks"])
      detection_errors(pack, declared) + supersedes_errors(pack, declared)
    end

    def commands(pack)
      commands = pack.fetch("commands", {})
      return ["commands must be a mapping"] unless commands.is_a?(Hash)

      tools = tool_ids(pack)
      unknown_keys(commands.keys, STEPS, "commands") +
        STEPS.flat_map { |step| step_errors(step, commands[step], tools) }
    end

    def code_intelligence(intel)
      return ["codeIntelligence must be a mapping"] unless intel.is_a?(Hash)

      errors = unknown_keys(intel.keys, CODE_INTELLIGENCE_KEYS, "codeIntelligence")
      errors + health_errors(intel["health"]) + provider_errors(intel["provider"])
    end

    def unknown_keys(keys, allowed, where)
      (keys.map(&:to_s) - allowed).map { |key| "unknown key #{key.inspect} in #{where}" }
    end

    def kebab?(value)
      value.is_a?(String) && KEBAB.match?(value)
    end

    def semver?(value)
      value.is_a?(String) && SEMVER.match?(value)
    end

    def id_errors(id, dir_name)
      errors = []
      errors << "id #{id.inspect} must be kebab-case" unless kebab?(id)
      unless id == dir_name
        errors << "id #{id.inspect} must equal the directory name #{dir_name.inspect}"
      end
      errors
    end

    def non_empty_strings(pack, keys)
      keys.reject { |key| pack[key].is_a?(String) && !pack[key].empty? }
          .map { |key| "#{key} must be a non-empty string" }
    end

    def detection_errors(pack, declared)
      Array(pack["detection"]).each_with_index.filter_map do |rule, i|
        stack = rule.is_a?(Hash) ? rule["stack"] : nil
        next if declared.include?(stack)

        "detection[#{i}].stack #{stack.inspect} is not declared in stacks"
      end
    end

    def supersedes_errors(pack, declared)
      Array(pack["supersedes"]).flat_map do |stack|
        errors = []
        if declared.include?(stack)
          errors << "supersedes #{stack.inspect} names one of this pack's own stacks"
        end
        errors << "supersedes #{stack.inspect} must be kebab-case" unless kebab?(stack)
        errors
      end
    end

    def tool_ids(pack)
      Array(pack["tools"]).filter_map { |tool| tool["id"] if tool.is_a?(Hash) }
    end

    def step_errors(step, entries, tools)
      Array(entries).each_with_index.flat_map do |entry, i|
        where = "commands.#{step}[#{i}]"
        next ["#{where} must be a mapping"] unless entry.is_a?(Hash)

        argv_errors(entry["argv"], where) + when_errors(entry["when"], tools, where)
      end
    end

    def argv_errors(argv, where)
      return ["#{where}.argv must be a non-empty array"] unless argv.is_a?(Array) && !argv.empty?
      return [] if argv.all? { |arg| arg.is_a?(String) && !arg.empty? }

      ["#{where}.argv must contain only non-empty strings"]
    end

    def when_errors(when_tool, tools, where)
      return [] unless when_tool && !tools.include?(when_tool)

      ["#{where}.when #{when_tool.inspect} names no declared tool"]
    end

    def health_errors(health)
      return [] unless health.is_a?(Hash)

      unknown_keys(health.keys, HEALTH_KEYS, "codeIntelligence.health")
    end

    def provider_errors(provider)
      return [] if kebab?(provider)

      ["codeIntelligence.provider must be kebab-case"]
    end
  end

  module_function

  # Returns an array of error strings. An empty array means the pack conforms.
  def errors_for(pack, dir_name:)
    return ["pack must parse to a mapping, got #{pack.class}"] unless pack.is_a?(Hash)

    errors = Checks.unknown_keys(pack.keys, TOP_LEVEL_KEYS, "top level")
    errors += Checks.identity(pack, dir_name)
    errors += Checks.stacks(pack)
    errors += Checks.stack_links(pack)
    errors += Checks.commands(pack)
    errors += Checks.code_intelligence(pack["codeIntelligence"]) if pack.key?("codeIntelligence")
    errors
  end

  def run(root)
    retired = File.join(root, "stack-pack", "manifest.yml")
    if File.exist?(retired)
      return ["retired stack-pack/manifest.yml is present; the kit reads only pack.yml"]
    end

    path = File.join(root, "stack-pack", PACK_DIR_NAME, "pack.yml")
    return ["missing #{path}"] unless File.file?(path)

    errors_for(parse(path), dir_name: PACK_DIR_NAME)
  rescue Psych::SyntaxError, Psych::DisallowedClass, Psych::BadAlias => e
    ["pack.yml does not parse: #{e.message}"]
  end

  def parse(path)
    YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
  end
end

if $PROGRAM_NAME == __FILE__
  root = File.expand_path("..", __dir__)
  errors = KitStackPackConformance.run(root)
  if errors.empty?
    puts "kit stack pack conformance: ok " \
         "(stack-pack/#{KitStackPackConformance::PACK_DIR_NAME}/pack.yml)"
  else
    errors.each { |error| warn "kit stack pack conformance: #{error}" }
    exit 1
  end
end
