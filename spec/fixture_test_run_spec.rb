# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_test_run"

# The workspace test file is agent-editable. These tests pin three layers:
# the pure preservation comparison, the copy-based grading path, and the Rails
# verifier's `tests` check, which must fail a workspace test that weakened an
# original fixture assertion.
module FixtureTestRunSupport
  # A plain_ruby_model fixture: these tests run in the default gate, which does
  # not boot bundled Rails applications. The bootable fixtures are covered by the
  # rails gate (bin/rails-fixtures), not here.
  FIXTURE = "rails-node-backend-seam"
  FIXTURE_DIR = File.join(ROOT_DIR, "benchmarks", "rails", "fixtures", FIXTURE)
  TEST_FILE = "test/test_solution.rb"
  EVAL_FILE = File.join(ROOT_DIR, "evals", "rails", "node-backend-seam.yml")
  VERIFIER = File.join(ROOT_DIR, "scripts", "verify_rails_eval.rb")
  REFERENCE_DIR = File.join(ROOT_DIR, "benchmarks", "rails", "references", FIXTURE)
  REFERENCE_LIB = File.join(REFERENCE_DIR, "lib", "solution.rb")
  ORIGINAL_ASSERTION = "    assert_equal :created, result[:status]\n"
  RUNNER = RubyAgentSkills::FixtureTestRun
  VALUE_TEST = "test/test_value.rb"
  VALUE_LIB = "class Value\n  def self.answer\n    2\n  end\nend\n"
  VALUE_FIXTURE_TEST = <<~RUBY
    require "minitest/autorun"
    require_relative "../lib/value"

    class ValueTest < Minitest::Test
      def test_answer
        assert_equal 2, Value.answer
      end
    end
  RUBY
end

