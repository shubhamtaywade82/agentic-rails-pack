# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"
require "yaml"

# The rails-adversarial verifier grades behavior only: visible tests plus a
# withheld production-condition test. Its value rests on two properties this
# test pins for every fixture: a reference solution passes every check, and
# each negative control passes the visible tests but fails the withheld one.
RSpec.describe("RailsAdversarialBenchmarkSystem") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:family) { File.join(ROOT_DIR, "benchmarks", "rails-adversarial") }
  let(:verifier) { File.join(ROOT_DIR, "scripts", "verify_rails_adversarial_eval.rb") }
  let(:fixture_ids) { YAML.safe_load_file(File.join(family, "fixtures.yml")).fetch("fixtures").keys.sort }

  it "every fixture has reference withheld test and evaluation" do
    required = fixture_ids.flat_map do |id|
      [File.join(family, "references", id, "lib"),
       File.join(family, "withheld", id, "test_withheld.rb"),
       File.join(ROOT_DIR, "evals", "rails-adversarial", "#{id}.yml")]
    end

    expect(fixture_ids).not_to(be_empty)
    expect(required.reject { |path| File.exist?(path) }).to(be_empty)
  end

  it "reference solutions pass every check" do
    fixture_ids.each do |id|
      checks = grade(id, File.join(family, "references", id))

      checks.each do |name, result|
        expect(result.fetch("status")).to(eq("pass"), "#{id} #{name}")
      end
    end
  end

  it "negative controls pass visible tests but fail withheld" do
    controls = Dir[File.join(family, "controls", "*", "*")].select { |dir| File.directory?(dir) }

    expect(controls).not_to(be_empty)
    controls.each do |control|
      checks = grade(File.basename(control), control)
      label = control.delete_prefix("#{family}/")

      expect(checks.dig("functional", "status")).to(eq("pass"), "#{label} functional")
      expect(checks.dig("adversarial", "status")).to(eq("fail"), "#{label} adversarial")
    end
  end

  # Exact per-condition outcomes: a control must fail the condition it is
  # documented to miss, and pass the rest. An "error" would fail this equality,
  # so an exception cannot stand in for the intended assertion failure.
  it "callback cascade conditions fail only where each control is documented to" do
    {
      File.join("controls", "naive", "callback-cascade") => conditions("fail", "fail"),
      File.join("controls", "partial", "callback-cascade") => conditions("pass", "fail"),
      File.join("references", "callback-cascade") => conditions("pass", "pass"),
    }.each do |relative, expected|
      checks = grade("callback-cascade", File.join(family, relative))

      expect(checks.dig("adversarial", "conditions")).to(eq(expected), relative)
    end
  end

  it "callback cascade conditions match its evaluation cases" do
    checks = grade("callback-cascade", File.join(family, "references", "callback-cascade"))
    eval_path = File.join(ROOT_DIR, "evals", "rails-adversarial", "callback-cascade.yml")
    cases = YAML.safe_load_file(eval_path).fetch("cases")
                .map { |scenario| scenario.fetch("name").tr("-", "_") }

    expect(checks.dig("adversarial", "conditions").keys.sort).to(eq(cases.sort))
  end

  it "changes outside lib and test fail scope control" do
    id = fixture_ids.first
    checks = grade(id, File.join(family, "references", id)) do |workspace|
      File.write(File.join(workspace, "notes.txt"), "stray\n")
    end

    expect(checks.dig("scope_control", "status")).to(eq("fail"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/rails_adversarial_benchmark_system_test.rb"))
  end

  private

  def conditions(update_refire, import_skips_hooks)
    { "update_refire" => update_refire, "import_skips_hooks" => import_skips_hooks }
  end

  # Fixture committed as the baseline, the solution overlaid on top, an
  # optional extra change, then the verifier's checks.
  def grade(id, solution_dir)
    Dir.mktmpdir("rails-adversarial-test") do |dir|
      workspace = File.join(dir, "workspace")
      FileUtils.cp_r(File.join(family, "fixtures", id), workspace)
      commit_baseline(workspace)
      FileUtils.cp_r("#{solution_dir}/.", workspace)
      yield(workspace) if block_given?

      run_verifier(workspace, id, File.join(dir, "result.json"))
    end
  end

  def commit_baseline(workspace)
    git(workspace, "init", "-q")
    git(workspace, "add", "-A")
    git(workspace, "-c", "user.email=t@example.com", "-c", "user.name=t", "commit", "-qm", "base")
  end

  # The verifier exits non-zero when any check fails; the result file is the contract.
  def run_verifier(workspace, id, result_file)
    env = { "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR, "RUBY_AGENT_EVAL_RESULT_FILE" => result_file,
            "RUBY_AGENT_EVAL_FILE" => File.join(ROOT_DIR, "evals", "rails-adversarial", "#{id}.yml") }
    _out, err, _status = Open3.capture3(env, RbConfig.ruby, verifier, chdir: workspace)

    expect(File.exist?(result_file)).to(be(true), err)
    JSON.parse(File.read(result_file)).fetch("checks")
  end

  def git(workspace, *)
    _out, err, status = Open3.capture3("git", "-C", workspace, *)

    expect(status).to(be_success, err)
  end
end
