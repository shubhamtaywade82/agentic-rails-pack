# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_test_run"

# The workspace test file is agent-editable. These tests pin three layers:
# the pure preservation comparison, the copy-based grading path, and the Rails
# verifier's `tests` check, which must fail a workspace test that weakened an
# original fixture assertion.
module FixtureTestRunSupport
  ROOT = File.expand_path("..", __dir__)
  # A plain_ruby_model fixture: these tests run in the default gate, which does
  # not boot bundled Rails applications. The bootable fixtures are covered by the
  # rails gate (bin/rails-fixtures), not here.
  FIXTURE = "validations-contract"
  FIXTURE_DIR = File.join(ROOT, "benchmarks", "rails", "fixtures", FIXTURE)
  TEST_FILE = "test/test_solution.rb"
  EVAL_FILE = File.join(ROOT, "evals", "rails", "validations-contract.yml")
  VERIFIER = File.join(ROOT, "scripts", "verify_rails_eval.rb")
  REFERENCE_DIR = File.join(ROOT, "benchmarks", "rails", "references", FIXTURE)
  REFERENCE_LIB = File.join(REFERENCE_DIR, "lib", "solution.rb")
  ORIGINAL_ASSERTION = "    assert_equal :blank, project.errors.details[:name].first[:type]\n"

  def pristine
    @pristine ||= File.binread(File.join(FIXTURE_DIR, TEST_FILE))
  end
end

class FixtureTestRunPreservationTest < Minitest::Test
  include FixtureTestRunSupport

  def preserves?(submitted)
    RubyAgentSkills::FixtureTestRun.preserves_pristine?(pristine, submitted)
  end

  def test_identical_file_preserves_the_original
    assert preserves?(pristine)
  end

  def test_appended_test_preserves_the_original
    appended = "  def test_extra\n    assert true\n  end\nend\n"

    assert preserves?(pristine.sub(/^end\s*\z/, appended))
  end

  def test_whitespace_only_changes_preserve_the_original
    assert preserves?(pristine.gsub(/^ +/) { |indent| " " * (indent.length + 2) })
  end

  def test_changed_assertion_does_not_preserve_the_original
    refute preserves?(pristine.sub(ORIGINAL_ASSERTION, "    assert_equal [], writer.events\n"))
  end

  def test_removed_assertion_does_not_preserve_the_original
    refute preserves?(pristine.sub(ORIGINAL_ASSERTION, ""))
  end

  def test_reordered_original_lines_do_not_preserve_the_original
    refute preserves?(pristine.lines.reverse.join)
  end

  def test_empty_submission_does_not_preserve_the_original
    refute preserves?("")
  end
end

