#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"
require_relative "../lib/ruby_agent_skills/fixture_registry"

ROOT = File.expand_path("..", __dir__)
BENCHMARK_ROOT = File.join(ROOT, "benchmarks")
EVAL_ROOT = File.join(ROOT, "evals")
EXECUTION_MODELS = %w[plain_ruby_model rails_application].freeze
# Families whose fixtures must declare an execution model. Rails boundary
# fixtures are classified first because their coverage claims are the most
# easily overstated; other families join this list once they are classified.
EXECUTION_MODEL_REQUIRED_FAMILIES = %w[rails].freeze

errors = []
warnings = []
campaign_ids = Set.new

campaign_files = Dir[File.join(BENCHMARK_ROOT, "*", "campaign.yml")]
abort "no benchmark campaigns found" if campaign_files.empty?

campaign_files.each do |campaign_path|
  family = File.basename(File.dirname(campaign_path))
  relative_campaign = campaign_path.delete_prefix("#{ROOT}/")

  begin
    campaign = YAML.safe_load(
      File.read(campaign_path, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )
  rescue Psych::Exception => e
    errors << "#{relative_campaign}: invalid YAML: #{e.message}"
    next
  end

  required = %w[id version evaluation_set source fixture_root verifier evaluations execution
                controls]
  required.each { |key| errors << "#{relative_campaign}: missing #{key}" unless campaign.key?(key) }

  id = campaign["id"].to_s
  if id.empty?
    errors << "#{relative_campaign}: empty campaign id"
  elsif !campaign_ids.add?(id)
    errors << "#{relative_campaign}: duplicate campaign id #{id}"
  end

  unless campaign["evaluation_set"].to_s == family
    errors << "#{relative_campaign}: evaluation_set #{campaign['evaluation_set'].inspect} != #{family.inspect}"
  end

  execution = campaign["execution"].is_a?(Hash) ? campaign["execution"] : {}
  controls = campaign["controls"].is_a?(Hash) ? campaign["controls"] : {}
  unless execution.fetch("repetitions", 0).to_i >= 3
    errors << "#{relative_campaign}: repetitions must be >= 3"
  end
  required_execution_keys = %w[paired fresh_workspace_per_run same_fixture_for_pair
                               require_same_agent_command_when_using_agent_command]
  required_execution_keys.each do |key|
    errors << "#{relative_campaign}: execution.#{key} must be true" unless execution[key] == true
  end
  unless controls["hidden_cases"].to_s == "external-only"
    errors << "#{relative_campaign}: controls.hidden_cases must be external-only"
  end

  fixture_registry = File.join(ROOT, "benchmarks", family, "fixtures.yml")
  unless File.file?(fixture_registry)
    errors << "#{relative_campaign}: missing fixture registry #{fixture_registry.delete_prefix("#{ROOT}/")}"
  end
  next unless File.file?(fixture_registry)

  registry = YAML.safe_load(
    File.read(fixture_registry, encoding: "UTF-8"),
    permitted_classes: [],
    aliases: false
  )
  fixtures = registry.fetch("fixtures", {})
  campaign_evals = Array(campaign["evaluations"]).map(&:to_s)
  unless campaign_evals.uniq.length == campaign_evals.length
    errors << "#{relative_campaign}: campaign evaluations must be unique"
  end
  unless fixtures.keys.to_set(&:to_s) == campaign_evals.to_set
    errors << "#{relative_campaign}: fixture ids do not match campaign evaluations"
  end

  verifier = File.join(ROOT, campaign["verifier"].to_s)
  unless File.file?(verifier)
    errors << "#{relative_campaign}: missing verifier #{campaign['verifier']}"
  end

  fixtures.each do |eval_id, fixture|
    unless fixture.is_a?(Hash)
      errors << "#{relative_campaign}: fixture #{eval_id} must be a mapping"
      next
    end

    # Resolve exactly as bin/benchmark does, so a green audit means the
    # campaign runner can execute every fixture.
    resolver = RubyAgentSkills::FixtureRegistry.for_campaign(root: ROOT, campaign: campaign)
    fixture_root = resolver.declared_root(eval_id)

    if EXECUTION_MODEL_REQUIRED_FAMILIES.include?(family)
      declared_model = fixture.fetch("execution_model", registry["execution_model"]).to_s
      unless EXECUTION_MODELS.include?(declared_model)
        errors << "#{relative_campaign}: fixture #{eval_id} execution_model #{declared_model.inspect} must be one of #{EXECUTION_MODELS.join(', ')}"
      end

      gemfile = File.join(fixture_root, "Gemfile")
      boots_rails = File.file?(File.join(fixture_root, "config", "application.rb")) ||
                    (File.file?(gemfile) && File.read(gemfile,
                                                      encoding: "UTF-8").match?(/^\s*gem\s+["']rails["']/))
      if declared_model == "rails_application" && !boots_rails
        errors << "#{relative_campaign}: fixture #{eval_id} declares rails_application but has no Rails application (config/application.rb or a Gemfile with gem \"rails\")"
      end
      if declared_model == "plain_ruby_model" && boots_rails
        errors << "#{relative_campaign}: fixture #{eval_id} declares plain_ruby_model but is a Rails application; set execution_model: rails_application"
      end
      if declared_model == "plain_ruby_model" &&
         fixture["execution_model_justification"].to_s.strip.empty?
        errors << "#{relative_campaign}: fixture #{eval_id} plain_ruby_model must declare non-empty execution_model_justification"
      end

      # The grader restores these from the pristine fixture before it boots the
      # application, so an agent cannot change the Gemfile, lockfile, config or
      # helper that decides how the contract runs.
      if declared_model == "rails_application"
        support_paths = Array(fixture["support_paths"]).map(&:to_s)
        required_support_names = %w[Gemfile Gemfile.lock config]
        required_support_names.each do |required_support|
          next if support_paths.include?(required_support)

          errors << "#{relative_campaign}: fixture #{eval_id} rails_application must list #{required_support} in support_paths so the grader restores the application it boots"
        end
        support_paths.each do |relative|
          next if File.exist?(File.join(fixture_root, relative))

          errors << "#{relative_campaign}: fixture #{eval_id} support path #{relative} does not exist"
        end
      end
    end

    begin
      resolver.path(eval_id)
    rescue RubyAgentSkills::FixtureRegistry::Error => e
      errors << "#{relative_campaign}: #{e.message}"
    end

    begin
      resolver.noop_expected(eval_id)
    rescue RubyAgentSkills::FixtureRegistry::Error => e
      errors << "#{relative_campaign}: #{e.message}"
    end

    if resolver.reference?(eval_id)
      reference_root = resolver.reference_root(eval_id)
      if "#{File.expand_path(reference_root)}/".start_with?("#{File.expand_path(fixture_root)}/")
        errors << "#{relative_campaign}: fixture #{eval_id} reference must live outside the agent workspace"
      end
      reference_files = Dir.glob(File.join(reference_root, "**", "*"),
                                 File::FNM_DOTMATCH).select do |p|
        File.file?(p)
      end
      reference_files.each do |path|
        relative = path.delete_prefix("#{reference_root}/")
        next if resolver.implementation_files(eval_id).include?(relative)
        # Tests are part of the deliverable for evaluations that require them.
        next if relative.start_with?("test/", "spec/")

        errors << "#{relative_campaign}: fixture #{eval_id} reference ships non-implementation file #{relative}"
      end
    end

    # Source-evidence regexes are verifier logic. One that does not compile
    # makes the check fail for every submission; one containing an escaped
    # backslash (YAML single-quote double escaping) requires a literal "\"
    # and silently never matches Ruby source.
    fixture.each do |key, expressions|
      next unless key.to_s.end_with?("_regex")

      Array(expressions).each do |expression|
        begin
          Regexp.new(expression.to_s)
        rescue RegexpError => e
          errors << "#{relative_campaign}: fixture #{eval_id} #{key} #{expression.inspect} does not compile: #{e.message}"
          next
        end
        if expression.to_s.include?("\\\\")
          errors << "#{relative_campaign}: fixture #{eval_id} #{key} #{expression.inspect} contains an escaped backslash; use a single backslash inside single-quoted YAML"
        end
      end
    end

    implementation_files = Array(fixture["implementation_files"])
    if implementation_files.empty? && fixture["implementation_file"]
      implementation_files = [fixture["implementation_file"]]
    end
    if implementation_files.empty?
      errors << "#{relative_campaign}: fixture #{eval_id} has no implementation seam"
    end

    implementation_files.each do |relative|
      unless File.file?(File.join(fixture_root, relative.to_s))
        errors << "#{relative_campaign}: fixture #{eval_id} missing implementation file #{relative}"
      end
    end

    Array(fixture["test_files"]).concat(Array(fixture["test_file"])).each do |relative|
      unless File.file?(File.join(fixture_root, relative.to_s))
        errors << "#{relative_campaign}: fixture #{eval_id} missing test file #{relative}"
      end
    end

    all_eval_paths = Dir[File.join(EVAL_ROOT, "**", "*.yml")]
    eval_path = all_eval_paths.find do |path|
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                         aliases: false).fetch("id").to_s == eval_id.to_s
    end

    unless eval_path
      errors << "#{relative_campaign}: fixture #{eval_id} has no matching public evaluation"
    end

    next unless eval_path

    evaluation = YAML.safe_load(File.read(eval_path, encoding: "UTF-8"), permitted_classes: [],
                                                                         aliases: false)
    if evaluation["source"].to_s.empty?
      errors << "#{relative_campaign}: evaluation #{eval_id} source is empty"
    end
  end
end

Dir[File.join(BENCHMARK_ROOT, "*", "references", "*")].each do |reference_dir|
  family = File.basename(File.dirname(reference_dir, 2))
  registry_path = File.join(BENCHMARK_ROOT, family, "fixtures.yml")
  registry = if File.file?(registry_path)
               YAML.safe_load(
                 File.read(registry_path, encoding: "UTF-8"), permitted_classes: [], aliases: false
               )
             else
               {}
             end
  next if registry.fetch("fixtures", {}).key?(File.basename(reference_dir))

  errors << "#{reference_dir.delete_prefix("#{ROOT}/")}: reference has no registered fixture"
end

all_public_eval_paths = Dir[File.join(EVAL_ROOT, "**", "*.yml")]
benchmarked_eval_ids = campaign_files.flat_map do |campaign_path|
  data = YAML.safe_load(File.read(campaign_path, encoding: "UTF-8"), permitted_classes: [],
                                                                     aliases: false)
  Array(data["evaluations"]).map(&:to_s)
end.to_set

unbenchmarked_paths = all_public_eval_paths.reject do |path|
  id = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                          aliases: false).fetch("id").to_s
  benchmarked_eval_ids.include?(id)
end

static_only_paths = unbenchmarked_paths.select do |path|
  YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                     aliases: false)["coverage"].to_s == "static-only"
end
unclassified_paths = unbenchmarked_paths - static_only_paths

unclassified_cases = unclassified_paths.sum do |path|
  data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
  Array(data["cases"]).length
end

if unclassified_paths.any?
  warnings << "public evaluations without a benchmark campaign or explicit static-only classification: #{unclassified_paths.length} files (#{unclassified_cases} cases)"
end

rails_eval_paths = Dir[File.join(EVAL_ROOT, "rails", "*.yml")]
rails_eval_ids = rails_eval_paths.to_set do |path|
  YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                     aliases: false).fetch("id").to_s
