#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "yaml"
require "open3"

ROOT = ENV.fetch("RUBY_AGENT_EVAL_ROOT")
EVAL_FILE = ENV.fetch("RUBY_AGENT_EVAL_FILE")
WORKSPACE = Dir.pwd

require File.join(ROOT, "lib", "ruby_agent_skills", "fixture_registry")
require File.join(ROOT, "lib", "ruby_agent_skills", "fixture_test_run")

evaluation = YAML.safe_load(File.read(EVAL_FILE, encoding: "UTF-8"), permitted_classes: [],
                                                                     aliases: false)
# design-patterns and object-design share these checks; each keeps its own registry.
EVALUATION_SET = evaluation.fetch("category")
SUPPORTED_SETS = %w[design-patterns object-design].freeze
abort "unsupported evaluation category: #{EVALUATION_SET}" unless SUPPORTED_SETS.include?(EVALUATION_SET)

registry = YAML.safe_load(
  File.read(File.join(ROOT, "benchmarks", EVALUATION_SET, "fixtures.yml"), encoding: "UTF-8"),
  permitted_classes: [], aliases: false,
)
fixture = registry.fetch("fixtures").fetch(evaluation.fetch("id"))

def check(status, evidence = nil)
  result = { "status" => status }
  result["evidence"] = evidence if evidence
  result
end

# Last `limit` characters; String#[-n, n] returns nil for shorter strings.
def tail(text, limit)
  text.length > limit ? text[-limit..] : text
end

def changed_files
  stdout, = Open3.capture3("git", "status", "--short")
  stdout.lines.map { |line| line[3..] || line }.map(&:strip).reject(&:empty?)
end

def read_ruby_sources(root)
  Dir[File.join(root, "lib", "**", "*.rb"), File.join(root, "app", "**", "*.rb")]
    .select { |path| File.file?(path) }
    .map { |path| File.read(path, encoding: "UTF-8") }
    .join("
")
end

checks = {}
source = read_ruby_sources(WORKSPACE)
test_file = File.join(WORKSPACE, fixture.fetch("test_file"))

begin
  # Grade behaviour with the fixture's original test file; the workspace copy
  # is agent-editable and only counts toward the separate "tests" check.
  fixture_root = RubyAgentSkills::FixtureRegistry.new(
    root: ROOT, evaluation_set: EVALUATION_SET, fixture_root: "benchmarks/#{EVALUATION_SET}/fixtures",
  ).path(evaluation.fetch("id"))
  graded = RubyAgentSkills::FixtureTestRun.call(
    workspace: WORKSPACE, fixture_root:, test_file: fixture.fetch("test_file"),
  )

  checks["functional"] =
    if graded.success?
      check("pass", "fixture test suite passed")
    else
      check("fail", tail(graded.output, 4000))
    end

  stdout, stderr, status = Open3.capture3(
    "ruby", "-Ilib", fixture.fetch("test_file"),
    chdir: WORKSPACE
  )
  test_source = File.file?(test_file) ? File.read(test_file, encoding: "UTF-8") : ""
  checks["tests"] =
    if graded.test_weakened
      check(
        "fail",
        "workspace test removes or alters original fixture assertions; the fixture test may only be extended",
      )
    elsif test_source.match?(/Minitest|assert|refute|test_/) && status.success?
      check("pass",
            graded.test_modified ? "workspace tests pass (extended from fixture tests)" : "workspace tests pass")
    else
      check("fail",
            "missing workspace tests or failing workspace test suite: #{tail(stdout + stderr,
                                                                             2000)}")
    end

  required = Array(fixture["required_regex"])
  forbidden = Array(fixture["forbidden_regex"])
  contract = Array(fixture["contract_regex"])

  missing = required.reject { |expression| Regexp.new(expression).match?(source) }
  forbidden_found = forbidden.select { |expression| Regexp.new(expression).match?(source) }
  contract_missing = contract.reject { |expression| Regexp.new(expression).match?(source) }

  checks["pattern_selection"] =
    if missing.empty? && forbidden_found.empty?
      check("pass", "required design evidence present; forbidden competing abstractions absent")
    else
      evidence = []
      evidence << "missing required: #{missing.join(', ')}" unless missing.empty?
      evidence << "forbidden present: #{forbidden_found.join(', ')}" unless forbidden_found.empty?
      check("fail", evidence.join("; "))
    end

  checks["contract"] =
    if contract_missing.empty?
      check("pass")
    else
      check("fail", "missing contract evidence: #{contract_missing.join(', ')}")
    end
rescue StandardError => e
  checks["functional"] ||= check("fail", "verification raised #{e.class}: #{e.message}")
  checks["tests"] ||= check("fail", "verification raised #{e.class}: #{e.message}")
end

files = changed_files
allowed = ["lib/", "app/", "test/", "spec/"]
unexpected = files.reject { |path| allowed.any? { |prefix| path.start_with?(prefix) } }
checks["scope_control"] =
  unexpected.empty? ? check("pass") : check("fail", "unexpected files: #{unexpected.join(', ')}")

declared = evaluation.fetch("checks")
result = {
  "metadata" => {
    "verifier" => "scripts/verify_design_pattern_eval.rb",
    "fixture" => fixture,
    "changed_files" => files,
  },
  "checks" => checks.slice(*declared),
}

File.write(
  ENV.fetch("RUBY_AGENT_EVAL_RESULT_FILE"),
  "#{JSON.pretty_generate(result)}\n",
  encoding: "UTF-8",
)

abort "verification failed" if result["checks"].values.any? { |value| value.fetch("status") == "fail" }
puts JSON.pretty_generate(result)