RSpec.describe("FixtureTestRun") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:pristine) do
    File.binread(
      File.join(FixtureTestRunSupport::FIXTURE_DIR, FixtureTestRunSupport::TEST_FILE),
    )
  end

  describe "FixtureTestRunPreservationTest" do
    def preserves?(submitted)
      FixtureTestRunSupport::RUNNER.preserves_pristine?(pristine, submitted)
    end

    it "identical file preserves the original" do
      expect(preserves?(pristine)).to(be(true))
    end

    it "appended test preserves the original" do
      appended = "  def test_extra\n    assert true\n  end\nend\n"

      expect(preserves?(pristine.sub(/^end\s*\z/, appended))).to(be(true))
    end

    it "whitespace only changes preserve the original" do
      expanded = pristine.gsub(/^ +/) { |indent| " " * (indent.length + 2) }

      expect(preserves?(expanded)).to(be(true))
    end

    it "changed assertion does not preserve the original" do
      changed = pristine.sub(
        FixtureTestRunSupport::ORIGINAL_ASSERTION,
        "    assert_equal [], writer.events\n",
      )

      expect(preserves?(changed)).to(be(false))
    end

    it "removed assertion does not preserve the original" do
      removed = pristine.sub(FixtureTestRunSupport::ORIGINAL_ASSERTION, "")

      expect(preserves?(removed)).to(be(false))
    end

    it "reordered original lines do not preserve the original" do
      expect(preserves?(pristine.lines.reverse.join)).to(be(false))
    end

    it "empty submission does not preserve the original" do
      expect(preserves?("")).to(be(false))
    end
  end

  describe "FixtureTestRunCallTest" do
    # Small self-contained fixture so the copy-based path is exercised without
    # depending on the Rails fixtures.
    def with_value_fixture
      Dir.mktmpdir("fixture-test-run") do |dir|
        fixture = File.join(dir, "fixture")
        FileUtils.mkdir_p(File.join(fixture, "test"))
        File.write(
          File.join(fixture, FixtureTestRunSupport::VALUE_TEST),
          FixtureTestRunSupport::VALUE_FIXTURE_TEST,
        )
        workspace = File.join(dir, "workspace")
        FileUtils.mkdir_p(File.join(workspace, "lib"))
        File.write(File.join(workspace, "lib", "value.rb"), FixtureTestRunSupport::VALUE_LIB)
        yield(fixture, workspace)
      end
    end

    def write_workspace_test(workspace, text)
      FileUtils.mkdir_p(File.join(workspace, "test"))
      File.write(File.join(workspace, FixtureTestRunSupport::VALUE_TEST), text)
    end

    def run_value_call(fixture, workspace)
      FixtureTestRunSupport::RUNNER.call(
        workspace:, fixture_root: fixture, test_file: FixtureTestRunSupport::VALUE_TEST,
      )
    end

    it "call reports an untouched workspace as preserved" do
      with_value_fixture do |fixture, workspace|
        write_workspace_test(
          workspace,
          File.read(File.join(fixture, FixtureTestRunSupport::VALUE_TEST)),
        )
        result = run_value_call(fixture, workspace)

        expect(result).to(be_success, result.output)
        expect(result.test_modified).to(be(false))
        expect(result.test_weakened).to(be(false))
      end
    end

    it "call reports an extended workspace test as modified but preserved" do
      with_value_fixture do |fixture, workspace|
        extra = "  def test_extra\n    assert_equal 2, Value.answer\n  end\nend\n"
        original = File.read(File.join(fixture, FixtureTestRunSupport::VALUE_TEST))
        write_workspace_test(workspace, original.sub(/^end\s*\z/, extra))
        result = run_value_call(fixture, workspace)

        expect(result.test_modified).to(be(true))
        expect(result.test_weakened).to(be(false))
      end
    end

    # Grading still runs the pristine test, so the functional outcome is correct
    # here; the weakening is reported separately for the tests check to act on.
    it "call reports an edited original assertion as weakened" do
      with_value_fixture do |fixture, workspace|
        original = File.read(File.join(fixture, FixtureTestRunSupport::VALUE_TEST))
        edited = original.sub("assert_equal 2", "assert true")
        write_workspace_test(workspace, edited)
        result = run_value_call(fixture, workspace)

        expect(result.test_modified).to(be(true))
        expect(result.test_weakened).to(be(true))
        expect(result).to(be_success, result.output)
      end
    end

    it "call reports a deleted workspace test as weakened" do
      with_value_fixture do |fixture, workspace|
        result = run_value_call(fixture, workspace)

        expect(result.test_modified).to(be(true))
        expect(result.test_weakened).to(be(true))
      end
    end
  end

  describe "FixtureTestRunVerifierTest" do
    def grade_reference_workspace(workspace_test_text)
      Dir.mktmpdir("rails-eval-workspace") do |workspace|
        write_reference_workspace(workspace, workspace_test_text)
        Dir.mktmpdir("rails-eval-result") { |result_dir| run_verifier(workspace, result_dir) }
      end
    end

    def write_reference_workspace(workspace, test_text)
      FileUtils.mkdir_p(File.join(workspace, "lib"))
      FileUtils.mkdir_p(File.join(workspace, "test"))
      FileUtils.cp(FixtureTestRunSupport::REFERENCE_LIB, File.join(workspace, "lib", "solution.rb"))
      File.binwrite(File.join(workspace, FixtureTestRunSupport::TEST_FILE), test_text)
    end

    def run_verifier(workspace, result_dir)
      result_file = File.join(result_dir, "result.json")
      stdout, stderr, status = Open3.capture3(
        verifier_env(result_file), RbConfig.ruby, FixtureTestRunSupport::VERIFIER, chdir: workspace
      )
      result = File.file?(result_file) ? JSON.parse(File.read(result_file, encoding: "UTF-8")) : nil
      [status, result, stdout + stderr]
    end

    def verifier_env(result_file)
      {
        "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR,
        "RUBY_AGENT_EVAL_FILE" => FixtureTestRunSupport::EVAL_FILE,
        "RUBY_AGENT_EVAL_RESULT_FILE" => result_file,
      }
    end

    def weakened_test
      pristine.sub(FixtureTestRunSupport::ORIGINAL_ASSERTION, "    assert true\n")
    end

    it "verifier passes the reference with the original test" do
      status, result, output = grade_reference_workspace(pristine)

      expect(status).to(be_success, output)
      expect(result.dig("checks", "tests", "status")).to(eq("pass"))
    end

    it "verifier fails the tests check when an original assertion is weakened" do
      _status, result, _output = grade_reference_workspace(weakened_test)
      evidence = result.dig("checks", "tests", "evidence")

      expect(result.dig("checks", "tests", "status")).to(eq("fail"))
      expect(evidence).to(include("removes or alters original fixture assertions"))
    end

    it "verifier exits nonzero when an original assertion is weakened" do
      status, _result, output = grade_reference_workspace(weakened_test)

      expect(status).not_to(be_success, output)
    end

    it "weakening does not change the functional check" do
      _status, result, _output = grade_reference_workspace(weakened_test)

      expect(result.dig("checks", "functional", "status")).to(eq("pass"))
    end
  end
end
