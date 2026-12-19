#!/usr/bin/env ruby
# frozen_string_literal: true

require "optparse"
require "yaml"

default_root = File.expand_path("..", __dir__)
options = { root: default_root }

OptionParser.new do |opts|
  opts.banner = "usage: ruby scripts/audit_documentation_consistency.rb [--root PATH]"
  opts.on("--root PATH", "Repository root to audit") do |value|
    options[:root] = File.expand_path(value)
  end
end.parse!

root = options[:root]
readme_path = File.join(root, "README.md")
changelog_path = File.join(root, "CHANGELOG.md")
handoff_path = File.join(root, "docs", "IMPLEMENTATION_HANDOFF.md")
iterations_path = File.join(root, "docs", "ITERATIONS.md")
manifest_path = File.join(root, "skill-manifest.yml")
installation_path = File.join(root, "docs", "INSTALLATION.md")
installer_path = File.join(root, "bin", "install")

[readme_path, changelog_path, handoff_path, iterations_path, manifest_path,
 installation_path, installer_path].each do |path|
  abort "missing documentation audit input: #{path}" unless File.file?(path)
end

readme = File.read(readme_path, encoding: "UTF-8")
changelog = File.read(changelog_path, encoding: "UTF-8")
handoff = File.read(handoff_path, encoding: "UTF-8")
iterations = File.read(iterations_path, encoding: "UTF-8")
installation = File.read(installation_path, encoding: "UTF-8")
installer = File.read(installer_path, encoding: "UTF-8")
manifest = YAML.safe_load(File.read(manifest_path, encoding: "UTF-8"), permitted_classes: [],
                                                                       aliases: false)

skill_count = Dir[File.join(root, "skills", "*", "SKILL.md")].length
pattern_count = Dir[File.join(root, "patterns", "**", "*.md")].count do |path|
  !path.end_with?("/README.md")
end
cases_by_eval_id = {}
evaluation_count = Dir[File.join(root, "evals", "**", "*.yml")].sum do |path|
  data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
  cases = Array(data.fetch("cases")).length
  cases_by_eval_id[data["id"].to_s] = cases if data["id"]
  cases
end
system_test_count = Dir[File.join(root, "test", "*_system_test.rb")].length

