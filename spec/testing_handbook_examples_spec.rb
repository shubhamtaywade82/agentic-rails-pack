# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe("TestingHandbookExecutableExamples") do
  def runner_path
    File.join(ROOT_DIR, "scripts", "execute_testing_handbook_examples.rb")
  end

  def run_examples(root)
    Open3.capture3(RbConfig.ruby, runner_path, "--root", root)
  end

  def with_temporary_examples
    Dir.mktmpdir("testing-handbook-examples") do |root|
      examples_source = File.join(ROOT_DIR, "docs", "testing", "examples")
      examples_target = File.join(root, "docs", "testing", "examples")
      spec_source = File.join(ROOT_DIR, "spec", "testing_handbook_examples", "slug_normalizer_spec.rb")
      spec_target = File.join(root, "spec", "testing_handbook_examples", "slug_normalizer_spec.rb")

      FileUtils.mkdir_p(File.dirname(examples_target))
      FileUtils.mkdir_p(File.dirname(spec_target))
      FileUtils.cp_r(examples_source, examples_target)
      FileUtils.cp(spec_source, spec_target)
      yield(root, examples_target, spec_target)
    end
  end

  def failing_rspec_result
    with_temporary_examples do |root, _examples_target, spec_target|
      File.write(spec_target, <<~RUBY)
        RSpec.describe("deliberately failing example") do
          it("reports a failed expectation") do
            expect(1).to(eq(2))
          end
        end
      RUBY

      stdout, stderr, status = run_examples(root)
      output = stdout + stderr
      [status.success?, output.include?("RSpec executable examples: FAIL"), output.include?("1 example")]
    end
  end

  def failing_minitest_result
    with_temporary_examples do |root, examples_target, _spec_target|
      failing_test = File.join(examples_target, "minitest", "slug_normalizer_test.rb")
      File.write(failing_test, <<~RUBY)
        require "minitest/autorun"

        class DeliberatelyFailingExampleTest < Minitest::Test
          def test_reports_a_failed_assertion
            assert_equal 1, 2
          end
        end
      RUBY

      stdout, stderr, status = run_examples(root)
      [status.success?, (stdout + stderr).include?("Minitest executable examples: FAIL"),
       stderr.include?("Testing handbook executable examples failed.")]
    end
  end

  def successful_run_result
    stdout, stderr, status = run_examples(ROOT_DIR)
    checks = [status.success?, stdout.include?("RSpec executable examples: PASS"),
              stdout.include?("Minitest executable examples: PASS"),
              stdout.include?("Testing handbook executable examples passed.")]
    [checks, "stdout:\n#{stdout}\nstderr:\n#{stderr}"]
  end

  it "executes the curated RSpec and Minitest examples successfully" do
    checks, diagnostics = successful_run_result
    expect(checks).to(eq([true, true, true, true]), diagnostics)
  end

  it "returns a failing status when a curated RSpec example fails" do
    expect(failing_rspec_result).to(eq([false, true, true]))
  end

  it "returns a failing status when a curated Minitest example fails" do
    expect(failing_minitest_result).to(eq([false, true, true]))
  end
end
