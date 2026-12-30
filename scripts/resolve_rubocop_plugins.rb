#!/usr/bin/env ruby
# frozen_string_literal: true

# Dependency-aware RuboCop plugin resolver.
#
# Reads a target project's Gemfile.lock, detects the frameworks and libraries
# actually present, and resolves the applicable RuboCop plugins from
# data/rubocop/plugins.yml. The catalog is not an installation list: selection
# follows applicability, and every registry entry is accounted for in the
# report so an expected plugin can never be silently skipped.
#
# The resolver is static: it never installs gems, never modifies the target
# repository, and never executes the target's tools. Version compatibility is
# verified against the lockfile's own recorded dependency constraints, and the
# plugins: vs require: loading directive is decided from verified registry
# metadata, from the locked RuboCop version (the plugins: directive needs
# RuboCop 1.72+), from per-plugin floors (rubocop-rails is pluginfied from
# 2.30), and, when the script runs under the target's bundle, from the
# installed gem's own `default_lint_roller_plugin` metadata.
#
# Exit codes follow the repository's gate standard:
#   0 - resolution complete; no policy violation above the selected strictness
#   2 - policy violation (missing required plugin under --strict, an
#       incompatible plugin/RuboCop combination, or a registry/config defect
#       under --self-check)
#   1 - environment malfunction (missing lockfile, unparseable registry)
#
# Usage:
#   ruby scripts/resolve_rubocop_plugins.rb [--root PATH] [--registry PATH]
#        [--lockfile PATH] [--format text|json] [--strict] [--self-check]

require "optparse"
require "yaml"
require "json"
require "digest"

SCRIPT_ROOT = File.expand_path("..", __dir__)
DEFAULT_REGISTRY = File.join(SCRIPT_ROOT, "data", "rubocop", "plugins.yml")

EXIT_OK = 0
EXIT_ENVIRONMENT = 1
EXIT_VIOLATION = 2

SCHEMA_VERSION = 1
REGISTRY_VERSION = 2
PLUGINS_DIRECTIVE_FLOOR = Gem::Version.new("1.72")
SEVERITIES = %w[required advisory opt_in replacement].freeze
PLUGIN_API_VALUES = [true, false, "unverified"].freeze
KNOWN_SIGNALS = %w[rakefile gemspec chef_metadata].freeze
SPEC_SECTIONS = %w[GEM GIT PATH GEMSPEC].freeze
STATUS_GROUPS = %w[advisory opt_in replacement].freeze
LOADABLE_GROUPS = %w[selected advisory opt_in replacement].freeze

# A registry or input defect that the entry point reports as exit code 1.
class ResolverEnvironmentError < StandardError; end

# State accumulated while scanning one Gemfile.lock.
LockfileState = Struct.new(:gems, :rubocop_requirements, :ruby_version, :section, :current_gem)

def default_options
  {
    root: Dir.pwd,
    registry: DEFAULT_REGISTRY,
    lockfile: nil,
    format: "text",
    strict: false,
    self_check: false,
  }
end

def parse_arguments(args)
  options = default_options
  banner = "usage: ruby scripts/resolve_rubocop_plugins.rb [--root PATH] [--registry PATH] " \
           "[--lockfile PATH] [--format text|json] [--strict] [--self-check]"
  parser = OptionParser.new do |opts|
    opts.banner = banner
    register_path_options(opts, options)
    register_mode_options(opts, options)
  end
  parser.parse!(args)
  options
end

def register_path_options(opts, options)
  opts.on("--root PATH", "Project root to resolve (default: working directory)") do |value|
    options[:root] = File.expand_path(value)
  end
  opts.on("--registry PATH", "Plugin registry YAML (default: this pack's data/rubocop/plugins.yml)") do |value|
    options[:registry] = File.expand_path(value)
  end
  opts.on("--lockfile PATH", "Explicit Gemfile.lock path (default: ROOT/Gemfile.lock)") do |value|
    options[:lockfile] = File.expand_path(value)
  end
end

def register_mode_options(opts, options)
  opts.on("--format FORMAT", %w[text json], "Output format: text or json (default: text)") do |value|
    options[:format] = value
  end
  opts.on("--strict", "Treat missing required plugins as violations (CI and gate mode)") do
    options[:strict] = true
  end
  opts.on("--self-check", "Validate the registry and this repository's own lockfile/config consistency") do
    options[:self_check] = true
  end
end

# Lockfile parsing -----------------------------------------------------------