latest_changelog = changelog[/^## Iteration (\d+)/, 1].to_i
milestone = iterations[/Current milestone:\*\* Iteration (\d+)/, 1].to_i
iteration_numbers = iterations.scan(/^## Iteration (\d+) /).flatten.map(&:to_i)
handoff_milestones = handoff.scan(/complete through Iteration (\d+)/).flatten.map(&:to_i).uniq

errors = []
unless milestone == latest_changelog
  errors << "docs/ITERATIONS.md current milestone #{milestone} != latest changelog #{latest_changelog}"
end
unless iteration_numbers.include?(latest_changelog)
  errors << "docs/ITERATIONS.md has no section for Iteration #{latest_changelog}"
end
unless iteration_numbers == iteration_numbers.sort
  errors << "docs/ITERATIONS.md sections are not in ascending order"
end
# The README describes the current system; iteration history lives in docs/ITERATIONS.md.
readme_iteration_lines = readme.lines.each_with_index.select do |line, _|
  line.match?(/\bIteration \d+/)
end.map { |_, index| index + 1 }
unless readme_iteration_lines.empty?
  errors << "README.md mentions iterations on lines #{readme_iteration_lines.join(', ')}; move history to docs/ITERATIONS.md"
end
unless handoff_milestones == [latest_changelog]
  errors << "IMPLEMENTATION_HANDOFF.md status #{handoff_milestones.inspect} != latest changelog #{latest_changelog}"
end

# AGENTS.md is loaded on every task, so it holds only the repository-wide
# operating contract. Domain rules live in the owning skill's
# "## <Domain> changes" section and load only when that skill is routed.
AGENTS_LINE_BUDGET = 150
REPOSITORY_CHANGE_SECTIONS = [
  "Release and public-readiness changes",
  "Evaluation and benchmark changes",
  "Repository completeness and framework drift changes"
].freeze
agents_path = File.join(root, "AGENTS.md")
if File.file?(agents_path)
  agents = File.read(agents_path, encoding: "UTF-8")
  if agents.lines.length > AGENTS_LINE_BUDGET
    errors << "AGENTS.md has #{agents.lines.length} lines (budget #{AGENTS_LINE_BUDGET}); move domain rules into the owning skill"
  end
  domain_sections = agents.scan(/^## (.+ changes)\s*$/).flatten - REPOSITORY_CHANGE_SECTIONS
  unless domain_sections.empty?
    errors << "AGENTS.md contains domain change sections that belong in skills: #{domain_sections.join(', ')}"
  end
end

expected_inventory = {
  "Skills" => skill_count,
  "Implementation patterns" => pattern_count,
  "Evaluation cases" => evaluation_count,
  "Dedicated system/contract tests" => system_test_count
}
expected_inventory.each do |label, count|
  pattern = /\| #{Regexp.escape(label)} \| \*\*(\d+)\*\* \|/
  matches = readme.scan(pattern).flatten.map(&:to_i)
  errors << "README #{label} documentation is missing" if matches.empty?
  errors << "README #{label} count drift: #{matches.inspect} != #{count}" unless matches.all?(count)

  handoff_pattern = case label
                    when "Skills" then /- (\d+) skills/
                    when "Implementation patterns" then /- (\d+) implementation patterns/
                    when "Evaluation cases" then /- (\d+) evaluation cases/
                    when "Dedicated system/contract tests" then %r{- (\d+) system/contract tests}
                    end
  handoff_matches = handoff.scan(handoff_pattern).flatten.map(&:to_i)
  unless handoff_matches.all?(count) && !handoff_matches.empty?
    errors << "IMPLEMENTATION_HANDOFF.md #{label} count drift: #{handoff_matches.inspect} != #{count}"
  end
end

# RELEASE.md documents the shipped archive contents.
release_path = File.join(root, "RELEASE.md")
if File.file?(release_path)
  release = File.read(release_path, encoding: "UTF-8")
  { "skills" => [/(\d+) agent-executable skills/, skill_count],
    "patterns" => [/(\d+) implementation patterns/,
                   pattern_count] }.each do |label, (pattern, count)|
    documented = release.scan(pattern).flatten.map(&:to_i)
    unless !documented.empty? && documented.all?(count)
      errors << "RELEASE.md #{label} count drift: #{documented.inspect} != #{count}"
    end
  end
end

# The newest documented release (docs/releases/vX.Y.Z.md) is the release that
# every user-facing install entry point must reference. This closes the drift
# class where the quick start kept naming v1.1.0 while v1.3.0 was canonical.
release_note_paths = Dir[File.join(root, "docs", "releases", "v*.md")]
release_note_versions = release_note_paths.map do |path|
  File.basename(path, ".md")
end.grep(/\Av\d+\.\d+\.\d+\z/)
if release_note_versions.empty?
  errors << "docs/releases/ has no vX.Y.Z.md notes; the canonical release cannot be derived"
end

canonical_release = release_note_versions.max_by do |name|
  name.delete_prefix("v").split(".").map(&:to_i)
end

unless canonical_release.nil?
  install_entry_points = {
    "README.md" => [readme,
                    [%r{releases/download/(v\d+\.\d+\.\d+)/},
                     /(?:ruby-agent-skills|agentic-rails-pack)-(v\d+\.\d+\.\d+)/]],
    "docs/INSTALLATION.md" => [installation, [/--ref (v\d+\.\d+\.\d+)/]],
    "bin/install" => [installer, [/--ref (v\d+\.\d+\.\d+)/]]
  }
  install_entry_points.each do |label, (text, patterns)|
    referenced = patterns.flat_map { |pattern| text.scan(pattern) }.flatten.uniq
    if referenced.empty?
      errors << "#{label} names no release version; the install entry point must reference #{canonical_release}"
    end
    stale = referenced - [canonical_release]
    unless stale.empty?
      errors << "#{label} references stale release #{stale.join(', ')}; the canonical release is #{canonical_release}"
    end
  end
end

routing_cases_path = File.join(root, "router", "ROUTING_CASES.yml")
routing_campaign_path = File.join(root, "router", "ROUTING_CAMPAIGN.yml")
if File.file?(routing_cases_path) && File.file?(routing_campaign_path)
  routing_cases = YAML.safe_load(
    File.read(routing_cases_path, encoding: "UTF-8"),
    permitted_classes: [],
    aliases: false
  )
  routing_campaign = YAML.safe_load(
    File.read(routing_campaign_path, encoding: "UTF-8"),
    permitted_classes: [],
    aliases: false
  )
  routing_case_count = Array(routing_cases.fetch("cases")).length
  repetitions = routing_campaign.fetch("execution").fetch("repetitions").to_i
  documented = handoff.match(
    /([0-9]+) public cases × ([0-9]+) repetitions = ([0-9]+) model decisions\./
  )
  if documented
    documented_cases, documented_repetitions, documented_runs =
      documented.captures.map(&:to_i)
    if [documented_cases, documented_repetitions, documented_runs] != [
      routing_case_count,
      repetitions,
      routing_case_count * repetitions
    ]
      errors << "public routing campaign run-count documentation drift"
    end
  else
    errors << "IMPLEMENTATION_HANDOFF.md public routing campaign run-count documentation missing"
  end
end

# Current-facing documents state inventory counts in prose. Every stated count
# must equal the value computed from the repository, so a stale number fails
# this audit instead of shipping. Historical records (CHANGELOG, release notes,
# iteration and audit snapshots) are deliberately outside this list.
CURRENT_FACING_DOCS = %w[README.md CLAUDE.md AGENTS.md RELEASE.md docs/PUBLISHING.md
                         docs/RAILS_BENCHMARK_COVERAGE.md].freeze

rails_campaign_path = File.join(root, "benchmarks", "rails", "campaign.yml")
rails_campaign = if File.file?(rails_campaign_path)
                   YAML.safe_load(File.read(rails_campaign_path, encoding: "UTF-8"),
                                  permitted_classes: [], aliases: false)
                 else
                   {}
                 end
rails_eval_ids = Array(rails_campaign["evaluations"]).map(&:to_s)
unresolved_rails_ids = rails_eval_ids - cases_by_eval_id.keys
unless unresolved_rails_ids.empty?
  errors << "benchmarks/rails/campaign.yml references unknown evaluations: #{unresolved_rails_ids.join(', ')}"
end
rails_evaluation_count = rails_eval_ids.length
rails_case_count = rails_eval_ids.sum { |id| cases_by_eval_id.fetch(id, 0) }
rails_registry_path = File.join(root, "benchmarks", "rails", "fixtures.yml")
rails_registry = if File.file?(rails_registry_path)
                   YAML.safe_load(File.read(rails_registry_path, encoding: "UTF-8"),
                                  permitted_classes: [], aliases: false)
                 else
                   {}
                 end
plain_model_count = Hash(rails_registry["fixtures"]).count do |_id, fixture|
  fixture.is_a?(Hash) && fixture.fetch("execution_model",
                                       rails_registry["execution_model"]).to_s == "plain_ruby_model"
end

routing_expected = if routing_case_count.nil?
                     []
                   else
                     [routing_case_count, repetitions,
                      routing_case_count * repetitions]
                   end
claim_rules = [
  { label: "skills", files: CURRENT_FACING_DOCS,
    pattern: /(\d+)\*{0,2} (?:agent-executable )?skills\b/, expected: [skill_count] },
  { label: "implementation patterns", files: CURRENT_FACING_DOCS,
    pattern: /(\d+)\*{0,2}(?: implementation patterns|-pattern catalog)/, expected: [pattern_count] },
  { label: "evaluation cases", files: %w[README.md CLAUDE.md],
    pattern: /(\d+)\*{0,2} evaluation cases/, expected: [evaluation_count] },
  { label: "evaluation inventory", files: %w[README.md],
    pattern: /evaluation inventory: \*\*(\d+) cases\*\*/, expected: [evaluation_count] },
  { label: "system/contract tests", files: %w[README.md CLAUDE.md],
    pattern: %r{(\d+) (?:dedicated )?system(?:/contract)? tests}, expected: [system_test_count] },
  { label: "Rails public evaluations", files: %w[docs/RAILS_BENCHMARK_COVERAGE.md],
    pattern: /(\d+)\*{0,2} (?:public )?evaluation (?:files|evaluations)\b/, expected: [rails_evaluation_count] },
  { label: "Rails cases", files: %w[docs/RAILS_BENCHMARK_COVERAGE.md],
    pattern: /(\d+)\*{0,2} cases\b/, expected: [rails_case_count] },
  { label: "Rails plain-Ruby boundary models", files: %w[docs/RAILS_BENCHMARK_COVERAGE.md],
    pattern: /(\d+) plain-Ruby boundary models/, expected: [plain_model_count] }
]
unless routing_expected.empty?
  claim_rules << { label: "routing campaign", files: %w[docs/PUBLISHING.md],
                   pattern: /(\d+) cases × (\d+) repetitions = (\d+) routing decisions/,
                   expected: routing_expected }
end

claim_rules.each do |rule|
  observed = rule[:files].flat_map do |relative|
    path = File.join(root, relative)
    next [] unless File.file?(path)

    File.read(path, encoding: "UTF-8").scan(rule[:pattern]).map do |captures|
      [relative, captures.map(&:to_i)]
    end
  end
  errors << "#{rule[:label]} count is not stated in #{rule[:files].join(', ')}" if observed.empty?
  observed.each do |relative, values|
    next if values == rule[:expected]

    errors << "#{relative} states #{values.inspect} for #{rule[:label]}; the repository computes #{rule[:expected].inspect}"
  end
end

manifest_skill_count = manifest.fetch("skills").length
unless manifest_skill_count == skill_count
  errors << "manifest skill count #{manifest_skill_count} != filesystem #{skill_count}"
end

puts "Documentation consistency audit"
puts "  latest changelog iteration: #{latest_changelog}"
puts "  current milestone (docs/ITERATIONS.md): #{milestone}"
puts "  handoff milestone: #{handoff_milestones.join(', ')}"
puts "  skills: #{skill_count}"
puts "  implementation patterns: #{pattern_count}"
puts "  evaluation cases: #{evaluation_count}"
puts "  system tests: #{system_test_count}"
puts "  canonical release target: #{canonical_release || 'none'}"

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} documentation consistency error(s)"
end

puts "Documentation consistency audit passed."
