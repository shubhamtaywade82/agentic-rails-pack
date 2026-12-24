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

  it "executes the curated RSpec and Minitest examples successfully" do
    stdout, stderr, status = run_examples(ROOT_DIR)

    expect(status).to(be_success, "stdout:\n#{stdout}\nstderr:\n#{stderr}")
    expect(stdout).to(include("RSpec executable examples: PASS"))
    expect(stdout).to(include("Minitest executable examples: PASS"))
    expect(stdout).to(include("Testing handbook executable examples passed."))
  end

  it "returns a failing status when a curated RSpec example fails" do
    Dir.mktmpdir("testing-handbook-examples") do |root|
      examples_source = File.join(ROOT_DIR, "docs", "testing", "examples")
      examples_target = File.join(root, "docs", "testing", "examples")
      FileUtils.mkdir_p(File.dirname(examples_target))
      FileUtils.cp_r(examples_source, examples_target)

      failing_spec = File.join(examples_target, "rspec", "slug_normalizer_spec.rb")
      File.write(
        failing_spec,
        <<~RUBY
          RSpec.describe("deliberately failing example") do
            it("reports a failed expectation") do
              expect(1).to(eq(2))
            end
          end
        RUBY
      )

      stdout, stderr, status = run_examples(root)

      expect(status).not_to(be_success)
      expect(stdout + stderr).to(include("RSpec executable examples: FAIL"))
      expect(stdout + stderr).to(include("1 example"))
    end
  end
  it "returns a failing status when a curated Minitest example fails" do
    Dir.mktmpdir("testing-handbook-examples") do |root|
      examples_source = File.join(ROOT_DIR, "docs", "testing", "examples")
      examples_target = File.join(root, "docs", "testing", "examples")
      FileUtils.mkdir_p(File.dirname(examples_target))
      FileUtils.cp_r(examples_source, examples_target)

      failing_test = File.join(examples_target, "minitest", "slug_normalizer_test.rb")
      File.write(
        failing_test,
        <<~RUBY
          require "minitest/autorun"

          class DeliberatelyFailingExampleTest < Minitest::Test
            def test_reports_a_failed_assertion
              assert_equal 1, 2
            end
          end
        RUBY
      )

      stdout, stderr, status = run_examples(root)

      expect(status).not_to(be_success)
      expect(stdout + stderr).to(include("Minitest executable examples: FAIL"))
      expect(stderr).to(include("Testing handbook executable examples failed."))
    end
  end

end
