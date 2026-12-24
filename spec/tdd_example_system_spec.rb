# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe("TDD example executability", type: :system) do
  let(:example_root) { File.join(ROOT_DIR, "examples", "tdd", "slug") }

  it("proves the red implementation fails through Minitest assertions") do
    expect(red_phase_valid?).to(be(true))
  end

  it("proves the green implementation passes the same contract") do
    expect(green_phase_valid?).to(be(true))
  end

  private

  def red_phase_valid?
    output, status = run_slug_example("red")

    !status.success? &&
      output.include?("2 runs, 2 assertions, 2 failures") &&
      output.include?("SlugTest#test_slugifies_title_cased_input") &&
      output.include?("SlugTest#test_collapses_repeated_separators")
  end

  def green_phase_valid?
    output, status = run_slug_example("green")

    status.success? && output.include?("2 runs, 2 assertions, 0 failures")
  end

  def run_slug_example(phase)
    implementation_path = File.join(example_root, phase)
    test_path = File.join(example_root, "spec", "slug_test.rb")

    stdout, stderr, status = Bundler.with_unbundled_env do
      Open3.capture3(
        RbConfig.ruby,
        "-I",
        implementation_path,
        test_path,
        chdir: ROOT_DIR,
      )
    end

    [stdout + stderr, status]
  end
end
