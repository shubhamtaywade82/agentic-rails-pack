# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

# Each fixture-graded verifier must fail its `tests` check when the workspace
# copy of the fixture test drops or alters an original assertion, and must pass
# the same check when the original assertions are left in place. One fixture
# per family is exercised here, with its reference implementation. The string
# comparison itself is pinned by test/fixture_test_run_test.rb.
class FixtureVerifierWeakeningTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  WEAKENED = "workspace test removes or alters original fixture assertions"

  # family => [verifier script, representative fixture id, evaluation file]
  VERIFIERS = {
    "design-patterns" => ["verify_design_pattern_eval.rb", "poro-extraction",
                          "evals/design-patterns/poro-extraction.yml"],
    "database-engineering" => ["verify_database_engineering_eval.rb", "isolation-level",
                               "evals/database/isolation-level.yml"],
    "distributed-systems" => ["verify_distributed_systems_eval.rb", "inbox-deduplication",
                              "evals/distributed-systems/inbox-deduplication.yml"],
    "event-driven-messaging" => [
      "verify_event_driven_messaging_eval.rb", "event-envelope-compatibility",
      "evals/event-driven-messaging/event-envelope-compatibility.yml"
    ],
    "reliability" => ["verify_reliability_eval.rb", "bulkhead-saturation",
                      "evals/reliability/bulkhead-saturation.yml"],
    "ruby-gem-development" => [
      "verify_ruby_gem_development_eval.rb", "ruby-gem-development-contract",
      "evals/ruby-gem-development/contract.yml"
    ],
    "ruby-toolchain" => ["verify_ruby_toolchain_eval.rb", "ruby-toolchain-contract",
                         "evals/ruby-toolchain/contract.yml"],
    "rails" => ["verify_rails_eval.rb", "active-support-contract",
                "evals/rails/active-support-contract.yml"]
  }.freeze
  RAILS_APP_WEAKENED = {
    family: "rails",
    id: "authorization-contract",
    eval_file: "evals/rails/authorization-contract.yml",
    script: "verify_rails_eval.rb"
  }.freeze

  def test_each_verifier_fails_the_tests_check_when_an_original_assertion_is_weakened
    failures = VERIFIERS.filter_map do |family, (_script, id)|
      tests = grade(family, id, weaken: true).dig("checks", "tests")
      next if tests && tests["status"] == "fail" && tests["evidence"].to_s.include?(WEAKENED)

      "#{family}/#{id}: tests check #{tests.inspect[0, 160]}"
    end

    assert_empty failures, "a weakened fixture test must fail the tests check"
  end

  def test_each_verifier_passes_the_tests_check_with_the_original_assertions
    failures = VERIFIERS.filter_map do |family, (_script, id)|
      tests = grade(family, id, weaken: false).dig("checks", "tests")
      next if tests && tests["status"] == "pass"

      "#{family}/#{id}: tests check #{tests.inspect[0, 160]}"
    end

    assert_empty failures, "the original fixture test must not trip the weakening rule"
  end

  def test_rails_application_verifier_fails_when_baseline_assertion_is_weakened
    skip "runs only with RUBY_AGENT_RAILS_FIXTURES=1" unless ENV["RUBY_AGENT_RAILS_FIXTURES"] == "1"

    tests = grade("rails", RAILS_APP_WEAKENED[:id], weaken: true).dig("checks", "tests")

    assert_equal "fail", tests&.fetch("status")
    assert_includes tests&.fetch("evidence").to_s, WEAKENED
  end

  private

  def grade(family, id, weaken:)
    script, _id, eval_file = verifier_config(family, id)
    Dir.mktmpdir("verifier-weakening") do |dir|
      workspace = File.join(dir, "workspace")
      result_file = File.join(dir, "result.json")
      build_workspace(family, id, workspace)
      weaken_first_assertion(File.join(workspace, fixture_test_file(family, id))) if weaken
      run_verifier(File.join(ROOT, "scripts", script), eval_file, id, workspace, result_file)
      JSON.parse(File.read(result_file, encoding: "UTF-8"))
    end
  end

  def verifier_config(family, id)
    if id == RAILS_APP_WEAKENED[:id]
      return [RAILS_APP_WEAKENED[:script], id, RAILS_APP_WEAKENED[:eval_file]]
    end

    VERIFIERS.fetch(family)
  end

  def fixture_test_file(family, id)
    registry = YAML.safe_load(
      File.read(File.join(ROOT, "benchmarks", family, "fixtures.yml"), encoding: "UTF-8")
    )
    registry.fetch("fixtures").fetch(id).fetch("test_file")
  end

  # No restore step: a reference whose test shares the fixture's path replaces
  # it here, exactly as in the controls, and the tests check must still accept it.
  def build_workspace(family, id, workspace)
    fixture_dir = File.join(ROOT, "benchmarks", family, "fixtures", id)
    reference_dir = File.join(ROOT, "benchmarks", family, "references", id)
    FileUtils.mkdir_p(workspace)
    FileUtils.cp_r(File.join(fixture_dir, "."), workspace)
    FileUtils.cp_r(File.join(reference_dir, "."), workspace)
  end

  def weaken_first_assertion(path)
    assertion = File.readlines(path, encoding: "UTF-8").find { |line| line.match?(/^\s*assert/) }
    raise "#{path} has no assertion to weaken" unless assertion

    File.write(path, File.read(path, encoding: "UTF-8").sub(assertion, "    assert true\n"))
  end

  def run_verifier(script, eval_file, id, workspace, result_file)
    env = {
      "RUBY_AGENT_EVAL_ROOT" => ROOT,
      "RUBY_AGENT_EVAL_FILE" => File.join(ROOT, eval_file),
      "RUBY_AGENT_EVAL_RESULT_FILE" => result_file
    }
    _stdout, _stderr, _status = Open3.capture3(env, RbConfig.ruby, script, chdir: workspace)
    raise "#{script} wrote no result for #{id}" unless File.file?(result_file)
  end
end