def parse_lockfile(path)
  state = LockfileState.new({}, {}, nil, nil, nil)
  File.read(path, encoding: "UTF-8").each_line { |line| parse_lockfile_line(line, state) }
  { "gems" => state.gems, "rubocop_requirements" => state.rubocop_requirements,
    "ruby_version" => state.ruby_version }
end

def parse_lockfile_line(line, state)
  if lockfile_section_header?(line)
    state.section = line.strip
    state.current_gem = nil
    return
  end

  if state.section == "RUBY VERSION"
    state.ruby_version ||= line[/\bruby (\d+(?:\.\d+){1,3})/, 1]
  elsif SPEC_SECTIONS.include?(state.section)
    parse_spec_line(line, state)
  end
end

def lockfile_section_header?(line)
  line.match?(/\A[A-Z][A-Z ]*\n\z/)
end

def parse_spec_line(line, state)
  if line.match?(/\A    [^ ]/)
    record_gem_line(line, state)
  elsif line.match?(/\A {6}/) && state.current_gem
    record_rubocop_requirement(line, state)
  end
end

def record_gem_line(line, state)
  match = line.strip.match(/\A([a-zA-Z0-9_.-]+) \(([^)]+)\)\z/)
  return unless match

  state.current_gem = match[1]
  state.gems[match[1]] = match[2].split.first
end

def record_rubocop_requirement(line, state)
  dependency = line.strip.match(/\Arubocop \(([^)]+)\)\z/)
  state.rubocop_requirements[state.current_gem] = dependency[1] if dependency
end

# Registry loading and validation --------------------------------------------

def load_registry(path)
  raw = File.read(path, encoding: "UTF-8")
  registry = YAML.safe_load(raw, permitted_classes: [], aliases: false)
  raise(ResolverEnvironmentError, "registry top level must be a mapping") unless registry.is_a?(Hash)

  registry
rescue Errno::ENOENT
  raise(ResolverEnvironmentError, "registry not found: #{path}")
rescue Psych::Exception => e
  raise(ResolverEnvironmentError, "unparseable registry #{path}: #{e.message.lines.first&.strip}")
end

def plugin_entries(registry)
  %w[official third_party].flat_map { |section| Array(registry[section]) }
end

def registry_errors(registry)
  errors = ["version must be #{REGISTRY_VERSION}"] unless registry["version"] == REGISTRY_VERSION
  errors ||= []
  errors.concat(core_errors(registry))
  errors.concat(duplicate_name_errors(registry))
  plugin_entries(registry).each { |entry| errors.concat(entry_errors(entry)) }
  errors.compact
end

def core_errors(registry)
  core = Array(registry["core"])
  return [] if core.size == 1 && !core.first.nil? && core.first["name"] == "rubocop"

  ["core must catalogue exactly rubocop"]
end

def duplicate_name_errors(registry)
  names = plugin_entries(registry).map { |entry| entry["name"] }
  duplicates = names.tally.select { |_name, count| count > 1 }.keys
  duplicates.empty? ? [] : ["duplicate plugin name(s): #{duplicates.join(', ')}"]
end

def entry_errors(entry)
  name = entry["name"]
  errors = identity_errors(entry, name)
  errors.concat(detection_errors(entry, name))
  errors.concat(loading_errors(entry, name))
  errors.concat(provenance_errors(entry, name))
  errors
end

def identity_errors(entry, name)
  errors = []
  errors << "#{name}: missing or invalid name" unless name.is_a?(String) && !name.empty?
  errors << "#{name}: missing purpose" unless entry["purpose"].is_a?(String) && !entry["purpose"].empty?
  errors
end

def detection_errors(entry, name)
  detection = entry["detection"]
  return ["#{name}: detection must be a mapping"] unless detection.is_a?(Hash)

  errors = [severity_error(detection, name)].compact
  errors << "#{name}: detection.gems must be a list of gem names" unless
    detection["gems"].nil? || detection["gems"].is_a?(Array)
  errors.concat(signal_errors(detection, name))
  errors
end

def severity_error(detection, name)
  return nil if SEVERITIES.include?(detection["severity"])

  "#{name}: detection.severity must be one of #{SEVERITIES.join('/')}"
end

def signal_errors(detection, name)
  unknown_signals = Array(detection["signals"]) - KNOWN_SIGNALS
  return [] if unknown_signals.empty?

  ["#{name}: unknown signal(s) #{unknown_signals.join(', ')}"]
end

