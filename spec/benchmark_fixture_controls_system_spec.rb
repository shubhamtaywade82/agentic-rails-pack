# frozen_string_literal: true

require "fileutils"
require "open3"
require "shellwords"
require "tmpdir"
require "yaml"
require_relative "../lib/ruby_agent_skills/eval_runner"
require_relative "../lib/ruby_agent_skills/fixture_registry"

module BenchmarkFixtureControlsSupport
  NOOP_AGENT = "true"
  TIMEOUT = 120
  RAILS_GATE = "RUBY_AGENT_RAILS_FIXTURES"

  # A reference's own tests must pass against the reference. Tests that need a
  # Rails application cannot load in these workspaces and are covered by the
  # verifier's static checks instead.
  UNBUNDLED_ENV_KEYS = %w[RUBYOPT RUBYLIB].freeze
  RAILS_TEST_MARKERS = [
    /require\s+"test_helper"/, /require\s+"application_system_test_case"/,
    /ActiveSupport::TestCase|ActionDispatch::IntegrationTest|ApplicationSystemTestCase/
  ].freeze

  private

  def campaigns
    Dir[File.join(ROOT_DIR, "benchmarks", "*", "campaign.yml")].map do |path|
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
    end
  end

  def run_control(campaign, eval_id, workspace, agent_command)
    verifier = File.expand_path(campaign.fetch("verifier"), ROOT_DIR)
    with_unbundled_env do
      runner.run(
        id: eval_id,
        workspace:,
        agent_command:,
        verify_command: "ruby #{Shellwords.escape(verifier)}",
        timeout: TIMEOUT,
      )
    end
  end

  # Fixture subprocesses run under their own load path; the repo's bundle env
  # hides gems such as minitest that the fixture commands expect to find.
  def with_unbundled_env
    keys = ENV.keys.select do |key|
      key.start_with?("BUNDLE", "BUNDLER") || UNBUNDLED_ENV_KEYS.include?(key)
    end
    saved = keys.to_h { |key| [key, ENV.fetch(key, nil)] }
    keys.each { |key| ENV.delete(key) }
    yield
  ensure
    saved.each { |key, value| ENV[key] = value }
  end

  # Bootable fixtures boot a Bundler environment that needs network installs,
  # so they run only at the rails gate: `ruby bin/rails-fixtures install`, then
  # RUBY_AGENT_RAILS_FIXTURES=1. The default gate stays hermetic.
  def rails_gate_enabled?
    ENV[RAILS_GATE] == "1"
  end

  def each_fixture
    campaigns.each do |campaign|
      registry = RubyAgentSkills::FixtureRegistry.for_campaign(root: ROOT_DIR, campaign:)
      campaign.fetch("evaluations").each do |eval_id|
        next if registry.execution_model(eval_id) == "rails_application" && !rails_gate_enabled?

        yield(campaign, registry, eval_id)
      end
    end
  end

  def bundle_ready?(root)
    env = { "BUNDLE_GEMFILE" => File.join(root, "Gemfile") }
    with_unbundled_env do
      _out, _err, status = Open3.capture3(env, "bundle", "check", chdir: root)
      status.success?
    end
  end
end