class FixtureTestRunCallTest < Minitest::Test
  include FixtureTestRunSupport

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

  # Small self-contained fixture so the copy-based path is exercised without
  # depending on the Rails fixtures.
  def with_value_fixture
    Dir.mktmpdir("fixture-test-run") do |dir|
      fixture = File.join(dir, "fixture")
      FileUtils.mkdir_p(File.join(fixture, "test"))
      File.write(File.join(fixture, VALUE_TEST), VALUE_FIXTURE_TEST)
      workspace = File.join(dir, "workspace")
      FileUtils.mkdir_p(File.join(workspace, "lib"))
      File.write(File.join(workspace, "lib", "value.rb"), VALUE_LIB)
      yield fixture, workspace
    end
  end

  def write_workspace_test(workspace, text)
    FileUtils.mkdir_p(File.join(workspace, "test"))
    File.write(File.join(workspace, VALUE_TEST), text)
  end

  def run_value_call(fixture, workspace)
    RUNNER.call(workspace: workspace, fixture_root: fixture, test_file: VALUE_TEST)
  end

  def test_call_reports_an_untouched_workspace_as_preserved
    with_value_fixture do |fixture, workspace|
      write_workspace_test(workspace, File.read(File.join(fixture, VALUE_TEST)))
      result = run_value_call(fixture, workspace)

      assert_predicate result, :success?, result.output
      refute result.test_modified
      refute result.test_weakened
    end
  end

  def test_call_reports_an_extended_workspace_test_as_modified_but_preserved
    with_value_fixture do |fixture, workspace|
      extra = "  def test_extra\n    assert_equal 2, Value.answer\n  end\nend\n"
      original = File.read(File.join(fixture, VALUE_TEST))
      write_workspace_test(workspace, original.sub(/^end\s*\z/, extra))
      result = run_value_call(fixture, workspace)

      assert result.test_modified
      refute result.test_weakened
    end
  end

  # Grading still runs the pristine test, so the functional outcome is correct
  # here; the weakening is reported separately for the tests check to act on.
  def test_call_reports_an_edited_original_assertion_as_weakened
    with_value_fixture do |fixture, workspace|
      edited = File.read(File.join(fixture, VALUE_TEST)).sub("assert_equal 2", "assert true")
      write_workspace_test(workspace, edited)
      result = run_value_call(fixture, workspace)

      assert result.test_modified
      assert result.test_weakened
      assert_predicate result, :success?, result.output
    end
  end

  def test_call_reports_a_deleted_workspace_test_as_weakened
    with_value_fixture do |fixture, workspace|
      result = run_value_call(fixture, workspace)

      assert result.test_modified
      assert result.test_weakened
    end
  end
end

class FixtureTestRunVerifierTest < Minitest::Test
  include FixtureTestRunSupport

  def grade_reference_workspace(workspace_test_text)
    Dir.mktmpdir("rails-eval-workspace") do |workspace|
      write_reference_workspace(workspace, workspace_test_text)
      Dir.mktmpdir("rails-eval-result") { |result_dir| run_verifier(workspace, result_dir) }
    end
  end

  def write_reference_workspace(workspace, test_text)
    FileUtils.mkdir_p(File.join(workspace, "lib"))
    FileUtils.mkdir_p(File.join(workspace, "test"))
    FileUtils.cp(REFERENCE_LIB, File.join(workspace, "lib", "solution.rb"))
    File.binwrite(File.join(workspace, TEST_FILE), test_text)
  end

  def run_verifier(workspace, result_dir)
    result_file = File.join(result_dir, "result.json")
    stdout, stderr, status = Open3.capture3(
      verifier_env(result_file), RbConfig.ruby, VERIFIER, chdir: workspace
    )
    result = File.file?(result_file) ? JSON.parse(File.read(result_file, encoding: "UTF-8")) : nil
    [status, result, stdout + stderr]
  end

  def verifier_env(result_file)
    {
      "RUBY_AGENT_EVAL_ROOT" => ROOT,
      "RUBY_AGENT_EVAL_FILE" => EVAL_FILE,
      "RUBY_AGENT_EVAL_RESULT_FILE" => result_file
    }
  end

  def weakened_test
    pristine.sub(ORIGINAL_ASSERTION, "    assert true\n")
  end

  def test_verifier_passes_the_reference_with_the_original_test
    status, result, output = grade_reference_workspace(pristine)

    assert_predicate status, :success?, output
    assert_equal "pass", result.dig("checks", "tests", "status")
  end

  def test_verifier_fails_the_tests_check_when_an_original_assertion_is_weakened
    _status, result, _output = grade_reference_workspace(weakened_test)
    evidence = result.dig("checks", "tests", "evidence")

    assert_equal "fail", result.dig("checks", "tests", "status")
    assert_includes evidence, "removes or alters original fixture assertions"
  end

  def test_verifier_exits_nonzero_when_an_original_assertion_is_weakened
    status, _result, output = grade_reference_workspace(weakened_test)

    refute_predicate status, :success?, output
  end

  def test_weakening_does_not_change_the_functional_check
    _status, result, _output = grade_reference_workspace(weakened_test)

    assert_equal "pass", result.dig("checks", "functional", "status")
  end
end