def loading_errors(entry, name)
  loading = entry["loading"]
  return ["#{name}: loading.plugin_api must be one of #{PLUGIN_API_VALUES.inspect}"] unless loading.is_a?(Hash)
  return [] if PLUGIN_API_VALUES.include?(loading["plugin_api"])

  ["#{name}: loading.plugin_api must be one of #{PLUGIN_API_VALUES.inspect}"]
end

def provenance_errors(entry, name)
  errors = []
  verified = entry["verified_at"]
  errors << "#{name}: verified_at must be a quoted YYYY-MM-DD date string" unless
    verified.is_a?(String) && verified.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  source = entry["source_url"]
  errors << "#{name}: source_url must be an https URL" unless source.nil? || source.start_with?("https://")
  errors
end

# Signal and applicability resolution ----------------------------------------

def signal_present?(root, signal)
  case signal
  when "rakefile"
    File.file?(File.join(root, "Rakefile")) || !Dir[File.join(root, "lib", "tasks", "*.rake")].empty?
  when "gemspec"
    !Dir[File.join(root, "*.gemspec")].empty?
  when "chef_metadata"
    File.file?(File.join(root, "metadata.rb"))
  else
    false
  end
end

def installed_plugin_api?(name)
  specification = Gem::Specification.find_by_name(name)
  specification.metadata.key?("default_lint_roller_plugin")
rescue Gem::LoadError
  false
end

def loading_directive(name, plugin, locked_version, rubocop_version)
  return nil if locked_version.nil?

  if rubocop_version && Gem::Version.new(rubocop_version) < PLUGINS_DIRECTIVE_FLOOR
    return { "directive" => "require",
             "notes" => ["RuboCop #{rubocop_version} predates the plugins: directive (1.72+); " \
                         "load via require:"] }
  end

  floor = plugin.dig("loading", "plugin_api_floor")
  if floor && Gem::Version.new(locked_version) < Gem::Version.new(floor)
    return { "directive" => "require",
             "notes" => ["#{name} #{locked_version} predates its plugin API floor #{floor}; " \
                         "load via require:"] }
  end

  directive_for_plugin_api(name, plugin.dig("loading", "plugin_api"))
end

def directive_for_plugin_api(name, plugin_api)
  case plugin_api
  when true
    { "directive" => "plugins", "notes" => [] }
  when "unverified"
    directive_for_unverified(name)
  else
    { "directive" => "require", "notes" => ["plugin does not support the plugin API; load via require:"] }
  end
end

def directive_for_unverified(name)
  return { "directive" => "plugins", "notes" => ["plugin API confirmed from installed gem metadata"] } if
    installed_plugin_api?(name)

  { "directive" => "require",
    "notes" => ["plugin API unverified; require: is universally compatible - confirm gem metadata " \
                "default_lint_roller_plugin before switching to plugins:"] }
end

def resolve_entry(entry, lockfile, root)
  detection = entry["detection"]
  locked_version = lockfile["gems"][entry["name"]]
  result = {
    "name" => entry["name"],
    "severity" => detection["severity"],
    "reason" => detection["reason"],
    "locked_version" => locked_version,
    "applicable" => applicable?(detection, lockfile, root),
    "status" => status_for(detection["severity"], applicable?(detection, lockfile, root), locked_version),
  }
  attach_loading(result, entry, lockfile)
end

def applicable?(detection, lockfile, root)
  return true if detection["always_applicable"]

  gem_hit = Array(detection["gems"]).any? { |gem| lockfile["gems"].key?(gem) }
  signal_hit = Array(detection["signals"]).any? { |signal| signal_present?(root, signal) }
  gem_hit || signal_hit
end

def status_for(severity, applicable, locked_version)
  return "opt_in" if severity == "opt_in"
  return "not_applicable" unless applicable

  case severity
  when "required" then locked_version ? "satisfied" : "missing"
  when "advisory" then "advisory"
  else "replacement"
  end
end

def attach_loading(result, entry, lockfile)
  return result if result["locked_version"].nil?

  directive = loading_directive(result["name"], entry, result["locked_version"], lockfile["gems"]["rubocop"])
  result["loading"] = directive["directive"]
  result["notes"] = directive["notes"]
  result
end

def constraint_violations(lockfile)
  rubocop_version = lockfile["gems"]["rubocop"]
  return [] if rubocop_version.nil?

  version = Gem::Version.new(rubocop_version)
  lockfile["rubocop_requirements"].filter_map do |name, requirement|
    next if lockfile["gems"][name].nil?

    unsatisfied_requirement(name, requirement, version, lockfile["gems"][name])
  end
end