end
rails_campaign = campaign_files.find { |path| File.basename(File.dirname(path)) == "rails" }
rails_campaign_data = if rails_campaign
                        YAML.safe_load(File.read(rails_campaign, encoding: "UTF-8"),
                                       permitted_classes: [], aliases: false)
                      else
                        {}
                      end
rails_benchmarked_ids = Set.new(Array(rails_campaign_data["evaluations"]).map(&:to_s))
rails_unbenchmarked_ids = rails_eval_ids - rails_benchmarked_ids

if rails_campaign_data.dig("controls",
                           "require_all_public_evaluations") == true && !rails_unbenchmarked_ids.empty?
  errors << "rails campaign does not cover all public Rails evaluations: #{rails_unbenchmarked_ids.to_a.sort.join(', ')}"
end

puts "Benchmark quality audit"
puts "  campaigns: #{campaign_files.length}"
puts "  campaign evaluations: #{campaign_files.sum do |path|
  YAML.safe_load(File.read(path, encoding: 'UTF-8'), permitted_classes: [],
                                                     aliases: false).fetch('evaluations').length
end}"
puts "  campaign-covered evaluations: #{benchmarked_eval_ids.length}"
puts "  static-only evaluations: #{static_only_paths.length}"
puts "  unclassified evaluations: #{unclassified_paths.length}"
warnings.each { |warning| puts "WARN: #{warning}" }

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} benchmark quality error(s)"
end

puts "Benchmark quality audit passed."
