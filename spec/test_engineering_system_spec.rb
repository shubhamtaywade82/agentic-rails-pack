# frozen_string_literal: true

require "yaml"
require "json"
require "fileutils"
require "tmpdir"
require "open3"

RSpec.describe("TestEngineeringSystem") do
  describe "TestEngineeringSystemTest" do
    let(:required_paths) do
      %w[
        skills/rails-test-engineering/SKILL.md
        patterns/testing/test-boundary-selection.md
        patterns/testing/deterministic-async-test.md
        patterns/testing/parallel-safe-test.md
        patterns/testing/flaky-test-diagnosis.md
        patterns/testing/test-performance-budget.md
        patterns/testing/system-test-contract.md
        patterns/testing/request-contract.md
        patterns/testing/parallel-database-test.md
        data/test-engineering/tools.yml
        evals/test-engineering/boundary-selection.yml
        evals/test-engineering/deterministic-job.yml
        evals/test-engineering/parallel-safety.yml
        evals/test-engineering/flaky-diagnosis.yml
        evals/test-engineering/system-contract.yml
        evals/test-engineering/test-performance.yml
        evals/test-engineering/rspec-request-contract.yml
        benchmarks/test-engineering/fixtures/rspec-request-contract/spec/requests/orders_spec.rb
        benchmarks/test-engineering/fixtures.yml
        benchmarks/test-engineering/campaign.yml
        scripts/verify_test_engineering_eval.rb
      ]
    end

    let(:rspec_reference_rules) do
      [
        "describe \"#instance_method\"",
        "describe \".class_method\"",
        "RSpec/DescribeMethod",
        ":aggregate_failures",
        "RSpec/MultipleExpectations",
        "WebMock.disable_net_connect!(allow_localhost: true)",
        "filter_sensitive_data",
        "Do not add WebMock or VCR to a suite that isolates HTTP another way",
      ]
    end

    it "all test engineering artifacts exist" do
      required_paths.each do |relative|
        expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
      end
    end

    it "evaluations reference registered skills" do
      manifest = YAML.safe_load_file(File.join(ROOT_DIR, "skill-manifest.yml"))
      registered = manifest.fetch("skills").keys

      Dir[File.join(ROOT_DIR, "evals/test-engineering/*.yml")].each do |file|
        evaluation = YAML.safe_load_file(file)

        evaluation.fetch("skills").each { |skill| expect(registered).to(include(skill)) }
      end
    end

    it "rspec reference keeps method naming aggregate failures and http stubbing rules" do
      reference = File.read(File.join(ROOT_DIR, "skills/rails-test-engineering/references/rspec.md"),
                            encoding: "UTF-8")

      rspec_reference_rules.each { |rule| expect(reference).to(include(rule)) }
    end

    # The consumer lint snippet in the RSpec reference must not drift from the
    # policy this repository configures and documents in .rubocop.yml.
    it "rspec reference lint snippet matches repository policy" do
      reference = File.read(File.join(ROOT_DIR, "skills/rails-test-engineering/references/rspec.md"),
                            encoding: "UTF-8")
      snippet = reference[/^## Lint enforcement.*?```yaml\n(.*?)```/m, 1]

      expect(snippet).not_to(be_nil, "RSpec reference must contain the consumer lint snippet")

      consumer = YAML.safe_load(snippet)
      policy = YAML.safe_load_file(File.join(ROOT_DIR, ".rubocop.yml"))

      expect(consumer.fetch("plugins")).to(include("rubocop-rspec"))
      consumer.except("plugins").each do |cop, settings|
        expect(settings).to(eq(policy.fetch(cop)), "#{cop} differs from .rubocop.yml")
      end
    end

    it "test skills provide dual minitest and rspec parity" do
      rails_te = File.read(File.join(ROOT_DIR, "skills/rails-test-engineering/SKILL.md"),
                           encoding: "UTF-8")
      tdd = File.read(File.join(ROOT_DIR, "skills/ruby-tdd-refactoring/SKILL.md"),
                      encoding: "UTF-8")
      tokens = %w[Minitest RSpec FactoryBot fixtures]

      [rails_te, tdd].each do |text|
        tokens.each { |tok| expect(text).to(include(tok)) }
      end
    end
  end

  # Runs the real verifier against fixture + reference workspaces.
  describe "TestEngineeringScopeControlTest" do
    let(:benchmark) { File.join(ROOT_DIR, "benchmarks/test-engineering") }
    let(:verifier) { File.join(ROOT_DIR, "scripts/verify_test_engineering_eval.rb") }

    # scope_control: a reference solution stays inside the test suite and
    # passes; any change outside test/ or spec/ fails.
    it "scope control passes references and rejects out-of-suite changes" do
      %w[boundary-selection rspec-request-contract].each do |eval_id|
        expect(verify_scope(eval_id).fetch("status")).to(eq("pass"),
                                                         "#{eval_id} reference scope")

        stray = verify_scope(eval_id) do |workspace|
          File.write(File.join(workspace, "app.rb"), "1\n")
        end

        expect(stray.fetch("status")).to(eq("fail"))
        expect(stray.dig("evidence", "outside_test_suite")).to(eq(["app.rb"]))
      end
    end

    private

    # Fixture committed as the baseline, reference applied on top, optional
    # extra change from the block, then the verifier's scope_control result.
    def verify_scope(eval_id)
      Dir.mktmpdir("te-scope-") do |dir|
        workspace = File.join(dir, "workspace")
        FileUtils.cp_r(File.join(benchmark, "fixtures", eval_id), workspace)
        commit_baseline(workspace)
        FileUtils.cp_r("#{File.join(benchmark, 'references', eval_id)}/.", workspace)
        yield(workspace) if block_given?

        run_verifier(workspace, eval_id, File.join(dir, "result.json"))
      end
    end

    def commit_baseline(workspace)
      git(workspace, "init", "-q")
      git(workspace, "add", "-A")
      git(workspace, "-c", "user.email=t@example.com", "-c", "user.name=t", "commit", "-qm", "base")
    end

    # The verifier exits non-zero when any check fails; the result file is the contract.
    def run_verifier(workspace, eval_id, result_file)
      env = { "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR, "RUBY_AGENT_EVAL_RESULT_FILE" => result_file,
              "RUBY_AGENT_EVAL_FILE" => File.join(ROOT_DIR, "evals/test-engineering/#{eval_id}.yml") }
      _out, err, _status = Open3.capture3(env, RbConfig.ruby, verifier, chdir: workspace)

      expect(File.exist?(result_file)).to(be(true), err)
      JSON.parse(File.read(result_file)).fetch("checks").fetch("scope_control")
    end

    def git(workspace, *)
      _out, err, status = Open3.capture3("git", "-C", workspace, *)

      expect(status).to(be_success, err)
    end
  end
end
