#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"

ROOT = File.expand_path("..", __dir__)
manifest = YAML.safe_load(
  File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"),
  permitted_classes: [],
  aliases: false
)

skills = manifest.fetch("skills").keys.to_set
paths = manifest.fetch("patterns").values.flat_map do |entry|
  entry.fetch("paths")
end
patterns = paths.to_set do |path|
  path.delete_prefix("patterns/").delete_suffix(".md")
end
pattern_names = patterns.to_set { |path| File.basename(path) }
errors = []

runner = manifest.fetch("runner", {})
%w[command result_schema documentation].each do |key|
  errors << "manifest runner missing #{key}" if runner[key].to_s.empty?
end

benchmark_manifest = manifest.fetch("benchmarks", {})
benchmark_manifest.each do |name, entry|
  required_benchmark_keys = %w[fixture_registry fixture_root verifier campaign_documentation comparison_schema
                               campaign_result_schema campaign_manifest adapter_protocol]
  required_benchmark_keys.each do |key|
    errors << "benchmark #{name} missing #{key}" if entry[key].to_s.empty?
  end

  registry_path = File.join(ROOT, entry["fixture_registry"].to_s)
  fixtures_root = File.join(ROOT, entry["fixture_root"].to_s)
  verifier_path = File.join(ROOT, entry["verifier"].to_s)

  unless File.file?(registry_path)
    errors << "benchmark #{name} fixture registry missing #{entry['fixture_registry']}"
  end
  unless Dir.exist?(fixtures_root)
    errors << "benchmark #{name} fixture root missing #{entry['fixture_root']}"
  end
  unless File.file?(verifier_path)
    errors << "benchmark #{name} verifier missing #{entry['verifier']}"
  end
  unless File.file?(File.join(ROOT, entry["campaign_documentation"].to_s))
    errors << "benchmark #{name} campaign documentation missing #{entry['campaign_documentation']}"
  end
  unless File.file?(File.join(ROOT, entry["comparison_schema"].to_s))
    errors << "benchmark #{name} comparison schema missing #{entry['comparison_schema']}"
  end
  unless File.file?(File.join(ROOT, entry["campaign_result_schema"].to_s))
    errors << "benchmark #{name} campaign result schema missing #{entry['campaign_result_schema']}"
  end
  unless File.file?(File.join(ROOT, entry["campaign_manifest"].to_s))
    errors << "benchmark #{name} campaign manifest missing #{entry['campaign_manifest']}"
  end
  unless File.file?(File.join(ROOT, entry["adapter_protocol"].to_s))
    errors << "benchmark #{name} adapter protocol missing #{entry['adapter_protocol']}"
  end

  next unless File.file?(registry_path)

  begin
    registry = YAML.safe_load(
      File.read(registry_path, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )
    fixture_ids = registry.fetch("fixtures", {}).keys.to_set(&:to_s)

    campaign_path = File.join(ROOT, entry["campaign_manifest"].to_s)
    if File.file?(campaign_path)
      campaign = YAML.safe_load(
        File.read(campaign_path, encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false
      )
      errors << "benchmark #{name} campaign id missing" if campaign["id"].to_s.empty?
      required_campaign_fields = %w[id version evaluation_set fixture_root verifier evaluations
                                    execution]
      required_campaign_fields.each do |key|
        errors << "benchmark #{name} campaign missing #{key}" unless campaign.key?(key)
      end
      unless campaign["fixture_root"].to_s == entry["fixture_root"].to_s
        errors << "benchmark #{name} campaign fixture_root mismatch"
      end
      unless campaign["verifier"].to_s == entry["verifier"].to_s
        errors << "benchmark #{name} campaign verifier mismatch"
      end
      repetitions = campaign.dig("execution", "repetitions")
      errors << "benchmark #{name} campaign repetitions must be >= 1" unless repetitions.to_i >= 1

      campaign_ids = Array(campaign["evaluations"]).to_set(&:to_s)
      unless campaign_ids.length == Array(campaign["evaluations"]).length
        errors << "benchmark #{name} campaign evaluations must be unique"
      end
      missing_fixtures = campaign_ids - fixture_ids
      extra_fixtures = fixture_ids - campaign_ids
      unless missing_fixtures.empty?
        errors << "benchmark #{name} missing fixtures: #{missing_fixtures.to_a.sort.join(', ')}"
      end
      unless extra_fixtures.empty?
        errors << "benchmark #{name} has unregistered fixtures: #{extra_fixtures.to_a.sort.join(', ')}"
      end

      public_ids = Dir[File.join(ROOT, "evals", name, "*.yml")].to_h do |path|
        data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                                  aliases: false)
        [data.fetch("id").to_s, path.delete_prefix("#{ROOT}/")]
      end
      unknown = campaign_ids - public_ids.keys.to_set
      unless unknown.empty?
        errors << "benchmark #{name} campaign references unknown evaluations: #{unknown.to_a.sort.join(', ')}"
      end
    end
  rescue Psych::Exception, KeyError => e
    errors << "benchmark #{name} fixture registry/campaign invalid: #{e.message}"
  end
end

evaluation_manifest = manifest.fetch("evaluations", {})
manifest_eval_paths = evaluation_manifest.values.flat_map do |entry|
  entry.fetch("paths", [])
end.to_set

eval_files = Dir[File.join(ROOT, "evals", "**", "*.yml")]
abort "no evaluation files found" if eval_files.empty?

required = %w[id version title category source skills patterns prompt constraints checks cases
              grading]
ids = Set.new

eval_files.each do |path|
  relative = path.delete_prefix("#{ROOT}/")
  begin
    data = YAML.safe_load(
      File.read(path, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )
  rescue Psych::Exception => e
    errors << "#{relative}: invalid YAML: #{e.message}"
    next
  end

  unless data.is_a?(Hash)
    errors << "#{relative}: top-level value must be a mapping"
    next
  end

  required.each do |key|
    data[key]
    errors << "#{relative}: missing #{key}" unless data.key?(key)
  end

  id = data["id"].to_s
  if id.empty?
    errors << "#{relative}: id must not be empty"
  elsif !ids.add?(id)
    errors << "#{relative}: duplicate evaluation id #{id}"
  end

  errors << "#{relative}: id must be kebab-case" unless id.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)

  Array(data["skills"]).each do |skill|
    errors << "#{relative}: unknown skill #{skill}" unless skills.include?(skill)
  end

  Array(data["patterns"]).each do |pattern|
    normalized = pattern.to_s.delete_prefix("pattern:")
    unless patterns.include?(normalized) || pattern_names.include?(normalized)
      errors << "#{relative}: unknown pattern #{normalized}"
    end
  end

  required_fields = %w[title source prompt]
  required_fields.each do |field|
    errors << "#{relative}: #{field} must not be empty" if data[field].to_s.strip.empty?
  end

  cases = data["cases"]
  if !cases.is_a?(Array) || cases.empty?
    errors << "#{relative}: cases must be a non-empty array"
  else
    cases.each_with_index do |test_case, index|
      unless test_case.is_a?(Hash)
        errors << "#{relative}: case #{index} must be a mapping"
        next
      end
      required_case_keys = %w[name input expected]
      required_case_keys.each do |key|
        errors << "#{relative}: case #{index} missing #{key}" unless test_case.key?(key)
      end
    end
  end

  checks = Array(data["checks"]).map(&:to_s)
  errors << "#{relative}: missing required check functional" unless checks.include?("functional")
  errors << "#{relative}: missing required check tests" unless checks.include?("tests")
  if data.fetch("constraints",
                {}).is_a?(Hash) && data.fetch("constraints").fetch("required_design",
                                                                   []).to_a.any? do |item|
                                     item.to_s.downcase.include?("object-oriented") || item.to_s == "oop"
                                   end && !checks.include?("oop")
    errors << "#{relative}: missing required check oop"
  end

  constraints = data["constraints"]
  errors << "#{relative}: constraints must be a mapping" unless constraints.is_a?(Hash)
  errors << "#{relative}: grading must be a mapping" unless data["grading"].is_a?(Hash)

  relative = path.delete_prefix("#{ROOT}/")
  unless manifest_eval_paths.include?(relative)
    errors << "#{relative}: missing from manifest evaluations section"
  end
end

evaluation_manifest.each do |name, entry|
  Array(entry.fetch("paths", [])).each do |relative|
    full_path = File.join(ROOT, relative)
    unless File.file?(full_path)
      errors << "manifest evaluation #{name} points to missing file #{relative}"
    end
  end
end

if errors.any?
  warn(errors.map { |error| "ERROR: #{error}" })
  abort "#{errors.length} evaluation validation error(s)"
end

puts "Validated #{eval_files.length} evaluation files."
evaluation_case_count = eval_files.sum do |path|
  data = YAML.safe_load(
    File.read(path, encoding: "UTF-8"),
    permitted_classes: [],
    aliases: false
  )
  Array(data.fetch("cases")).length
end

puts "Evaluation case count: #{evaluation_case_count}."
puts "Evaluation contract: schema + known skills/patterns + deterministic cases + independent checks"
