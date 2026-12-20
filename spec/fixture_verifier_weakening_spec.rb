# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

# Each fixture-graded verifier must fail its `tests` check when the workspace
# copy of the fixture test drops or alters an original assertion, and must pass
# the same check when the original assertions are left in place. One fixture
# per family is exercised here, with its reference implementation. The string
# comparison itself is pinned by spec/fixture_test_run_spec.rb.
RSpec.describe("FixtureVerifierWeakening") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:weakened) { "workspace test removes or alters original fixture assertions" }
  let(:verifiers) do
    {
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
      "rails" => ["verify_rails_eval.rb", "rails-node-backend-seam",
                  "evals/rails/node-backend-seam.yml"],
    }
  end
  let(:rails_app_weakened) do
    {
      family: "rails",
      id: "authorization-contract",
      eval_file: "evals/rails/authorization-contract.yml",
      script: "verify_rails_eval.rb",
    }
  end

  it "each verifier fails the tests check when an original assertion is weakened" do
    failures = verifiers.filter_map do |family, (_script, id)|
      tests = grade(family, id, weaken: true).dig("checks", "tests")
      next if tests && tests["status"] == "fail" && tests["evidence"].to_s.include?(weakened)

      "#{family}/#{id}: tests check #{tests.inspect[0, 160]}"
    end

    expect(failures).to(be_empty, "a weakened fixture test must fail the tests check")
  end

  it "each verifier passes the tests check with the original assertions" do
    failures = verifiers.filter_map do |family, (_script, id)|
      tests = grade(family, id, weaken: false).dig("checks", "tests")
      next if tests && tests["status"] == "pass"

      "#{family}/#{id}: tests check #{tests.inspect[0, 160]}"
    end

    expect(failures).to(be_empty, "the original fixture test must not trip the weakening rule")
  end

  it "rails application verifier fails when baseline assertion is weakened" do
    skip("runs only with RUBY_AGENT_RAILS_FIXTURES=1") unless ENV["RUBY_AGENT_RAILS_FIXTURES"] == "1"

    tests = grade("rails", rails_app_weakened[:id], weaken: true).dig("checks", "tests")

    expect(tests&.fetch("status")).to(eq("fail"))
    expect(tests&.fetch("evidence").to_s).to(include(weakened))
  end

  private

  def grade(family, id, weaken:)
    script, _id, eval_file = verifier_config(family, id)
    Dir.mktmpdir("verifier-weakening") do |dir|
      workspace = File.join(dir, "workspace")
      result_file = File.join(dir, "result.json")
      build_workspace(family, id, workspace)
      weaken_first_assertion(File.join(workspace, fixture_test_file(family, id))) if weaken
      run_verifier(File.join(ROOT_DIR, "scripts", script), eval_file, id, workspace, result_file)
      JSON.parse(File.read(result_file, encoding: "UTF-8"))
    end
  end

  def verifier_config(family, id)
    return [rails_app_weakened[:script], id, rails_app_weakened[:eval_file]] if id == rails_app_weakened[:id]

    verifiers.fetch(family)
  end

  def fixture_test_file(family, id)
    registry = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "benchmarks", family, "fixtures.yml"), encoding: "UTF-8"),
    )
    registry.fetch("fixtures").fetch(id).fetch("test_file")
  end

  # No restore step: a reference whose test shares the fixture's path replaces
  # it here, exactly as in the controls, and the tests check must still accept it.
  def build_workspace(family, id, workspace)
    fixture_dir = File.join(ROOT_DIR, "benchmarks", family, "fixtures", id)
    reference_dir = File.join(ROOT_DIR, "benchmarks", family, "references", id)
    FileUtils.mkdir_p(workspace)
    FileUtils.cp_r(File.join(fixture_dir, "."), workspace)
    FileUtils.cp_r(File.join(reference_dir, "."), workspace)
  end

  def weaken_first_assertion(path)
    assertion = File.readlines(path, encoding: "UTF-8").find { |line| line.match?(/^\s*assert/) }
    raise(StandardError, "#{path} has no assertion to weaken") unless assertion

    File.write(path, File.read(path, encoding: "UTF-8").sub(assertion, "    assert true\n"))
  end

  def run_verifier(script, eval_file, id, workspace, result_file)
    env = {
      "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR,
      "RUBY_AGENT_EVAL_FILE" => File.join(ROOT_DIR, eval_file),
      "RUBY_AGENT_EVAL_RESULT_FILE" => result_file,
    }
    _stdout, _stderr, _status = Open3.capture3(env, RbConfig.ruby, script, chdir: workspace)
    raise(StandardError, "#{script} wrote no result for #{id}") unless File.file?(result_file)
  end
end