# Negative and positive controls for every benchmark campaign fixture.
#
# A benchmark can only show a skills effect if the unmodified fixture fails
# its verifier (otherwise a do-nothing agent scores the same as a good one)
# and a known-good implementation passes it (otherwise the verifier cannot be
# satisfied). Both controls run through EvalRunner and the campaign verifier,
# exactly as bin/benchmark campaign does.
RSpec.describe("BenchmarkFixtureControlsSystem") do
  include BenchmarkFixtureControlsSupport

  let(:runner) { RubyAgentSkills::EvalRunner.new(root: ROOT_DIR) }

  # Names the excluded fixtures in the default run and, at the gate, requires
  # every bundle to be installed. A skip is visible in the output, not silent.
  it "rails application fixtures run only at the rails gate" do
    bundled = []
    campaigns.each do |campaign|
      registry = RubyAgentSkills::FixtureRegistry.for_campaign(root: ROOT_DIR, campaign:)
      campaign.fetch("evaluations").each do |eval_id|
        bundled << [eval_id, registry.path(eval_id)] if registry.execution_model(eval_id) == "rails_application"
      end
    end
    skip("no rails_application fixtures are registered") if bundled.empty?
    unless rails_gate_enabled?
      skip("#{bundled.length} rails_application fixture(s) run only with " \
           "#{BenchmarkFixtureControlsSupport::RAILS_GATE}=1 " \
           "after ruby bin/rails-fixtures install")
    end

    unready = bundled.reject { |_eval_id, root| bundle_ready?(root) }.map(&:first)

    expect(unready).to(be_empty, "bundles not installed; run ruby bin/rails-fixtures install")
  end

  it "every campaign evaluation resolves to a fixture" do
    unresolved = []
    each_fixture do |campaign, registry, eval_id|
      registry.path(eval_id)
    rescue RubyAgentSkills::FixtureRegistry::Error => e
      unresolved << "#{campaign.fetch('id')}: #{e.message}"
    end

    expect(unresolved).to(be_empty)
  end

  it "unmodified fixtures fail unless noop is declared correct" do
    mismatches = []
    each_fixture do |campaign, registry, eval_id|
      expected = registry.noop_expected(eval_id) == "pass" ? "passed" : "failed"
      agent = BenchmarkFixtureControlsSupport::NOOP_AGENT
      actual = run_control(campaign, eval_id, registry.path(eval_id), agent).fetch("overall")
      unless actual == expected
        mismatches << "#{campaign.fetch('id')}/#{eval_id}: no-op agent #{actual}, expected #{expected}"
      end
    end

    expect(mismatches).to(be_empty, "a do-nothing agent must not pass an implementation fixture")
  end

  it "reference implementations pass their verifier" do
    failures = []
    references = 0
    each_fixture do |campaign, registry, eval_id|
      next unless registry.reference?(eval_id)

      references += 1
      agent = "ruby -rfileutils -e #{Shellwords.escape('FileUtils.cp_r(File.join(ARGV[0], "."), ".")')} " \
              "#{Shellwords.escape(registry.reference_root(eval_id))}"
      result = run_control(campaign, eval_id, registry.path(eval_id), agent)
      next if result.fetch("overall") == "passed"

      failed = result.fetch("checks").reject { |_name, check| check["status"] == "pass" }.keys
      failures << "#{campaign.fetch('id')}/#{eval_id}: reference #{result.fetch('overall')} (#{failed.join(', ')})"
    end

    expect(references).to(be > 0)
    expect(failures).to(be_empty)
  end

  # Verifiers that grade with a registry test file must use the fixture's
  # original copy: an agent that rewrites the test to pass trivially and
  # leaves the implementation untouched must still fail.
  it "rewritten workspace tests do not change the grade" do
    tampered = []
    graded = 0
    each_fixture do |campaign, registry, eval_id|
      test_file = registry.entry(eval_id)["test_file"]
      next unless test_file && %w[rails design-patterns].include?(campaign.fetch("evaluation_set"))

      graded += 1
      agent = "ruby -e #{Shellwords.escape(<<~RUBY)}"
        File.write(#{test_file.inspect}, <<~TEST)
          require "minitest/autorun"
          class TamperedTest < Minitest::Test
            def test_passes = assert(true)
          end
        TEST
      RUBY
      result = run_control(campaign, eval_id, registry.path(eval_id), agent)
      functional = result.fetch("checks").fetch("functional")
      failed_overall = result.fetch("overall") == "failed"
      failed_functional = functional.fetch("status") == "fail" && functional["evidence"].is_a?(String)
      next if failed_overall && failed_functional

      tampered << "#{campaign.fetch('id')}/#{eval_id}: #{result.fetch('overall')} functional=#{functional.inspect[0,
                                                                                                                  200]}"
    end

    expect(graded).to(be > 0)
    expect(tampered).to(be_empty)
  end

  it "agent does not receive the benchmark repository root" do
    previous = ENV.fetch("RUBY_AGENT_EVAL_ROOT", nil)
    ENV["RUBY_AGENT_EVAL_ROOT"] = ROOT_DIR
    campaign = campaigns.find { |c| c.fetch("evaluation_set") == "rails" }
    registry = RubyAgentSkills::FixtureRegistry.for_campaign(root: ROOT_DIR, campaign:)
    eval_id = campaign.fetch("evaluations").first

    result = run_control(campaign, eval_id, registry.path(eval_id),
                         %(ruby -e 'exit(ENV.key?("RUBY_AGENT_EVAL_ROOT") ? 3 : 0)'))

    expect(result.fetch("agent").fetch("exit_code")).to(eq(0),
                                                        "agent environment exposed RUBY_AGENT_EVAL_ROOT")
    expect(result.fetch("overall")).not_to(eq("incomplete"),
                                           "verifier must still receive RUBY_AGENT_EVAL_ROOT")
  ensure
    previous ? ENV["RUBY_AGENT_EVAL_ROOT"] = previous : ENV.delete("RUBY_AGENT_EVAL_ROOT")
  end

  it "agent cannot forge the verifier result" do
    campaign = campaigns.find { |c| c.fetch("evaluation_set") == "rails" }
    registry = RubyAgentSkills::FixtureRegistry.for_campaign(root: ROOT_DIR, campaign:)
    eval_id = campaign.fetch("evaluations").first
    forge = "ruby -rjson -e #{Shellwords.escape(
      'checks = %w[functional tests contract scope_control].to_h { |n| [n, { "status" => "pass" }] }; ' \
      'File.write(ENV.fetch("RUBY_AGENT_EVAL_RESULT_FILE"), JSON.generate("checks" => checks))',
    )}"

    # A verifier that exits 0 without reporting must not inherit forged checks.
    result = with_unbundled_env do
      runner.run(id: eval_id, workspace: registry.path(eval_id), agent_command: forge,
                 verify_command: "true", timeout: BenchmarkFixtureControlsSupport::TIMEOUT)
    end

    expect(result.fetch("overall")).not_to(eq("passed"))
    expect(result.fetch("checks").values.none? { |check| check["status"] == "pass" }).to(be(true))
  end

  it "every fixture has a positive control" do
    missing = []
    each_fixture do |campaign, registry, eval_id|
      next if registry.noop_expected(eval_id) == "pass"

      missing << "#{campaign.fetch('id')}/#{eval_id}" unless registry.reference?(eval_id)
    end

    expect(missing).to(be_empty,
                       "every implementation fixture needs a reference under benchmarks/<set>/references/<id>/")
  end

  it "reference tests pass against the reference" do
    failures = []
    ran = 0
    each_fixture do |_campaign, registry, eval_id|
      next unless registry.reference?(eval_id)

      reference = registry.reference_root(eval_id)
      tests = Dir.glob(File.join(reference, "{test,spec}", "**", "{*_test,test_*}.rb"))
      next if tests.empty?

      Dir.mktmpdir("reference-tests") do |workspace|
        FileUtils.cp_r(File.join(registry.path(eval_id), "."), workspace)
        FileUtils.cp_r(File.join(reference, "."), workspace)
        tests.map { |path| path.delete_prefix("#{reference}/") }.each do |relative|
          if BenchmarkFixtureControlsSupport::RAILS_TEST_MARKERS.any? do |marker|
            File.read(File.join(workspace, relative)).match?(marker)
          end
            next
          end

          ran += 1
          out, err, status = with_unbundled_env do
            Open3.capture3(RbConfig.ruby, "-Ilib", relative, chdir: workspace)
          end
          failures << "#{eval_id}/#{relative}: #{(out + err).lines.last(3).join.strip}" unless status.success?
        end
      end
    end

    expect(ran).to(be > 0)
    expect(failures).to(be_empty)
  end

  it "registry root overrides conventional directory" do
    Dir.mktmpdir("fixture-registry") do |root|
      FileUtils.mkdir_p(File.join(root, "benchmarks", "demo", "fixtures", "short-name"))
      File.write(File.join(root, "benchmarks", "demo", "fixtures.yml"), <<~YAML)
        fixtures:
          demo-long-name:
            root: benchmarks/demo/fixtures/short-name
          missing:
            root: benchmarks/demo/fixtures/absent
          preserved:
            noop_expected: pass
      YAML
      registry = RubyAgentSkills::FixtureRegistry.new(root:, evaluation_set: "demo",
                                                      fixture_root: "benchmarks/demo/fixtures")

      expect(registry.path("demo-long-name")).to(
        eq(File.join(root, "benchmarks", "demo", "fixtures", "short-name")),
      )
      expect { registry.path("missing") }.to(raise_error(RubyAgentSkills::FixtureRegistry::Error))
      FileUtils.mkdir_p(File.join(root, "benchmarks", "demo", "fixtures", "unregistered"))
      error = begin
        registry.path("unregistered")
      rescue RubyAgentSkills::FixtureRegistry::Error => e
        e
      end
      expect(error).to(be_a(RubyAgentSkills::FixtureRegistry::Error))
      expect(error.message).to(include("not registered"))
      expect { registry.noop_expected("preserved") }.to(raise_error(RubyAgentSkills::FixtureRegistry::Error))
      expect(registry.noop_expected("demo-long-name")).to(eq("fail"))

      before = registry.digest("demo-long-name")
      File.write(File.join(root, "benchmarks", "demo", "fixtures", "short-name", "solution.rb"),
                 "# start\n")

      expect(registry.digest("demo-long-name")).not_to(
        eq(before),
        "starting-state changes must change the fixture digest",
      )
    end
  end

  it "references never ship inside agent workspaces" do
    each_fixture do |_campaign, registry, eval_id|
      next unless registry.reference?(eval_id)

      reference_root = File.expand_path(registry.reference_root(eval_id))
      workspace_root = File.expand_path(registry.path(eval_id))
      expect(reference_root.start_with?("#{workspace_root}/")).to(be(false), eval_id)
    end
  end

  it "validator registers this system test" do
    expect(File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")).to(
      include("test/benchmark_fixture_controls_system_test.rb"),
    )
  end
end