def unsatisfied_requirement(name, requirement, version, locked_version)
  parsed = Gem::Requirement.new(*requirement.split(",").map(&:strip))
  return nil if parsed.satisfied_by?(version)

  { "name" => name, "locked_version" => locked_version, "rubocop" => version.to_s,
    "requirement" => requirement }
end

def resolve(registry, root, lockfile)
  entries = plugin_entries(registry).map { |entry| resolve_entry(entry, lockfile, root) }
  report = base_report(registry, root, lockfile)
  attach_selections(report, entries)
  finalize_report(report, entries)
end

def base_report(registry, root, lockfile)
  {
    "schema_version" => SCHEMA_VERSION,
    "root" => root,
    "ruby_version" => lockfile["ruby_version"],
    "rails_version" => lockfile["gems"]["rails"],
    "rubocop" => rubocop_state(lockfile),
    "incompatible" => constraint_violations(lockfile),
    "registry" => registry_state(registry),
  }
end

def attach_selections(report, entries)
  report["selected"] = entries.select { |entry| entry["severity"] == "required" && entry["applicable"] }
  report["missing"] = report["selected"].select { |entry| entry["status"] == "missing" }
  STATUS_GROUPS.each { |group| report[group] = group_entries(entries, group) }
end

def finalize_report(report, entries)
  clean = report["missing"].empty? && report["incompatible"].empty?
  report["status"] = clean ? "ok" : "violations"
  report["coverage"] = entries.map { |entry| entry["name"] }.sort
  report["generated_config"] = {
    "plugins" => named(entries, "plugins"),
    "require" => named(entries, "require"),
  }
  report["resolution_digest"] = Digest::SHA256.hexdigest(JSON.generate(report))
  report
end

def registry_state(registry)
  {
    "observed_rubocop_docs_version" => registry.dig("source", "observed_rubocop_docs_version"),
    "official" => Array(registry["official"]).length,
    "third_party" => Array(registry["third_party"]).length,
  }
end

def rubocop_state(lockfile)
  locked_version = lockfile["gems"]["rubocop"]
  plugin_api = !locked_version.nil? && Gem::Version.new(locked_version) >= PLUGINS_DIRECTIVE_FLOOR
  { "locked_version" => locked_version, "plugin_api_available" => plugin_api }
end

def group_entries(entries, group)
  entries.select { |entry| entry["status"] == group }.sort_by { |entry| entry["name"] }
end

def named(entries, directive)
  entries.select { |entry| entry["loading"] == directive }.map { |entry| entry["name"] }.sort
end

def resolve_exit_status(report, strict)
  return EXIT_VIOLATION if report["incompatible"].any?
  return EXIT_VIOLATION if strict && !report["missing"].empty?

  EXIT_OK
end

# Text rendering -------------------------------------------------------------

def render_text(report)
  lines = render_header(report)
  lines.concat(render_body(report))
  lines << "  Coverage: #{report['coverage'].length} registry plugins accounted for."
  lines << "  Resolution digest: #{report['resolution_digest']}"
  lines.join("\n")
end

def render_body(report)
  lines = render_selected(report)
  lines.concat(render_missing(report["missing"]))
  lines.concat(render_groups(report))
  lines.concat(render_incompatible(report["incompatible"]))
  lines
end

def render_header(report)
  docs = report.dig("registry", "observed_rubocop_docs_version")
  official = report.dig("registry", "official")
  third_party = report.dig("registry", "third_party")
  version = report.dig("rubocop", "locked_version")
  api_state = report.dig("rubocop", "plugin_api_available") ? "available" : "unavailable"
  ["RuboCop plugin resolution",
   "  root: #{report['root']}",
   "  registry: docs #{docs} (#{official} official, #{third_party} third-party)",
   "  rubocop: #{version} (plugin API #{api_state})"]
end

def render_selected(report)
  satisfied = report["selected"].select { |entry| entry["status"] == "satisfied" }
  return ["  Selected (required): none satisfied"] if satisfied.empty?

  ["  Selected (required):"] + satisfied.map do |entry|
    "    #{entry['name']} #{entry['locked_version']}  load: #{entry['loading']}  reason: #{entry['reason']}"
  end
end

def render_missing(missing)
  return [] if missing.empty?

  ["  Missing (required):"] + missing.map do |entry|
    "    #{entry['name']}  reason: #{entry['reason']}  action: add the gem, then load per generated_config"
  end
end

def render_groups(report)
  STATUS_GROUPS.flat_map do |group|
    next [] if report[group].empty?

    ["  #{group.capitalize}:"] + report[group].map { |entry| "    #{entry['name']}  #{entry['reason']}" }
  end
