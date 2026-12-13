# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_test_run"

# Support files are fixture-owned seams the grader restores before running the
# test: a bootable application's Gemfile, config and test helper. These tests pin
# that restoration, the path guard that keeps restoration inside the scratch
# directory, the bundled-mode refusal, and the interpreter command per mode.
class FixtureTestRunSupportPathsTest < Minitest::Test
  RUNNER = RubyAgentSkills::FixtureTestRun
  TEST = "test/support_value_test.rb"
  SUPPORT = "test/support.rb"
  FIXTURE_TEST = <<~RUBY
    require "minitest/autorun"
    require_relative "support"
    require_relative "../lib/value"

    class SupportValueTest < Minitest::Test
      def test_answer_matches_support
        assert_equal SUPPORT_VALUE, Value.answer
      end
    end
  RUBY

  SUPPORT_SOURCE = "SUPPORT_VALUE = 2\n"
  VALUE_LIB = "class Value\n  def self.answer = 2\nend\n"

  # Pristine fixture defines SUPPORT_VALUE = 2; the workspace starts identical.
  def with_fixture
    Dir.mktmpdir("fixture-support-paths") do |dir|
      fixture = File.join(dir, "fixture")
      workspace = File.join(dir, "workspace")
      write_tree(fixture, TEST => FIXTURE_TEST, SUPPORT => SUPPORT_SOURCE)
      write_tree(workspace,
                 TEST => FIXTURE_TEST, SUPPORT => SUPPORT_SOURCE, "lib/value.rb" => VALUE_LIB)
      yield fixture, workspace
    end
  end

  def write_tree(root, files)
    files.each do |relative, text|
      path = File.join(root, relative)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, text)
    end
  end

  def test_tampered_support_file_is_restored_before_grading
    with_fixture do |fixture, workspace|
      File.write(File.join(workspace, SUPPORT), "SUPPORT_VALUE = 99\n")

      result = RUNNER.call(workspace: workspace, fixture_root: fixture, test_file: TEST,
                           support_paths: [SUPPORT])

      assert_predicate result, :success?, result.output
    end
  end

  def test_tampered_support_file_passes_only_when_it_is_not_restored
    with_fixture do |fixture, workspace|
      File.write(File.join(workspace, SUPPORT), "SUPPORT_VALUE = 99\n")

      result = RUNNER.call(workspace: workspace, fixture_root: fixture, test_file: TEST)

      refute_predicate result, :success?, "an unlisted support file must not be restored"
    end
  end

  def test_support_path_outside_the_scratch_directory_is_refused_before_any_copy
    with_fixture do |fixture, workspace|
      ["../outside.rb", "/etc/passwd", "test/../../escape.rb", ""].each do |unsafe|
        assert_raises(ArgumentError, unsafe.inspect) do
          RUNNER.call(workspace: workspace, fixture_root: fixture, test_file: TEST,
                      support_paths: [unsafe])
        end
      end
    end
  end

  def test_bundled_fixture_without_a_gemfile_is_refused
    with_fixture do |fixture, workspace|
      error = assert_raises(ArgumentError) do
        RUNNER.call(workspace: workspace, fixture_root: fixture, test_file: TEST, bundled: true)
      end

      assert_includes error.message, "no Gemfile"
    end
  end

  def test_command_uses_bundle_exec_only_for_bundled_fixtures
    assert_equal ["ruby", "-Ilib", TEST], RUNNER.command(test_file: TEST, bundled: false)
    assert_equal ["bundle", "exec", "ruby", "-Ilib", TEST],
                 RUNNER.command(test_file: TEST, bundled: true)
  end

  def test_plain_fixture_runs_without_bundler_environment
    with_fixture do |_fixture, workspace|
      stdout, stderr, status = RUNNER.execute(dir: workspace, test_file: TEST)

      assert_predicate status, :success?, stdout + stderr
    end
  end
end
