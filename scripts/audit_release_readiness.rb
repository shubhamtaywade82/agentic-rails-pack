#!/usr/bin/env ruby
# frozen_string_literal: true

require "yaml"
require "shellwords"

ROOT = File.expand_path("..", __dir__)
errors = []
warnings = []

required_files = %w[
  README.md AGENTS.md LICENSE CONTRIBUTING.md SECURITY.md CHANGELOG.md docs/ITERATIONS.md
  skill-manifest.yml router/ROUTING.md bin/validate bin/eval bin/benchmark
  docs/SOURCE_COVERAGE.md docs/SKILL_CONTRACT.md docs/PATTERN_SCHEMA.md docs/EVAL_SCHEMA.md docs/ROUTING_CAMPAIGN_ANALYSIS.md
  docs/BENCHMARK_QUALITY_AUDIT.md docs/REPOSITORY_COMPLETENESS_AUDIT.md docs/RELEASE_READINESS_AUDIT.md
]

required_files.each do |path|
  errors << "missing release file #{path}" unless File.file?(File.join(ROOT, path))
end

readme = File.read(File.join(ROOT, "README.md"), encoding: "UTF-8")
changelog = File.read(File.join(ROOT, "CHANGELOG.md"), encoding: "UTF-8")
manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"),
                          permitted_classes: [], aliases: false)

iterations_path = File.join(ROOT, "docs", "ITERATIONS.md")
iterations = File.file?(iterations_path) ? File.read(iterations_path, encoding: "UTF-8") : ""
current_milestone = iterations[/Current milestone:\*\* Iteration (\d+)/, 1].to_i
latest_changelog_iteration = changelog[/^## Iteration (\d+)/, 1].to_i
errors << "docs/ITERATIONS.md is not at a post-release milestone" unless current_milestone >= 51
unless iterations.include?("Final Release and Public-Readiness Hardening")
  errors << "docs/ITERATIONS.md has no final release section"
end
unless current_milestone == latest_changelog_iteration
  errors << "docs/ITERATIONS.md current milestone does not match latest changelog iteration"
end
if iterations.include?("Current milestone:** Iteration 47")
  errors << "docs/ITERATIONS.md still claims Iteration 47 is current"
end
errors << "README contains stale evaluation count 206" if readme.include?("206 evaluation cases")
errors << "README contains stale evaluation count 193" if readme.include?("193 evaluation cases")
if readme.include?("394 implementation patterns")
  errors << "README contains stale pattern count 394"
end
errors << "README inventory is missing skills" unless readme.match?(/\| Skills \| \*\*\d+\*\* \|/)
unless readme.match?(/\| Implementation patterns \| \*\*\d+\*\* \|/)
  errors << "README inventory is missing implementation patterns"
end
unless readme.match?(/\| Evaluation cases \| \*\*\d+\*\* \|/)
  errors << "README inventory is missing evaluation cases"
end
unless readme.match?(%r{\| Dedicated system/contract tests \| \*\*\d+\*\* \|})
  errors << "README inventory is missing dedicated system/contract tests"
end

def evaluation_case_count(root)
  Dir[File.join(root, "evals", "**", "*.yml")].sum do |path|
    data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    Array(data.fetch("cases")).length
  end
end

actual_inventory = {
  "Skills" => Dir[File.join(ROOT, "skills", "*", "SKILL.md")].length,
  "Implementation patterns" => Dir[File.join(ROOT, "patterns", "**", "*.md")].count do |p|
    !p.end_with?("/README.md")
  end,
  "Evaluation cases" => evaluation_case_count(ROOT),
  "Dedicated system/contract tests" => Dir[File.join(ROOT, "test", "*_system_test.rb")].length
}
actual_inventory.each do |label, expected|
  documented = readme[/\| #{Regexp.escape(label)} \| \*\*(\d+)\*\* \|/, 1]&.to_i
  unless documented == expected
    errors << "README #{label} count #{documented.inspect} != #{expected}"
  end
end

tracked_generated = `git -C #{Shellwords.escape(ROOT)} ls-files benchmark-results 2>/dev/null`.lines
errors << "generated benchmark-results are tracked" unless tracked_generated.empty?

manifest_name = manifest["name"].to_s
errors << "manifest name missing" if manifest_name.empty?
errors << "manifest version must be >= 2" unless manifest["version"].to_i >= 2

text_files = Dir[File.join(ROOT,
                           "*.md")] + Dir[File.join(ROOT, "docs",
                                                    "*.md")] + Dir[File.join(ROOT, "router",
                                                                             "*.md")]
# Unreadable or non-UTF-8 docs are reported and excluded from the stale-marker
# scan, never silently dropped: scrubbing keeps valid bytes, and a report line
# makes the exclusion reviewable.
joined = text_files.filter_map do |path|
  File.read(path, encoding: "UTF-8").scrub
rescue Errno::ENOENT, Errno::EACCES, Errno::EISDIR => e
  warnings << "unreadable doc skipped from the stale-marker scan: #{path} (#{e.class}: #{e.message})"
  nil
end.join("\n")
[
  "Current milestone:** Iteration 47",
  "Current validated evaluation inventory: **206",
  "Current validated evaluation inventory: **80",
  "339 implementation patterns",
  "139 evaluation cases"
].each do |marker|
  errors << "stale release marker #{marker.inspect}" if joined.include?(marker)
end

puts "Release readiness audit"
puts "  required release files: #{required_files.length}"
puts "  skills: #{manifest.fetch('skills').length}"
puts "  current milestone: #{current_milestone}"
puts "  latest changelog iteration: #{latest_changelog_iteration}"
puts "  generated benchmark-results tracked: #{tracked_generated.length}"
warnings.each { |warning| puts "WARN: #{warning}" }

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} release readiness error(s)"
end

puts "Release readiness audit passed."
