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
      FileUtils.mkdir_p(File.dirname(examples_target))
      FileUtils.cp_r(examples_source, examples_target)

      spec_source = File.join(ROOT_DIR, "spec", "testing_handbook_examples")
      spec_target = File.join(root, "spec", "testing_handbook_examples")
      FileUtils.mkdir_p(File.dirname(spec_target))
      FileUtils.cp_r(spec_source, spec_target)
      yield root
    end
  end

  def failing_rspec_result
    with_temporary_examples do |root|
      failing_spec = File.join(root, "spec", "testing_handbook_examples", "slug_normalizer_spec.rb")
      File.write(failing_spec, <<~RUBY)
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
    with_temporary_examples do |root|
      failing_test = File.join(root, "docs", "testing", "examples", "minitest", "slug_normalizer_test.rb")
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

  it "executes the curated RSpec and Minitest examples successfully" do
    stdout, stderr, status = run_examples(ROOT_DIR)
    result = [
      status.success?,
      stdout.include?("RSpec executable examples: PASS"),
      stdout.include?("Minitest executable examples: PASS"),
      stdout.include?("Testing handbook executable examples passed.")
    ]
    expect(result).to(eq([true, true, true, true]), "stdout:\n#{stdout}\nstderr:\n#{stderr}")
  end

  it "returns a failing status when a curated RSpec example fails" do
    expect(failing_rspec_result).to(eq([false, true, true]))
  end

  it "returns a failing status when a curated Minitest example fails" do
    expect(failing_minitest_result).to(eq([false, true, true]))
  end
end
