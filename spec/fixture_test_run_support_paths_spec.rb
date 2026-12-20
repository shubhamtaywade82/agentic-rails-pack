# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_test_run"

# Support files are fixture-owned seams the grader restores before running the
# test: a bootable application's Gemfile, config and test helper. These tests pin
# that restoration, the path guard that keeps restoration inside the scratch
# directory, the bundled-mode refusal, and the interpreter command per mode.
RSpec.describe("FixtureTestRunSupportPaths") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:test_file) { "test/support_value_test.rb" }
  let(:support_file) { "test/support.rb" }
  let(:fixture_test) do
    <<~RUBY
      require "minitest/autorun"
      require_relative "support"
      require_relative "../lib/value"

      class SupportValueTest < Minitest::Test
        def test_answer_matches_support
          assert_equal SUPPORT_VALUE, Value.answer
        end
      end
    RUBY
  end
  let(:support_source) { "SUPPORT_VALUE = 2\n" }
  let(:value_lib) { "class Value\n  def self.answer = 2\nend\n" }

  def runner
    RubyAgentSkills::FixtureTestRun
  end

  # Pristine fixture defines SUPPORT_VALUE = 2; the workspace starts identical.
  def with_fixture
    Dir.mktmpdir("fixture-support-paths") do |dir|
      fixture = File.join(dir, "fixture")
      workspace = File.join(dir, "workspace")
      write_tree(fixture, test_file => fixture_test, support_file => support_source)
      write_tree(workspace,
                 test_file => fixture_test, support_file => support_source,
                 "lib/value.rb" => value_lib)
      yield(fixture, workspace)
    end
  end

  def write_tree(root, files)
    files.each do |relative, text|
      path = File.join(root, relative)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, text)
    end
  end

  it "restores a tampered support file before grading" do
    with_fixture do |fixture, workspace|
      File.write(File.join(workspace, support_file), "SUPPORT_VALUE = 99\n")

      result = runner.call(workspace:, fixture_root: fixture, test_file:,
                           support_paths: [support_file])

      expect(result).to(be_success, result.output)
    end
  end

  it "passes with a tampered support file only when it is not restored" do
    with_fixture do |fixture, workspace|
      File.write(File.join(workspace, support_file), "SUPPORT_VALUE = 99\n")

      result = runner.call(workspace:, fixture_root: fixture, test_file:)

      expect(result).not_to(be_success, "an unlisted support file must not be restored")
    end
  end

  it "refuses a support path outside the scratch directory before any copy" do
    with_fixture do |fixture, workspace|
      ["../outside.rb", "/etc/passwd", "test/../../escape.rb", ""].each do |unsafe|
        expect {
          runner.call(workspace:, fixture_root: fixture, test_file:,
                      support_paths: [unsafe])
        }.to(raise_error(ArgumentError), unsafe.inspect)
      end
    end
  end

  it "refuses a bundled fixture without a Gemfile" do
    with_fixture do |fixture, workspace|
      error = nil
      expect {
        runner.call(workspace:, fixture_root: fixture, test_file:, bundled: true)
      }.to(raise_error(ArgumentError) { |raised| error = raised })

      expect(error.message).to(include("no Gemfile"))
    end
  end

  it "uses bundle exec only for bundled fixtures" do
    expect(runner.command(test_file:, bundled: false))
      .to(eq(["ruby", "-Ilib", test_file]))
    expect(runner.command(test_file:, bundled: true))
      .to(eq(["bundle", "exec", "ruby", "-Ilib", test_file]))
  end

  it "runs a plain fixture without a bundler environment" do
    with_fixture do |_fixture, workspace|
      stdout, stderr, status = runner.execute(dir: workspace, test_file:)

      expect(status).to(be_success, stdout + stderr)
    end
  end
end