end

def render_incompatible(incompatible)
  return ["  Incompatible: none"] if incompatible.empty?

  ["  Incompatible:"] + incompatible.map do |entry|
    "    #{entry['name']} #{entry['locked_version']}: needs rubocop #{entry['requirement']}, has #{entry['rubocop']}"
  end
end

# Self-check -----------------------------------------------------------------

def config_plugins(path)
  config = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
  Array(config["plugins"])
end

def self_check(registry, options)
  lockfile = parse_lockfile(File.join(SCRIPT_ROOT, "Gemfile.lock"))
  report = resolve(registry, SCRIPT_ROOT, lockfile)
  configured = config_plugins(File.join(SCRIPT_ROOT, ".rubocop.yml"))
  errors = registry_errors(registry) + config_consistency_errors(registry, report, lockfile, configured)
  report_self_check(options, report, errors)
  warn("#{errors.length} self-check error(s)") if errors.any? && options[:format] == "text"
  exit(errors.empty? ? EXIT_OK : EXIT_VIOLATION)
end

def report_self_check(options, report, errors)
  if options[:format] == "json"
    puts(JSON.pretty_generate(self_check_payload(report, errors)))
  else
    puts(render_text(report))
    puts("")
    errors.each { |error| warn("ERROR: #{error}") }
    puts("RuboCop plugin resolver self-check passed.") if errors.empty?
  end
end

def self_check_payload(report, errors)
  {
    "status" => errors.empty? ? "ok" : "violations",
    "checks" => %w[registry lockfile_consistency config_consistency],
    "errors" => errors,
    "resolution" => report,
  }
end

def config_consistency_errors(registry, report, lockfile, configured)
  known = plugin_entries(registry).map { |entry| entry["name"] } + ["rubocop"]
  errors = unknown_plugin_errors(configured, known)
  errors.concat(unlocked_plugin_errors(configured, lockfile))
  errors.concat(directive_errors(report, configured))
  errors
end

def unknown_plugin_errors(configured, known)
  unknown = configured - known
  return [] if unknown.empty?

  ["configured plugin(s) missing from the registry: #{unknown.join(', ')}"]
end

def unlocked_plugin_errors(configured, lockfile)
  unlocked = configured.reject { |name| lockfile["gems"].key?(name) }
  return [] if unlocked.empty?

  ["configured plugin(s) absent from Gemfile.lock: #{unlocked.join(', ')}"]
end

def directive_errors(report, configured)
  loadable = LOADABLE_GROUPS.flat_map { |group| report[group] }
  loadable.select { |entry| configured.include?(entry["name"]) }
          .reject { |entry| entry["loading"] == "plugins" }
          .map { |entry| "configured plugin #{entry['name']} cannot load via plugins: (#{entry['notes'].join(' ')})" }
end

# Entry point ----------------------------------------------------------------

def environment_failure(message, format)
  if format == "json"
    puts(JSON.pretty_generate("schema_version" => SCHEMA_VERSION, "status" => "environment_error",
                              "error" => message))
  else
    warn("ERROR: #{message}")
  end
  exit(EXIT_ENVIRONMENT)
end

def resolve_project(registry, options)
  lockfile = load_target_lockfile(options)
  report = resolve(registry, options[:root], lockfile)
  if options[:format] == "json"
    puts(JSON.pretty_generate(report))
  else
    puts(render_text(report))
    report["missing"].each { |entry| warn("missing required plugin: #{entry['name']}") }
  end
  exit(resolve_exit_status(report, options[:strict]))
end

def load_target_lockfile(options)
  lockfile_path = options[:lockfile] || File.join(options[:root], "Gemfile.lock")
  unless File.file?(lockfile_path)
    environment_failure("no Gemfile.lock under #{options[:root]} (pass --lockfile for a custom path)",
                        options[:format])
  end

  lockfile = parse_lockfile(lockfile_path)
  if lockfile["gems"].empty?
    environment_failure("no gem specifications found in #{lockfile_path} (not a Bundler lockfile?)",
                        options[:format])
  end
  lockfile
end

begin
  arguments = parse_arguments(ARGV)
  registry = load_registry(arguments[:registry])
  registry_errors(registry).each do |error|
    environment_failure("registry defect: #{error}", arguments[:format])
  end

  if arguments[:self_check]
    self_check(registry, arguments)
  else
    resolve_project(registry, arguments)
  end
rescue StandardError => e
  environment_failure(e.message, arguments ? arguments[:format] : "text")
end
